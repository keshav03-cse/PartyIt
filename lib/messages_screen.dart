import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../firestore_service.dart';
import 'chat_room_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class MessagesScreen extends StatefulWidget {
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, String> _partyTitleCache = {};
  final FirestoreService _fs = FirestoreService();

  late AnimationController _animCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  String safePhoto(dynamic v) => (v == null) ? "" : v.toString().trim();

  Future<String> _getPartyTitle(String partyId) async {
    if (_partyTitleCache.containsKey(partyId)) return _partyTitleCache[partyId]!;
    final doc = await FirebaseFirestore.instance
        .collection('parties')
        .doc(partyId)
        .get();
    final title = doc.exists ? doc['title'] : 'Unknown Party';
    _partyTitleCache[partyId] = title;
    return title;
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AppState>(context).currentUser!;

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('MESSAGES')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FadeTransition(
          opacity: _fade,
          child: StreamBuilder<List<QueryDocumentSnapshot>>(
            stream: _fs.streamMyChats(user.uid),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const PartyLoadingWidget(message: '📨 Loading chats...');
              }

              final docs = snap.data!;
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('💬', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 16),
                      const Text(
                        'No messages yet',
                        style: TextStyle(
                          fontFamily: 'Rajdhani',
                          fontSize: 22,
                          color: PartyTheme.textSecondary,
                        ),
                      ),
                      const Text(
                        'Join a party to start chatting!',
                        style: TextStyle(
                            fontSize: 13, color: PartyTheme.textMuted),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: docs.length,
                itemBuilder: (c, i) {
                  final d = docs[i];
                  final isHost = d['hostId'] == user.uid;
                  final int unread = isHost ? d['unreadByHost'] : d['unreadByGuest'];
                  final name = isHost ? d['guestName'] : d['hostName'];
                  final id = isHost ? d['guestId'] : d['hostId'];
                  final data = d.data() as Map<String, dynamic>;
                  final photo = isHost
                      ? safePhoto(data['guestPhoto'])
                      : safePhoto(data['hostPhoto']);

                  return AnimatedListItem(
                    index: i,
                    child: FutureBuilder<String>(
                      future: _getPartyTitle(d['partyId']),
                      builder: (context, partySnap) {
                        final partyTitle = partySnap.data ?? '';

                        return GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatRoomScreen(
                                chatId: d.id,
                                otherName: name,
                                isHost: isHost,
                                otherPhoto: photo.isNotEmpty ? photo : null,
                                otherId: id,
                              ),
                            ),
                          ),
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 5),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: unread > 0
                                  ? PartyTheme.purple.withOpacity(0.06)
                                  : PartyTheme.bgCard,
                              border: Border.all(
                                color: unread > 0
                                    ? PartyTheme.purple.withOpacity(0.4)
                                    : PartyTheme.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 26,
                                      backgroundColor: PartyTheme.bgElevated,
                                      backgroundImage:
                                      photo.isNotEmpty
                                          ? NetworkImage(photo)
                                          : null,
                                      child: photo.isEmpty
                                          ? const Icon(Icons.person,
                                          color: PartyTheme.textSecondary,
                                          size: 24)
                                          : null,
                                    ),
                                    if (unread > 0)
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          width: 16,
                                          height: 16,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: PartyTheme.pink,
                                          ),
                                          child: Center(
                                            child: Text(
                                              unread > 9 ? '9+' : unread.toString(),
                                              style: const TextStyle(
                                                fontSize: 9,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: TextStyle(
                                          fontFamily: 'Rajdhani',
                                          fontSize: 16,
                                          fontWeight: unread > 0
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: PartyTheme.textPrimary,
                                        ),
                                      ),
                                      if (partyTitle.isNotEmpty)
                                        Text(
                                          partyTitle,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: PartyTheme.purpleLight,
                                          ),
                                        ),
                                      const SizedBox(height: 2),
                                      Text(
                                        d['lastMessage'].isNotEmpty
                                            ? d['lastMessage']
                                            : 'No messages yet',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: unread > 0
                                              ? PartyTheme.textPrimary
                                              : PartyTheme.textMuted,
                                          fontWeight: unread > 0
                                              ? FontWeight.w500
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right,
                                    color: PartyTheme.textMuted, size: 18),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}