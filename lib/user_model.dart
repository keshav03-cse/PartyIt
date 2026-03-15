import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String phone;
  final String? photoUrl;
  final bool verified;
  final double ratingAvg;
  final int ratingCount;
  final GeoPoint location;
  final bool isProfileComplete ;

  final DateTime? dob;
  final List<String> interests;
  final String? city;


  UserModel({
    required this.uid,
    required this.name,
    required this.phone,
    this.photoUrl,
    this.verified = false,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    required this.location,
    this.isProfileComplete = false,
    this.dob,
    this.interests = const [],
    this.city,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> m) {
    final raw = m['ratings'];

    double avg = 0;
    int count = 0;

    if (raw is Map) {
      final a = raw['avg'];
      final c = raw['count'];

      if (a is num) avg = a.toDouble();
      if (c is num) count = c.toInt();
    }
    else if (raw is num) {
      avg = raw.toDouble();
      count = 1;
    }

    return UserModel(
      uid: uid,
      name: m['name'] ?? '',
      phone: m['phone'] ?? '',
      photoUrl: m['photoUrl'],
      verified: m['verified'] ?? false,
      ratingAvg: avg,
      ratingCount: count,
      location: m['location'] as GeoPoint,
      isProfileComplete: m['isProfileComplete'] ?? false,
      dob: m['dob'] == null ? null : (m['dob'] as Timestamp).toDate(),
      interests: List<String>.from(m['interests'] ?? []),
      city: m['city'],

    );
  }


  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'photoUrl': photoUrl,
    'verified': verified,
    'isProfileComplete': isProfileComplete,
    'location': location,
    'ratings': {
      'avg': ratingAvg,
      'count': ratingCount,
    },
    'dob': dob == null ? null : Timestamp.fromDate(dob!),
    'interests': interests,
    'city': city,
  };
  UserModel copyWith({String? photoUrl}) {
    return UserModel(
      uid: uid,
      name: name,
      phone: phone,
      photoUrl: photoUrl ?? this.photoUrl,
      location: location
    );
  }

}
