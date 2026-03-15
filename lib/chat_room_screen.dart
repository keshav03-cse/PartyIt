import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../firestore_service.dart';
import 'main.dart';

class ChatRoomScreen extends StatefulWidget {
  final String chatId;
  final String otherName;
  final bool isHost;
  final String? otherPhoto;
  final String otherId;

  const ChatRoomScreen({
    required this.chatId,
    required this.otherName,
    required this.isHost,
    this.otherPhoto,
    required this.otherId,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with SingleTickerProviderStateMixin {
  final FirestoreService _fs = FirestoreService();
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late AnimationController _lottieCtrl;
  String? receiverId;
  Timer? _typingTimer;
  int _lastMarkedMessageCount = 0;

  String _formatDay(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(msgDay).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  void initState() {
    super.initState();
    _lottieCtrl = AnimationController(vsync: this);
    receiverId = widget.otherId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fs.markChatRead(widget.chatId, widget.isHost);
    });

    _ctrl.addListener(() {
      _typingTimer?.cancel();
      _fs.setTyping(widget.chatId, widget.isHost, true);
      _typingTimer = Timer(const Duration(seconds: 2), () {
        _fs.setTyping(widget.chatId, widget.isHost, false);
      });
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _fs.setTyping(widget.chatId, widget.isHost, false);
    _ctrl.dispose();
    _lottieCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }


  void _sendMessage(String me) {
    if (_ctrl.text.trim().isEmpty || receiverId == null) return;
    _fs.sendMessage(
      chatId: widget.chatId,
      senderId: me,
      senderName: Provider.of<AppState>(context, listen: false).currentUser!.name,
      text: _ctrl.text.trim(),
      isHost: widget.isHost,
      receiverId: receiverId!,
    );
    _ctrl.clear();
    _fs.setTyping(widget.chatId, widget.isHost, false);
    _typingTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final me = Provider.of<AppState>(context).currentUser!;

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(
        backgroundColor: PartyTheme.bgCard,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: PartyTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('chats')
              .doc(widget.chatId)
              .snapshots(),
          builder: (context, snapshot) {
            final isTyping = snapshot.hasData
                ? (widget.isHost
                ? snapshot.data!['typingByGuest']
                : snapshot.data!['typingByHost'])
                : false;

            return Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: PartyTheme.bgElevated,
                  backgroundImage: widget.otherPhoto != null
                      ? NetworkImage(widget.otherPhoto!)
                      : null,
                  child: widget.otherPhoto == null
                      ? const Icon(Icons.person,
                      size: 18, color: PartyTheme.textSecondary)
                      : null,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.otherName,
                      style: const TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: PartyTheme.textPrimary,
                      ),
                    ),
                    if (isTyping)
                      const Text(
                        'typing...',
                        style: TextStyle(
                          fontSize: 11,
                          color: PartyTheme.purpleLight,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: true,
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder(
                stream: _fs.streamMessages(widget.chatId),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: PartyTheme.purple, strokeWidth: 2),
                    );
                  }

                  final msgs = snap.data!.docs;

                  // ⭐ Smart realtime read receipt (NO spam, NO race issues)
                  if (msgs.length != _lastMarkedMessageCount && msgs.isNotEmpty) {
                    final lastMsg = msgs.last.data() as Map<String, dynamic>;
                    final isFromOther = lastMsg['senderId'] != me.uid;
                    final isSeen = (lastMsg['seen'] ?? false) == true;

                    if (isFromOther && !isSeen) {
                      _lastMarkedMessageCount = msgs.length;

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _fs.markChatRead(widget.chatId, widget.isHost);
                      });
                    }
                  }

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_scrollController.hasClients) {
                      _scrollController.jumpTo(
                          _scrollController.position.maxScrollExtent);
                    }
                  });

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    itemCount: msgs.length,
                    itemBuilder: (c, i) {
                      final m = msgs[i];
                      final isMe = m['senderId'] == me.uid;
                      final ts = m['timestamp'] as Timestamp?;
                      if (ts == null) return const SizedBox();

                      final date = ts.toDate();
                      final time =
                          '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

                      bool showHeader = true;
                      if (i > 0) {
                        final prev = msgs[i - 1]['timestamp'] as Timestamp?;
                        if (prev != null) {
                          final prevDate = prev.toDate();
                          showHeader = date.day != prevDate.day ||
                              date.month != prevDate.month ||
                              date.year != prevDate.year;
                        }
                      }

                      return Column(
                        children: [
                          if (showHeader)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 5),
                                decoration: BoxDecoration(
                                  color: PartyTheme.bgElevated,
                                  borderRadius: BorderRadius.circular(20),
                                  border:
                                  Border.all(color: PartyTheme.border),
                                ),
                                child: Text(
                                  _formatDay(date),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: PartyTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                          Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                MediaQuery.of(context).size.width * 0.72,
                              ),
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(18),
                                  topRight: const Radius.circular(18),
                                  bottomLeft: isMe
                                      ? const Radius.circular(18)
                                      : const Radius.circular(4),
                                  bottomRight: isMe
                                      ? const Radius.circular(4)
                                      : const Radius.circular(18),
                                ),
                                gradient: isMe
                                    ? const LinearGradient(
                                  colors: [
                                    PartyTheme.purple,
                                    PartyTheme.purpleGlow,
                                  ],
                                )
                                    : null,
                                color: isMe ? null : PartyTheme.bgElevated,
                                boxShadow: [
                                  BoxShadow(
                                    color: isMe
                                        ? PartyTheme.purple.withOpacity(0.3)
                                        : Colors.black.withOpacity(0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    m['text'],
                                    style: TextStyle(
                                      color: isMe
                                          ? Colors.white
                                          : PartyTheme.textPrimary,
                                      fontSize: 15,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        time,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isMe
                                              ? Colors.white54
                                              : PartyTheme.textMuted,
                                        ),
                                      ),
                                      if (isMe) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          (m.data() as Map<String, dynamic>)
                                              .containsKey('seen') &&
                                              m['seen'] == true
                                              ? Icons.done_all_rounded
                                              : Icons.done_rounded,
                                          size: 12,
                                          color: (m.data() as Map<String, dynamic>)
                                              .containsKey('seen') &&
                                              m['seen'] == true
                                              ? Colors.lightBlueAccent
                                              : Colors.white38,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),

            // Typing indicator
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(widget.chatId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox(height: 0);
                final data = snapshot.data!;
                final bool otherTyping = widget.isHost
                    ? data['typingByGuest']
                    : data['typingByHost'];

                if (!otherTyping) {
                  _lottieCtrl.stop();
                  return const SizedBox(height: 4);
                }

                return Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: SizedBox(
                      height: 44,
                      width: 80,
                      child: Lottie.asset(
                        'assets/dots.json',
                        controller: _lottieCtrl,
                        fit: BoxFit.contain,
                        onLoaded: (comp) {
                          _lottieCtrl
                            ..duration = comp.duration
                            ..repeat();
                        },
                      ),
                    ),
                  ),
                );
              },
            ),

            // Input bar
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: const BoxDecoration(
                color: PartyTheme.bgCard,
                border: Border(top: BorderSide(color: PartyTheme.border)),
              ),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: PartyTheme.bgElevated,
                        border: Border.all(color: PartyTheme.border),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(color: PartyTheme.textPrimary),
                        maxLines: 4,
                        minLines: 1,
                        decoration: const InputDecoration(
                          hintText: 'Message...',
                          hintStyle:
                          TextStyle(color: PartyTheme.textMuted),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          filled: false,
                        ),
                        onSubmitted: (_) => _sendMessage(me.uid),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _sendMessage(me.uid),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [PartyTheme.purple, PartyTheme.pink],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: PartyTheme.purple.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
