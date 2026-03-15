import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:partyit/guest_profile_screen.dart';
import 'package:partyit/party_map_screen.dart';
import 'package:partyit/request_status.dart';
import '../firestore_service.dart';
import '../party_model.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import 'chat_room_screen.dart';
import 'edit_party_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class PartyDetailsScreen extends StatefulWidget {
  final String partyId;
  final bool fromAttended;

  PartyDetailsScreen({required this.partyId, this.fromAttended = false});

  @override
  _PartyDetailsScreenState createState() => _PartyDetailsScreenState();
}

class _PartyDetailsScreenState extends State<PartyDetailsScreen>
    with SingleTickerProviderStateMixin {
  final _db = FirebaseFirestore.instance;
  bool _requesting = false;
  bool hasRated = false;
  late AnimationController _animCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;


  Future<void> _chatWithGuest({
    required String guestId,
    required String guestName,
    required String guestPhoto,
  }) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final firestore = FirestoreService();

    final currentUser = appState.currentUser!;
    final party = widget.partyId;

    try {
      final chatId = await firestore.createChatIfNotExists(
        partyId: party,
        hostId: currentUser.uid,
        hostName: currentUser.name,
        guestId: guestId,
        guestName: guestName,
        hostPhoto: currentUser.photoUrl ?? '',
        guestPhoto: guestPhoto,
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(
            chatId: chatId,
            otherName: guestName,
            otherId: guestId,
            otherPhoto: guestPhoto.isNotEmpty ? guestPhoto : null,
            isHost: true,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to open chat: $e")),
      );
    }
  }


  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<bool> _hostHasRatedGuest(String guestId, String partyId) async {
    final hostId =
        Provider.of<AppState>(context, listen: false).currentUser!.uid;
    final q = await _db
        .collection('ratings')
        .where('partyId', isEqualTo: partyId)
        .where('fromUserId', isEqualTo: hostId)
        .where('toUserId', isEqualTo: guestId)
        .limit(1)
        .get();
    return q.docs.isNotEmpty;
  }

  void _showRatingDialog(String toUserId, String partyId, {bool isGuest = false}) {
    int selected = 5;
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setState) {
          return Dialog(
            backgroundColor: PartyTheme.bgElevated,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('⭐ Rate Experience',
                      style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: PartyTheme.textPrimary,
                      )),
                  const SizedBox(height: 8),
                  Text(
                    isGuest ? 'How was this guest?' : 'How was your host?',
                    style: const TextStyle(color: PartyTheme.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      return GestureDetector(
                        onTap: () => setState(() => selected = i + 1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i < selected ? Icons.star_rounded : Icons.star_border_rounded,
                            color: PartyTheme.gold,
                            size: 36,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel',
                              style: TextStyle(color: PartyTheme.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          label: 'Submit',
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await _submitRating(toUserId, partyId, selected);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Future<void> _checkHasRated(
      String partyId, String fromId, String toId) async {
    final q = await _db
        .collection('ratings')
        .where('partyId', isEqualTo: partyId)
        .where('fromUserId', isEqualTo: fromId)
        .where('toUserId', isEqualTo: toId)
        .limit(1)
        .get();
    if (mounted) setState(() => hasRated = q.docs.isNotEmpty);
  }

  Future<void> _confirmDelete(BuildContext context, String partyId) async {
    final confirmed = await showPartyConfirmDialog(
      context,
      title: 'Delete Party?',
      message: 'This will permanently delete this party and all its requests. This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: Colors.red,
      icon: Icons.delete_forever_rounded,
    );
    if (confirmed) {
      await FirestoreService().deleteParty(partyId);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _submitRating(String toUserId, String partyId, int stars) async {
    final fromId =
        Provider.of<AppState>(context, listen: false).currentUser!.uid;

    final dup = await _db
        .collection('ratings')
        .where('partyId', isEqualTo: partyId)
        .where('fromUserId', isEqualTo: fromId)
        .where('toUserId', isEqualTo: toUserId)
        .limit(1)
        .get();

    if (dup.docs.isNotEmpty) return;

    final ratingRef = _db.collection('ratings').doc();
    final userRef = _db.collection('users').doc(toUserId);

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final data = userSnap['ratings'] ?? {'avg': 0.0, 'count': 0};
      double oldAvg = (data['avg'] ?? 0).toDouble();
      int oldCount = (data['count'] ?? 0);
      double newAvg = ((oldAvg * oldCount) + stars) / (oldCount + 1);

      tx.set(ratingRef, {
        'fromUserId': fromId,
        'toUserId': toUserId,
        'partyId': partyId,
        'stars': stars,
        'createdAt': FieldValue.serverTimestamp(),
      });

      tx.update(userRef, {
        'ratings.avg': newAvg,
        'ratings.count': oldCount + 1,
      });
    });

    if (mounted) setState(() => hasRated = true);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Provider.of<AppState>(context).currentUser;

    return FutureBuilder<DocumentSnapshot>(
      future: _db.collection('parties').doc(widget.partyId).get(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            backgroundColor: PartyTheme.bg,
            body: PartyLoadingWidget(),
          );
        }

        final party = PartyModel.fromDoc(snap.data!);
        final guestIds = party.guests.take(10).toList();
        final isHost = currentUser != null && currentUser.uid == party.hostId;
        final isPastParty = DateTime.now().isAfter(party.dateTime);

        if (currentUser != null && currentUser.uid != party.hostId && !hasRated) {
          _checkHasRated(party.id, currentUser.uid, party.hostId);
        }

        return Scaffold(
          backgroundColor: PartyTheme.bg,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.5),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
            actions: [
              if (isHost) ...[
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EditPartyScreen(party: party)),
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.5),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
                GestureDetector(
                  onTap: () => _confirmDelete(context, party.id),
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.5),
                    ),
                    child: const Icon(Icons.delete_rounded,
                        color: Colors.red, size: 18),
                  ),
                ),
              ],
            ],
          ),
          body: SafeArea(
            top: true,
            bottom: true,
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image carousel (full width, no padding)
                      if (party.gallery.isNotEmpty)
                        SizedBox(
                          height: 300,
                          child: PartyImageCarousel(images: party.gallery),
                        )
                      else
                        Container(
                          height: 250,
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [PartyTheme.purple, PartyTheme.pink],
                            ),
                          ),
                          child: const Center(
                            child: Text('🎉', style: TextStyle(fontSize: 60)),
                          ),
                        ),

                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Tags
                            if (party.tags.isNotEmpty) ...[
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: party.tags.map((tag) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      color: PartyTheme.purple.withOpacity(0.15),
                                      border: Border.all(
                                          color: PartyTheme.purple.withOpacity(0.4)),
                                    ),
                                    child: Text(
                                      tag,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: PartyTheme.purpleLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                            ],

                            Text(
                              party.title,
                              style: const TextStyle(
                                fontFamily: 'Rajdhani',
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: PartyTheme.textPrimary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Info row
                            Row(
                              children: [
                                _InfoChip(
                                  icon: Icons.calendar_today_rounded,
                                  text:
                                  '${party.dateTime.day}/${party.dateTime.month}/${party.dateTime.year}',
                                ),
                                const SizedBox(width: 8),
                                _InfoChip(
                                  icon: Icons.access_time_rounded,
                                  text:
                                  '${party.dateTime.hour.toString().padLeft(2, '0')}:${party.dateTime.minute.toString().padLeft(2, '0')}',
                                ),
                                const SizedBox(width: 8),
                                _InfoChip(
                                  icon: Icons.confirmation_number_rounded,
                                  text: party.entryType == 'Free'
                                      ? 'Free'
                                      : '₹${party.price.toInt()}',
                                  color: party.entryType == 'Free'
                                      ? Colors.green
                                      : PartyTheme.gold,
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Guest limit
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: party.guestLimit > 0
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                border: Border.all(
                                  color: party.guestLimit > 0
                                      ? Colors.green.withOpacity(0.4)
                                      : Colors.red.withOpacity(0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.people_alt_rounded,
                                    color: party.guestLimit > 0
                                        ? Colors.green
                                        : Colors.red,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    party.guestLimit > 0
                                        ? '${party.guestLimit} slots remaining'
                                        : 'Party is full',
                                    style: TextStyle(
                                      color: party.guestLimit > 0
                                          ? Colors.green
                                          : Colors.red,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Description
                            Text(
                              party.description,
                              style: const TextStyle(
                                color: PartyTheme.textSecondary,
                                height: 1.6,
                              ),
                            ),

                            const SizedBox(height: 20),
                            const Divider(color: PartyTheme.border),
                            const SizedBox(height: 16),

                            // Location
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: PartyTheme.pink.withOpacity(0.1),
                                  ),
                                  child: const Icon(Icons.location_on_rounded,
                                      color: PartyTheme.pink, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        party.address,
                                        style: const TextStyle(
                                          color: PartyTheme.textPrimary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        party.city.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: PartyTheme.textSecondary,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PartyMapScreen(
                                    partyLatLng: LatLng(
                                      party.location.latitude,
                                      party.location.longitude,
                                    ),
                                    partyTitle: party.title,
                                  ),
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: PartyTheme.bgElevated,
                                  border: Border.all(color: PartyTheme.border),
                                ),
                                child: const Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.map_rounded,
                                        color: PartyTheme.purpleLight, size: 16),
                                    SizedBox(width: 8),
                                    Text(
                                      'View on Map',
                                      style: TextStyle(
                                        color: PartyTheme.purpleLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),
                            const Divider(color: PartyTheme.border),
                            const SizedBox(height: 16),

                            // Rules
                            const Text(
                              'Rules',
                              style: TextStyle(
                                fontFamily: 'Rajdhani',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: PartyTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...party.rules.map((r) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('•',
                                      style: TextStyle(
                                          color: PartyTheme.purple,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      r,
                                      style: const TextStyle(
                                          color: PartyTheme.textSecondary,
                                          height: 1.4),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            ),
                            const SizedBox(height: 20),
                            const Divider(color: PartyTheme.border),
                             StreamBuilder<DocumentSnapshot>(
                                stream: _db
                                    .collection('users')
                                    .doc(party.hostId)
                                    .snapshots(),
                                builder: (c, snap) {
                                  if (!snap.hasData) return const SizedBox();
                                  final r = snap.data!['ratings'] ??
                                      {'avg': 0.0, 'count': 0};
                                  return GestureDetector(
                                    onTap: (){
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              GuestProfileScreen(userId: party.hostId),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color: PartyTheme.bgCard,
                                        border: Border.all(color: PartyTheme.border),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.person_rounded,
                                              color: PartyTheme.textSecondary, size: 18),
                                          const SizedBox(width: 8),
                                          const Text('Host Rating',
                                              style: TextStyle(
                                                  color: PartyTheme.textSecondary)),
                                          const Spacer(),
                                          const Icon(Icons.star_rounded,
                                              color: PartyTheme.gold, size: 16),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${(r['avg'] ?? 0).toDouble().toStringAsFixed(1)} (${r['count'] ?? 0})',
                                            style: const TextStyle(
                                              color: PartyTheme.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),


                            // Host rating
                            const SizedBox(height: 16),

                            // Accepted guests
                            if (party.guests.isNotEmpty && party.hostId!=currentUser!.uid) ...[
                              const SizedBox(height: 20),
                              const Text(
                                'Guest List',
                                style: TextStyle(
                                  fontFamily: 'Rajdhani',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PartyTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              StreamBuilder<QuerySnapshot>(
                                stream: _db
                                    .collection('users')
                                    .where(FieldPath.documentId,
                                    whereIn: guestIds)
                                    .snapshots(),
                                builder: (context, snap) {
                                  if (!snap.hasData) return const SizedBox();
                                  return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: snap.data!.docs
                            .map((d) => Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.grey[200],
                              backgroundImage: d['photoUrl'] != null
                                  ? NetworkImage(d['photoUrl'])
                                  : null,
                              child: d['photoUrl'] == null
                                  ? Icon(Icons.person, size: 16, color: Colors.grey)
                                  : null,
                            ),
                            SizedBox(width: 8),
                            Text(d['name']),
                          ],
                        ))

                            .toList(),
                      );
                                },
                              ),
                            ],if (party.guests.isNotEmpty && party.hostId==currentUser!.uid) ...[
                              const SizedBox(height: 20),
                              const Text(
                                'Guest List',
                                style: TextStyle(
                                  fontFamily: 'Rajdhani',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PartyTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              StreamBuilder<QuerySnapshot>(
                                stream: _db
                                    .collection('users')
                                    .where(FieldPath.documentId,
                                    whereIn: guestIds)
                                    .snapshots(),
                                builder: (context, snap) {
                                  if (!snap.hasData) return const SizedBox();
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: snap.data!.docs
                                        .map((d) => Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.grey[200],
                                          backgroundImage: d['photoUrl'] != null
                                              ? NetworkImage(d['photoUrl'])
                                              : null,
                                          child: d['photoUrl'] == null
                                              ? Icon(Icons.person, size: 16, color: Colors.grey)
                                              : null,
                                        ),
                                        SizedBox(width: 8),
                                        Text(d['name']),
                                        SizedBox(width: MediaQuery.of(context).size.width/4,),
                                        GestureDetector(
                                          onTap: (){
                                            _chatWithGuest(
                                                  guestId: d.id,
                                                  guestName: d['name'],
                                              guestPhoto: d['photoUrl'] ?? '',

                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(12),
                                              color: Colors.green.withOpacity(0.1),
                                              border: Border.all(
                                                  color: Colors.green.withOpacity(0.4),
                                            ),
                                            ),
                                            child: Text("Tap To Chat💬"),
                                          ),
                                        )
                                      ],
                                    ))

                                        .toList(),
                                  );
                                },
                              ),
                            ],



                            // Rate guests (host, past party)
                            if (widget.fromAttended &&
                                isPastParty &&
                                isHost &&
                                party.guests.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              const Divider(color: PartyTheme.border),
                              const SizedBox(height: 16),
                              const Text(
                                'Rate Guests',
                                style: TextStyle(
                                  fontFamily: 'Rajdhani',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PartyTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              StreamBuilder<QuerySnapshot>(
                                stream: _db
                                    .collection('users')
                                    .where(FieldPath.documentId,
                                    whereIn: guestIds)
                                    .snapshots(),
                                builder: (context, snap) {
                                  if (!snap.hasData) return const SizedBox();
                                  return Column(
                                    children: snap.data!.docs.map((d) {
                                      return FutureBuilder<bool>(
                                        future: _hostHasRatedGuest(
                                            d.id, party.id),
                                        builder: (_, ratedSnap) {
                                          final rated = ratedSnap.data ?? false;
                                          return Container(
                                            margin:
                                            const EdgeInsets.only(bottom: 8),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                              BorderRadius.circular(12),
                                              color: PartyTheme.bgCard,
                                              border: Border.all(
                                                  color: PartyTheme.border),
                                            ),
                                            child: Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 18,
                                                  backgroundColor:
                                                  PartyTheme.bgElevated,
                                                  backgroundImage:
                                                  d['photoUrl'] != null
                                                      ? NetworkImage(
                                                      d['photoUrl'])
                                                      : null,
                                                  child: d['photoUrl'] == null
                                                      ? const Icon(Icons.person,
                                                      size: 16)
                                                      : null,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                    child: Text(d['name'],
                                                        style: const TextStyle(
                                                            color: PartyTheme
                                                                .textPrimary))),
                                                rated
                                                    ? const Icon(
                                                    Icons.check_circle_rounded,
                                                    color: Colors.green,
                                                    size: 20)
                                                    : TextButton(
                                                  child: const Text('Rate'),
                                                  onPressed: () => _showRatingDialog(
                                                      d.id, party.id,
                                                      isGuest: true),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ],

                            // Rate host (guest, past party)
                            if (widget.fromAttended && isPastParty && !isHost) ...[
                              const SizedBox(height: 20),
                              const Divider(color: PartyTheme.border),
                              const SizedBox(height: 16),
                              if (!hasRated)
                                NeonButton(
                                  label: 'Rate Host',
                                  icon: Icons.star_rounded,
                                  width: double.infinity,
                                  color: PartyTheme.gold,
                                  onPressed: () =>
                                      _showRatingDialog(party.hostId, party.id),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: Colors.green.withOpacity(0.1),
                                    border: Border.all(
                                        color: Colors.green.withOpacity(0.4)),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          color: Colors.green, size: 16),
                                      SizedBox(width: 8),
                                      Text(
                                        'You already rated this host',
                                        style: TextStyle(color: Colors.green),
                                      ),
                                    ],
                                  ),
                                ),
                            ],

                            // Join logic (guest only)
                            if (currentUser != null && !isHost) ...[
                              const SizedBox(height: 20),
                              party.guestLimit <= 0
                                  ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.red.withOpacity(0.1),
                                  border: Border.all(
                                      color: Colors.red.withOpacity(0.4)),
                                ),
                                child: const Center(
                                  child: Text(
                                    '🚫 Party Full',
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              )
                                  : StreamBuilder<QuerySnapshot>(
                                stream: _db
                                    .collection('requests')
                                    .where('partyId',
                                    isEqualTo: party.id)
                                    .where('guestId',
                                    isEqualTo: currentUser.uid)
                                    .limit(1)
                                    .snapshots(),
                                builder: (context, reqSnap) {
                                  if (!reqSnap.hasData ||
                                      reqSnap.data!.docs.isEmpty) {
                                    return NeonButton(
                                      label: 'Request to Join',
                                      icon: Icons.celebration_rounded,
                                      isLoading: _requesting,
                                      width: double.infinity,
                                      onPressed: () async {
                                        final confirmed =
                                        await showPartyConfirmDialog(
                                          context,
                                          title: 'Request to Join?',
                                          message:
                                          'Send a join request to the host of "${party.title}"?',
                                          confirmLabel: 'Send Request',
                                          icon: Icons.send_rounded,
                                        );
                                        if (!confirmed) return;

                                        setState(
                                                () => _requesting = true);
                                        await FirestoreService()
                                            .requestJoin(
                                          party.id,
                                          currentUser.uid,
                                          party.hostId,
                                        );
                                        setState(
                                                () => _requesting = false);
                                      },
                                    );
                                  }

                                  final status = reqSnap
                                      .data!.docs.first['status'];
                                  return StatusBadge(status: status);
                                },
                              ),
                            ],

                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const _InfoChip({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: PartyTheme.bgElevated,
        border: Border.all(color: PartyTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color ?? PartyTheme.textSecondary, size: 12),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: color ?? PartyTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Image Carousel ──────────────────────────────────────────────────────────

class PartyImageCarousel extends StatefulWidget {
  final List<String> images;

  const PartyImageCarousel({required this.images});

  @override
  State<PartyImageCarousel> createState() => _PartyImageCarouselState();
}

class _PartyImageCarouselState extends State<PartyImageCarousel> {
  late PageController _controller;
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 1.0);
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_controller.hasClients && widget.images.length > 1) {
        _index = (_index + 1) % widget.images.length;
        _controller.animateToPage(
          _index,
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.images.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FullScreenGallery(
                    images: widget.images,
                    startIndex: index,
                  ),
                ),
              ),
              child: Image.network(
                widget.images[index],
                fit: BoxFit.cover,
                loadingBuilder: (c, w, p) {
                  if (p == null) return w;
                  return Container(
                    color: PartyTheme.bgElevated,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: PartyTheme.purple,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) => Container(
                  color: PartyTheme.bgElevated,
                  child: const Icon(Icons.image, size: 60, color: PartyTheme.textMuted),
                ),
              ),
            );
          },
        ),

        // Dots
        Positioned(
          bottom: 12,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.images.length, (i) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _index == i ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: _index == i ? Colors.white : Colors.white38,
                ),
              );
            }),
          ),
        ),

        // Gradient overlay
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 80,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, PartyTheme.bg],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int startIndex;

  const FullScreenGallery({required this.images, this.startIndex = 0});

  @override
  State<FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<FullScreenGallery> {
  late PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.startIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        itemBuilder: (context, index) {
          return InteractiveViewer(
            child: Center(
              child: Image.network(
                widget.images[index],
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
    );
  }
}