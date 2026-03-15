// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:provider/provider.dart';
// import '../firestore_service.dart';
// import '../app_state.dart';
// import '../request_status.dart';
// import 'guest_profile_screen.dart';
//
//
// class HostRequestsScreen extends StatelessWidget {
//   final String partyId;
//   HostRequestsScreen({required this.partyId});
//
//   @override
//   Widget build(BuildContext context) {
//     final fs = FirestoreService();
//     final hostId = Provider.of<AppState>(context).currentUser!.uid;
//     final hostName = Provider.of<AppState>(context).currentUser!.name;
//     final hostPhoto = Provider.of<AppState>(context).currentUser!.photoUrl;
//     print(partyId);
//     print(hostId);
//     print(hostName);
//
//
//     return Scaffold(
//       appBar: AppBar(title: Text('Join Requests')),
//       body: StreamBuilder<QuerySnapshot>(
//         stream: FirebaseFirestore.instance
//             .collection('requests')
//             .where('partyId', isEqualTo: partyId)
//             .orderBy('createdAt', descending: true)
//             .snapshots(),
//         builder: (context, snapshot) {
//           if (!snapshot.hasData) {
//             return Center(child: CircularProgressIndicator());
//           }
//
//           final docs = snapshot.data!.docs;
//           if (docs.isEmpty) {
//             return Center(child: Text('No requests yet'));
//           }
//
//           return ListView.builder(
//             itemCount: docs.length,
//             itemBuilder: (context, index) {
//               final d = docs[index];
//               final guestId = d['guestId'];
//               final status = d['status'];
//
//               return Card(
//                 margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                 child: ListTile(
//                   title: Text(
//                     status == RequestStatus.pending
//                         ? '⏳ Pending Request'
//                         : status == RequestStatus.accepted
//                         ? '🎉 Accepted'
//                         : '❌ Rejected',
//                   ),
//                   subtitle: Text('Tap to view guest profile'),
//                   onTap: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (_) =>
//                             GuestProfileScreen(userId: guestId),
//                       ),
//                     );
//                   },
//                   trailing: Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//
//                       /// 🔵 PENDING → ACCEPT / REJECT
//                       if (status == RequestStatus.pending) ...[
//                         IconButton(
//                           icon:
//                           Icon(Icons.check, color: Colors.green),
//                             onPressed: () async {
//
//                               final guestDoc = await FirebaseFirestore.instance
//                                   .collection('users')
//                                   .doc(guestId)
//                                   .get();
//
//                               final guestName = guestDoc['name'];
//                               final guestPhoto = (guestDoc.data()?['photoUrl'] ?? "").toString().trim();
//
//
//                               await fs.acceptRequest(
//                                 d.id,
//                                 partyId,
//                                 guestId,
//                               );
//
//                               final chatId = await fs.createChatIfNotExists(
//                                 partyId: partyId,
//                                 hostId: hostId,
//                                 hostName: hostName,
//                                 hostPhoto: (hostPhoto ?? "").toString().trim(),
//                                 guestPhoto: guestPhoto,
//                                 guestId: guestId,
//                                 guestName: guestName,
//                               );
//
//                               print("CHAT CREATED => $chatId");
//
//
//                             }
//
//                         ),
//                         IconButton(
//                           icon:
//                           Icon(Icons.close, color: Colors.red),
//                           onPressed: () =>
//                               fs.rejectRequest(d.id),
//                         ),
//                       ],
//
//                       /// 🟢 ACCEPTED → UNDO
//               if (status == RequestStatus.accepted)
//               TextButton.icon(
//               icon: Icon(Icons.undo),
//               label: Text('Undo'),
//               onPressed: () async {
//
//
//               await fs.undoRequestDecision(
//               requestId: d.id,
//               partyId: partyId,
//               guestId: guestId,
//               wasAccepted: true,
//               );
//               },
//               ),
//
//
//               /// 🔴 REJECTED → UNDO
//                       if (status == RequestStatus.rejected)
//                         TextButton.icon(
//                           icon: Icon(Icons.undo, size: 18),
//                           label: Text('Undo'),
//                           onPressed: () async {
//                             await fs.undoRequestDecision(
//                               requestId: d.id,
//                               partyId: partyId,
//                               guestId: guestId,
//                               wasAccepted: false,
//                             );
//                           },
//                         ),
//                     ],
//                   ),
//                 ),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../firestore_service.dart';
import '../app_state.dart';
import '../request_status.dart';
import 'guest_profile_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class HostRequestsScreen extends StatelessWidget {
  final String partyId;

  const HostRequestsScreen({required this.partyId});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    final hostId = Provider.of<AppState>(context).currentUser!.uid;
    final hostName = Provider.of<AppState>(context).currentUser!.name;
    final hostPhoto = Provider.of<AppState>(context).currentUser!.photoUrl;

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('JOIN REQUESTS')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('requests')
              .where('partyId', isEqualTo: partyId)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const PartyLoadingWidget(
                  message: '📋 Loading requests...');
            }

            final docs = snapshot.data!.docs;

            if (docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('📭', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 16),
                    const Text(
                      'No requests yet',
                      style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 22,
                        color: PartyTheme.textSecondary,
                      ),
                    ),
                    const Text(
                      'Share your party to get more guests!',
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
              itemBuilder: (context, index) {
                final d = docs[index];
                final guestId = d['guestId'];
                final status = d['status'];

                return AnimatedListItem(
                  index: index,
                  child: FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(guestId)
                        .get(),
                    builder: (context, userSnap) {
                      final guestName = userSnap.data?['name'] ?? 'Guest';
                      final guestPhoto =
                          userSnap.data?['photoUrl']?.toString() ?? '';

                      return Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 5),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: PartyTheme.bgCard,
                          border: Border.all(color: PartyTheme.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          GuestProfileScreen(userId: guestId),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: PartyTheme.bgElevated,
                                        backgroundImage: guestPhoto.isNotEmpty
                                            ? NetworkImage(guestPhoto)
                                            : null,
                                        child: guestPhoto.isEmpty
                                            ? const Icon(Icons.person,
                                            color: PartyTheme.textSecondary)
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            guestName,
                                            style: const TextStyle(
                                              fontFamily: 'Rajdhani',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: PartyTheme.textPrimary,
                                            ),
                                          ),
                                          const Text(
                                            'Tap to view profile',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: PartyTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                StatusBadge(status: status),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // Action buttons
                            if (status == RequestStatus.pending)
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () async {
                                        final confirmed =
                                        await showPartyConfirmDialog(
                                          context,
                                          title: 'Reject Request?',
                                          message:
                                          'Reject $guestName\'s request to join your party?',
                                          confirmLabel: 'Reject',
                                          confirmColor: Colors.red,
                                          icon: Icons.cancel_rounded,
                                        );
                                        if (confirmed) {
                                          await fs.rejectRequest(d.id);
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(10),
                                          color: Colors.red.withOpacity(0.1),
                                          border: Border.all(
                                              color:
                                              Colors.red.withOpacity(0.4)),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.close_rounded,
                                                color: Colors.red, size: 16),
                                            SizedBox(width: 6),
                                            Text('Reject',
                                                style: TextStyle(
                                                    color: Colors.red,
                                                    fontWeight:
                                                    FontWeight.w600)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () async {
                                        final confirmed =
                                        await showPartyConfirmDialog(
                                          context,
                                          title: 'Accept Request?',
                                          message:
                                          'Accept $guestName\'s request to join your party? A chat will be created.',
                                          confirmLabel: 'Accept',
                                          confirmColor: Colors.green,
                                          icon: Icons.check_circle_rounded,
                                        );
                                        if (!confirmed) return;

                                        final guestDoc =
                                        await FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(guestId)
                                            .get();
                                        final gName = guestDoc['name'];
                                        final gPhoto = (guestDoc.data()
                                        ?['photoUrl'] ??
                                            '')
                                            .toString()
                                            .trim();

                                        await fs.acceptRequest(
                                            d.id, partyId, guestId);

                                        await fs.createChatIfNotExists(
                                          partyId: partyId,
                                          hostId: hostId,
                                          hostName: hostName,
                                          hostPhoto: (hostPhoto ?? '')
                                              .toString()
                                              .trim(),
                                          guestPhoto: gPhoto,
                                          guestId: guestId,
                                          guestName: gName,
                                        );

                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  '🎉 $gName accepted!'),
                                            ),
                                          );
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(10),
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.green.withOpacity(0.3),
                                              Colors.green.withOpacity(0.15),
                                            ],
                                          ),
                                          border: Border.all(
                                              color: Colors.green
                                                  .withOpacity(0.5)),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.check_rounded,
                                                color: Colors.green, size: 16),
                                            SizedBox(width: 6),
                                            Text('Accept',
                                                style: TextStyle(
                                                    color: Colors.green,
                                                    fontWeight:
                                                    FontWeight.w600)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                            if (status == RequestStatus.accepted ||
                                status == RequestStatus.rejected)
                              TextButton.icon(
                                icon: const Icon(Icons.undo_rounded,
                                    size: 16),
                                label: const Text('Undo Decision'),
                                style: TextButton.styleFrom(
                                  foregroundColor: PartyTheme.textSecondary,
                                ),
                                onPressed: () async {
                                  final confirmed = await showPartyConfirmDialog(
                                    context,
                                    title: 'Undo Decision?',
                                    message:
                                    'This will reset $guestName\'s request back to pending.',
                                    confirmLabel: 'Undo',
                                    icon: Icons.undo_rounded,
                                  );
                                  if (confirmed) {
                                    await fs.undoRequestDecision(
                                      requestId: d.id,
                                      partyId: partyId,
                                      guestId: guestId,
                                      wasAccepted:
                                      status == RequestStatus.accepted,
                                    );
                                  }
                                },
                              ),
                          ],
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
    );
  }
}
