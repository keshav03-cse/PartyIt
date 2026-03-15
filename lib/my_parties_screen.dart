//
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../firestore_service.dart';
// import '../app_state.dart';
// import 'host_requests_screen.dart';
//
// class MyPartiesScreen extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     final user = Provider.of<AppState>(context).currentUser!;
//     final FirestoreService _fs = FirestoreService();
//
//     return Scaffold(
//       appBar: AppBar(title: Text('My Parties')),
//       body: StreamBuilder(
//         stream: _fs.streamMyParties(user.uid),
//         builder: (context, snapshot) {
//           if (!snapshot.hasData) {
//             return Center(child: CircularProgressIndicator());
//           }
//
//           final parties = snapshot.data!;
//           if (parties.isEmpty) {
//             return Center(child: Text('You have not hosted any parties.'));
//           }
//
//           return ListView.builder(
//             itemCount: parties.length,
//             itemBuilder: (context, i) {
//               final party = parties[i];
//
//               return StreamBuilder<int>(
//                 stream: _fs.streamPendingRequestCount(party.id),
//                 builder: (context, countSnap) {
//                   final pendingCount = countSnap.data ?? 0;
//
//                   return ListTile(
//                     title: Text(party.title),
//                     subtitle: Text(party.dateTime.toString()),
//                     trailing: pendingCount > 0
//                         ? CircleAvatar(
//                       radius: 12,
//                       backgroundColor: Colors.red,
//                       child: Text(
//                         pendingCount.toString(),
//                         style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 12,
//                         ),
//                       ),
//                     )
//                         : Icon(Icons.chevron_right),
//                     onTap: () {
//                       print(party.id);
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) =>
//                               HostRequestsScreen(partyId:party.id),
//                         ),
//                       );
//                     },
//                   );
//                 },
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }
//

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../firestore_service.dart';
import '../app_state.dart';
import 'host_requests_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class MyPartiesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AppState>(context).currentUser!;
    final FirestoreService _fs = FirestoreService();

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('MY PARTIES')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: StreamBuilder(
          stream: _fs.streamMyParties(user.uid),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const PartyLoadingWidget(message: '🎊 Loading your parties...');
            }

            final parties = snapshot.data!;

            if (parties.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🎪', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 16),
                    const Text(
                      'No parties hosted yet',
                      style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 22,
                        color: PartyTheme.textSecondary,
                      ),
                    ),
                    const Text(
                      'Host your first party!',
                      style: TextStyle(fontSize: 13, color: PartyTheme.textMuted),
                    ),
                    const SizedBox(height: 24),
                    NeonButton(
                      label: 'Create Party',
                      icon: Icons.add_rounded,
                      onPressed: () => Navigator.pushNamed(context, '/create'),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: parties.length,
              itemBuilder: (context, i) {
                final party = parties[i];

                return AnimatedListItem(
                  index: i,
                  child: StreamBuilder<int>(
                    stream: _fs.streamPendingRequestCount(party.id),
                    builder: (context, countSnap) {
                      final pendingCount = countSnap.data ?? 0;

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  HostRequestsScreen(partyId: party.id),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 5),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: PartyTheme.bgCard,
                            border: Border.all(
                              color: pendingCount > 0
                                  ? PartyTheme.purple.withOpacity(0.4)
                                  : PartyTheme.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: party.gallery.isNotEmpty
                                    ? Image.network(
                                  party.gallery[0],
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 60,
                                    height: 60,
                                    color: PartyTheme.bgElevated,
                                    child: const Icon(Icons.celebration,
                                        color: PartyTheme.purple),
                                  ),
                                )
                                    : Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    gradient: const LinearGradient(
                                      colors: [
                                        PartyTheme.purple,
                                        PartyTheme.pink
                                      ],
                                    ),
                                  ),
                                  child: const Icon(Icons.celebration,
                                      color: Colors.white, size: 28),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      party.title,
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
                                      party.city,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: PartyTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${party.dateTime.day}/${party.dateTime.month}/${party.dateTime.year}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: PartyTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (pendingCount > 0) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: PartyTheme.purple.withOpacity(0.2),
                                    border: Border.all(
                                        color: PartyTheme.purple.withOpacity(0.5)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.notifications_active_rounded,
                                          color: PartyTheme.purpleLight, size: 12),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$pendingCount',
                                        style: const TextStyle(
                                          color: PartyTheme.purpleLight,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                const Icon(Icons.chevron_right,
                                    color: PartyTheme.textMuted, size: 18),
                              ],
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
    );
  }
}
