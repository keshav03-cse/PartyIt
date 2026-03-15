// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:partyit/party_details_screen.dart';
//
// class AttendedPartiesScreen extends StatelessWidget {
//   final String uid;
//
//   const AttendedPartiesScreen({super.key, required this.uid});
//
//   @override
//   Widget build(BuildContext context) {
//
//     final stream = FirebaseFirestore.instance
//         .collection('parties')
//         .where('allUsers', arrayContains: uid)
//         .orderBy('dateTime', descending: true)
//         .snapshots();
//
//
//     return Scaffold(
//       appBar: AppBar(title: const Text("Attended Parties")),
//       body: StreamBuilder<QuerySnapshot>(
//         stream: stream,
//         builder: (c, snap) {
//           if (!snap.hasData) return const Center(child: CircularProgressIndicator());
//
//           final ended = snap.data!.docs.where((d) {
//             final p = d.data() as Map<String, dynamic>;
//             final time = (p['dateTime'] as Timestamp).toDate();
//             return time.isBefore(DateTime.now());
//           }).toList();
//
//           if (ended.isEmpty) {
//             return const Center(child: Text("No attended parties yet"));
//           }
//
//
//           return ListView(
//             children: ended.map((d) {
//               final p = d.data() as Map<String, dynamic>;
//               return ListTile(
//                 title: Text(p['title']),
//                 subtitle: Text("Ended on: ${p['dateTime'].toDate()}"),
//                 trailing: const Icon(Icons.arrow_forward),
//                 onTap: () {
//                   Navigator.push(
//                     context,
//                     MaterialPageRoute(
//                       builder: (_) => PartyDetailsScreen(
//                         partyId: d.id,
//                         fromAttended: true,
//                       ),
//                     ),
//                   );
//                 },
//               );
//             }).toList(),
//           );
//
//         },
//       ),
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:partyit/party_details_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class AttendedPartiesScreen extends StatelessWidget {
  final String uid;
  const AttendedPartiesScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('parties')
        .where('allUsers', arrayContains: uid)
        .orderBy('dateTime', descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('ATTENDED PARTIES')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: StreamBuilder<QuerySnapshot>(
          stream: stream,
          builder: (c, snap) {
            if (!snap.hasData) {
              return const PartyLoadingWidget(message: '🎉 Loading history...');
            }

            final ended = snap.data!.docs.where((d) {
              final p = d.data() as Map<String, dynamic>;
              final time = (p['dateTime'] as Timestamp).toDate();
              return time.isBefore(DateTime.now());
            }).toList();

            if (ended.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text('🎈', style: TextStyle(fontSize: 48)),
                    SizedBox(height: 16),
                    Text(
                      'No attended parties yet',
                      style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 22,
                        color: PartyTheme.textSecondary,
                      ),
                    ),
                    Text(
                      'Join a party to see it here!',
                      style: TextStyle(fontSize: 13, color: PartyTheme.textMuted),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: ended.length,
              itemBuilder: (c, i) {
                final p = ended[i].data() as Map<String, dynamic>;
                final dateTime = (p['dateTime'] as Timestamp).toDate();

                return AnimatedListItem(
                  index: i,
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PartyDetailsScreen(
                          partyId: ended[i].id,
                          fromAttended: true,
                        ),
                      ),
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: PartyTheme.bgCard,
                        border: Border.all(color: PartyTheme.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              gradient: LinearGradient(
                                colors: [
                                  PartyTheme.purple.withOpacity(0.4),
                                  PartyTheme.pink.withOpacity(0.3),
                                ],
                              ),
                            ),
                            child: const Icon(Icons.celebration_rounded, color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p['title'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Rajdhani',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: PartyTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Ended ${dateTime.day}/${dateTime.month}/${dateTime.year}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: PartyTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: PartyTheme.textMuted, size: 18),
                        ],
                      ),
                    ),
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
