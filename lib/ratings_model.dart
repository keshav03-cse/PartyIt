import 'package:cloud_firestore/cloud_firestore.dart';

class RatingModel {
  final String id;
  final String fromUserId;
  final String toUserId;
  final String partyId;
  final int stars;
  final DateTime createdAt;

  RatingModel({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.partyId,
    required this.stars,
    required this.createdAt,
  });

  factory RatingModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    return RatingModel(
      id: doc.id,
      fromUserId: d['fromUserId'],
      toUserId: d['toUserId'],
      partyId: d['partyId'],
      stars: d['stars'],
      createdAt: (d['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'fromUserId': fromUserId,
    'toUserId': toUserId,
    'partyId': partyId,
    'stars': stars,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
