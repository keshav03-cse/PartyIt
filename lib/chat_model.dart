import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final String partyId;
  final String hostId;
  final String guestId;
  final String hostName;
  final String guestName;
  final String lastMessage;
  final int unreadByHost;
  final int unreadByGuest;
  final bool typingByHost;
  final bool typingByGuest;

  ChatModel({
    required this.id,
    required this.partyId,
    required this.hostId,
    required this.guestId,
    required this.hostName,
    required this.guestName,
    required this.lastMessage,
    required this.unreadByHost,
    required this.unreadByGuest,
    required this.typingByHost,
    required this.typingByGuest,
  });

  factory ChatModel.fromDoc(DocumentSnapshot d) {
    return ChatModel(
      id: d.id,
      partyId: d['partyId'],
      hostId: d['hostId'],
      guestId: d['guestId'],
      hostName: d['hostName'],
      guestName: d['guestName'],
      lastMessage: d['lastMessage'] ?? '',
      unreadByHost: d["unreadByHost"] ?? 0,
      unreadByGuest: d["unreadByGuest"] ?? 0,
      typingByHost: d["typingByHost"] ?? false,
      typingByGuest: d["typingByGuest"] ?? false,
    );
  }
}
