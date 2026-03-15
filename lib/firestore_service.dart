import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:partyit/request_status.dart';
import 'package:partyit/user_model.dart';
import 'package:rxdart/rxdart.dart';
import '../party_model.dart';
import 'filter_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  int _filterVersion = 0;


  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371; // Earth radius in km

    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) *
            cos(_deg2rad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _deg2rad(double deg) => deg * (pi / 180);


  Stream<List<PartyModel>> streamParties({
    required GeoPoint center,
    String? city,
    double radiusKm = 20,
    PartyFilter? filter,
  }) {
    final int localVersion = _filterVersion;

    Query query = _db.collection('parties').where('dateTime', isGreaterThan: Timestamp.now());

    if (city != null && city.isNotEmpty) {
      query = query.where('city', isEqualTo: city);
    }

    if (filter?.entryType != null && filter!.entryType != "All") {
      query = query.where('entryType', isEqualTo: filter.entryType);
    }
    if (filter?.date != null) {
      final start = DateTime(
        filter!.date!.year,
        filter.date!.month,
        filter.date!.day,
      );

      final end = start.add(const Duration(days: 1));

      query = query
          .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('dateTime', isLessThan: Timestamp.fromDate(end));
    }


    if (filter?.entryType == "Paid") {
      if (filter!.minPrice != null) {
        query = query.where('price',
            isGreaterThanOrEqualTo: filter.minPrice);
      }
      if (filter.maxPrice != null) {
        query = query.where('price',
            isLessThanOrEqualTo: filter.maxPrice);
      }
    }

    return query.snapshots().map((snapshot) {
      // 🔥 stream invalidated
      if (localVersion != _filterVersion) return <PartyModel>[];

      final List<PartyModel> list = [];

      for (final doc in snapshot.docs) {
        final p = PartyModel.fromDoc(doc);

        final d = _distanceKm(
          center.latitude,
          center.longitude,
          p.location.latitude,
          p.location.longitude,
        );

        if (d <= radiusKm) list.add(p);
      }

      list.sort((a, b) {
        final da = _distanceKm(
          center.latitude,
          center.longitude,
          a.location.latitude,
          a.location.longitude,
        );
        final db = _distanceKm(
          center.latitude,
          center.longitude,
          b.location.latitude,
          b.location.longitude,
        );
        return da.compareTo(db);
      });

      return list;
    });
  }


  void setFilters(PartyFilter filter) {
    _filterVersion++; // force stream rebuild
  }

  void resetFilters() {
    _filterVersion++; // force stream rebuild
  }




  Future<GeoPoint> getCurrentUserLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services disabled');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied');
    }

    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    return GeoPoint(pos.latitude, pos.longitude);
  }



  Future<DocumentReference> createParty(Map<String, dynamic> data) => _db.collection('parties').add(data);
  //
  Future<List<PartyModel>> getRecommendedParties(UserModel user) async {
    final snap = await _db
        .collection('parties')
        .where('dateTime', isGreaterThan: Timestamp.now())
        .where('hostId', isNotEqualTo: user.uid)
        .get();

    final List<PartyModel> enriched = [];

    for (final doc in snap.docs) {
      final party = PartyModel.fromDoc(doc);
      final match = calculateMatch(user, party);

      enriched.add(
        PartyModel(
          id: party.id,
          hostId: party.hostId,
          title: party.title,
          description: party.description,
          location: party.location,
          dateTime: party.dateTime,
          entryType: party.entryType,
          price: party.price,
          guestLimit: party.guestLimit,
          guests: party.guests,
          allUsers: party.allUsers,
          rules: party.rules,
          address: party.address,
          city: party.city,
          gallery: party.gallery,
          tags: party.tags,
          reasons: match.reasons, // 🔥 AI reasons injected
        ),
      );
    }

    enriched.sort((a, b) {
      final sa = calculateMatch(user, a).score;
      final sb = calculateMatch(user, b).score;
      return sb.compareTo(sa);
    });

    return enriched;
  }




  Future<void> requestJoin(String partyId, String userId, String hostId)async{
    final partyDoc = await _db.collection('parties').doc(partyId).get();

    if (partyDoc['guestLimit'] <= 0) {
      throw Exception('Party is full');
    }

    final existing = await _db
        .collection('requests')
        .where('partyId', isEqualTo: partyId)
        .where('guestId', isEqualTo: userId)
        .limit(1)
        .get();

    print('REQUEST CREATED FOR PARTY ID 👉 $partyId');


    /// ❌ Prevent duplicate requests
    if (existing.docs.isNotEmpty) {
      throw Exception('Request already exists');
    }

    await _db.collection('requests').add({
      'partyId': partyId,
      'guestId': userId,
      'hostId': hostId,
      'status': RequestStatus.pending, // pending | accepted | rejected
      'createdAt': FieldValue.serverTimestamp(),
    });
  }



  /// -------------------------------
  /// ACCEPT JOIN REQUEST (HOST)
  /// -------------------------------
  Future<void> acceptRequest(
      String requestId,
      String partyId,
      String guestId,
      ) async {

    final batch = _db.batch();

    final requestRef = _db.collection('requests').doc(requestId);
    final partyRef = _db.collection('parties').doc(partyId);

    batch.update(requestRef, {'status': RequestStatus.accepted});

    batch.update(partyRef, {
      'guests': FieldValue.arrayUnion([guestId]),
      'allUsers': FieldValue.arrayUnion([guestId]),
      'guestLimit': FieldValue.increment(-1),
    });


    await batch.commit();
  }

  /// -------------------------------
  /// REJECT JOIN REQUEST (HOST)
  /// -------------------------------
  Future<void> rejectRequest(String requestId) async {
    await _db
        .collection('requests')
        .doc(requestId)
        .update({'status': RequestStatus.rejected});
  }



  /// Host's own parties
  Stream<List<PartyModel>> streamMyParties(String hostId) {
    return _db
        .collection('parties')
        .where('hostId', isEqualTo: hostId)
        .snapshots()
        .map((s) => s.docs.map((d) => PartyModel.fromDoc(d)).toList());
  }


  Stream<int> streamPendingRequestCount(String partyId) {
    return _db
        .collection('requests')
        .where('partyId', isEqualTo: partyId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((s) => s.docs.length);
  }

  Future<void> deleteParty(String partyId) async {
    final batch = _db.batch();

    final partyRef = _db.collection('parties').doc(partyId);

    final requests = await _db
        .collection('requests')
        .where('partyId', isEqualTo: partyId)
        .get();

    for (final doc in requests.docs) {
      batch.delete(doc.reference);
    }

    batch.delete(partyRef);

    await batch.commit();
  }

  Future<void> updateParty(String partyId, Map<String, dynamic> data) async {
    await _db.collection('parties').doc(partyId).update(data);
  }

  Future<void> undoRequestDecision({
    required String requestId,
    required String partyId,
    required String guestId,
    required bool wasAccepted,
  }) async {
    final batch = FirebaseFirestore.instance.batch();

    final requestRef =
    FirebaseFirestore.instance.collection('requests').doc(requestId);
    final partyRef =
    FirebaseFirestore.instance.collection('parties').doc(partyId);

    // 1️⃣ Reset request status
    batch.update(requestRef, {
      'status': RequestStatus.pending,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // 2️⃣ If it was accepted → revert guest + seat
    if (wasAccepted) {
      batch.update(partyRef, {
        'guests': FieldValue.arrayRemove([guestId]),
        'guestLimit': FieldValue.increment(1),
      });
    }

    await batch.commit();
  }

//   chat systemmm

  Stream<List<QueryDocumentSnapshot>> streamMyChats(String uid) {
    final hostStream = _db
        .collection('chats')
        .where('hostId', isEqualTo: uid)
        .snapshots();

    final guestStream = _db
        .collection('chats')
        .where('guestId', isEqualTo: uid)
        .snapshots();

    return Rx.combineLatest2(
      hostStream,
      guestStream,
          (QuerySnapshot a, QuerySnapshot b) {
        final all = [...a.docs, ...b.docs];

        all.sort((x, y) {
          final t1 = x['lastMessageTime'] as Timestamp;
          final t2 = y['lastMessageTime'] as Timestamp;
          if (t1 == null && t2 == null) return 0;
          if (t1 == null) return 1;
          if (t2 == null) return -1;
          return t2.compareTo(t1);
        });

        return all;
      },
    );
  }



  Stream<QuerySnapshot> streamMessages(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots();
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String text,
    required bool isHost,
    required String receiverId
  }) async {
    final msg = {
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'receiverId':receiverId,
      "seen": false,
    };

    if (senderId.isEmpty || senderName.isEmpty) {
      throw Exception("User not loaded");
    }
    final chatRef = _db.collection("chats").doc(chatId);

    await _db.collection('chats').doc(chatId).collection('messages').add(msg);
    if (isHost) {
      await chatRef.update({
        "lastMessage": text,
        "lastMessageTime": FieldValue.serverTimestamp(),
        "unreadByGuest": FieldValue.increment(1),
      });
    } else {
      await chatRef.update({
        "lastMessage": text,
        "lastMessageTime": FieldValue.serverTimestamp(),
        "unreadByHost": FieldValue.increment(1),
      });
    }


  }






  Future<String> createChatIfNotExists({
    required String partyId,
    required String hostId,
    required String hostName,
    required String guestId,
    required String guestName,
    required String hostPhoto,
    required String guestPhoto,
  }) async {

    final safeHostPhoto = hostPhoto.trim();
    final safeGuestPhoto = guestPhoto.trim();
    if (partyId.isEmpty || hostId.isEmpty || guestId.isEmpty) {
      throw Exception("Invalid chat data");
    }


    final q = await _db
        .collection('chats')
        .where('partyId', isEqualTo: partyId)
        .where('hostId', isEqualTo: hostId)
        .where('guestId', isEqualTo: guestId)
        .limit(1)
        .get();

    if (q.docs.isNotEmpty) {
      return q.docs.first.id;
    }

    final doc = await _db.collection('chats').add({
      'partyId': partyId,
      'hostId': hostId,
      'hostName': hostName,
      'hostPhoto': safeHostPhoto,
      'guestId': guestId,
      'guestName': guestName,
      'guestPhoto': safeGuestPhoto,
      'lastMessage': '',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      "unreadByHost": 0,
      "unreadByGuest": 0,
      "typingByHost": false,
      "typingByGuest": false,
    });


    return doc.id;
  }

  Future<void> markChatRead(String chatId, bool isHost) async {
    final myUid = FirebaseAuth.instance.currentUser!.uid;

    final query = await _db
        .collection("chats")
        .doc(chatId)
        .collection("messages")
        .where("seen", isEqualTo: false)
        .where("receiverId", isEqualTo: myUid) // 🔥 FIXED
        .get();

    if (query.docs.isEmpty) return;

    final batch = _db.batch();

    for (var doc in query.docs) {
      batch.update(doc.reference, {"seen": true});
    }

    final field = isHost ? "unreadByHost" : "unreadByGuest";

    batch.update(_db.collection("chats").doc(chatId), {
      field: 0,
    });

    await batch.commit();
  }


  Future<void> setTyping(String chatId, bool isHost, bool isTyping) async {
    final field = isHost ? "typingByHost" : "typingByGuest";

    await _db
        .collection("chats")
        .doc(chatId)
        .update({field: isTyping});
  }

  MatchResult calculateMatch(UserModel u, PartyModel p) {
    int score = 0;
    List<String> reasons = [];

    if (u.city == p.city) {
      reasons.add("🌠Same city");
      score += 15;
    }

    for (final tag in p.tags) {
      if (u.interests.contains(tag)) {
        reasons.add("🌠Matches interests");
        score += 10;
      }
    }

    if (p.entryType == "Free") {
      reasons.add("🌠Free entry");
      score += 5;
    }

    if (!p.allUsers.contains(u.uid)) {
      score += 5;
    }

    final age = DateTime.now().year - (u.dob?.year ?? 2000);
    if (age >= 18 && age <= 25 && p.tags.contains("College")) {
      reasons.add("🌠Popular among students");
      score += 2;
    }

    return MatchResult(score, reasons.take(3).toList());
  }




}
class MatchResult {
  final int score;
  final List<String> reasons;

  MatchResult(this.score, this.reasons);
}





// otp verify hone ke baad ek screen aani chahiye jispe uss insaan ki aur details maangni chahiye, we have phone number but we can ask his/her full name, his email,his full address etc.
// firestore database me accept/reject sabb ho rha h pr guest ko show nhi ho rha ki wo accept/reject hogya h,
// also guest ko abhi bhi request to join ka option aa rha h,
// accept hone ke baad guest add hone chahiye party me "guests" array ke andr
// party_details_screen mein party ki details me name of currently approved guests bhi include hona chahiye
// also host ki my parties me agr kisi party me pending requests ho to usse bahr se hi dikh jaye by some symbol(or maybe by no of pending requests in place of arrow icon),
// also jab request aati h to bss guest id likha aata h, usko click krne pe guest ki aur details bhi aa jaani chahiye jaise naam, email etc(not phone number because privacy)..
// host should be able to edit and delete the parties that only he/she created
// undo rejection of a guest  by host
// proper full address should be taken when registering a party and that address should be visible in party details screen && instead of using device location, we can have option whether to use device location or drop pointer on  map where party is hosted.
// city upper lower me dikkat
// new flow -> start app -> otp verify -> other info of user -> as soon as user reach home screen, ask for city of user where he wants to view parties.. then in upper half, show zoomable map of that city with pointers at location coordinates where parties are there and pointer should have price of that party written and if party is free , free should be written at pointer.. in bottom half list of home page, parties of user's city should be there as list.
// guest chat with host
// party filters (date/price)
// keyboard theek krna h
// after party, guest and host should be able to rate each other...host rating should be shown on party details screen and guest rating should be seen in guest_profile_screen.
// photo nhi daali bhai create party aur party details mein
// dot indicator when typing and seen ticks
// notifications
// saari fields jruri krni h aur update location ka button in profile
// otp ka system sahi krna hai bhai
// Ai ghusana h somehoww

// kyc system
// payments