import 'package:cloud_firestore/cloud_firestore.dart';

class PartyModel {
  final String id;
  final String hostId;
  final String title;
  final String description;
  final GeoPoint location;
  final DateTime dateTime;
  final String entryType; // Free | Paid
  final double price;
  final int guestLimit;
  final List<String> guests;
  final List<String> allUsers;
  final List<String> rules;
  final String address;
  final String city;
  final List<String> gallery;
  final List<String> tags;

  final List<String> reasons;

  PartyModel({
    required this.id,
    required this.hostId,
    required this.title,
    required this.description,
    required this.location,
    required this.dateTime,
    required this.entryType,
    required this.price,
    required this.guestLimit,
    required this.guests,
    required this.allUsers,
    required this.rules,
    required this.address,
    required this.city,
    required this.gallery,
    required this.tags,

    required this.reasons,

  });

  factory PartyModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return PartyModel(
      id: doc.id,
      hostId: d['hostId'],
      title: d['title'],
      description: d['description'],
      location: d['location'] as GeoPoint,
      dateTime: (d['dateTime'] as Timestamp).toDate(),
      entryType: d['entryType'],
      price: (d['price'] ?? 0).toDouble(),
      guestLimit: d['guestLimit'] ?? 50,
      guests: List<String>.from(d['guests'] ?? []),
      allUsers: List<String>.from(d['allUsers'] ?? []),
      rules: List<String>.from(d['rules'] ?? []),
      address: d['address'] ?? '',
      city: d['city'] ?? '',
      gallery: List<String>.from(d['gallery'] ?? []),
      tags: List<String>.from(d['tags'] ?? []),
      reasons: List<String>.from(d['reasons'] ?? []),

    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hostId': hostId,
      'title': title,
      'description': description,
      'location': location, // GeoPoint
      'dateTime': Timestamp.fromDate(dateTime),
      'entryType': entryType,
      'price': price,
      'guestLimit': guestLimit,
      'guests': guests,
      'rules': rules,
      'address': address,
      'city': city,
      'allUsers': allUsers,
      'gallery': gallery,
      'tags': tags,

    };
  }
}
