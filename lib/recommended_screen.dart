// import 'package:flutter/material.dart';
// import 'package:partyit/party_details_screen.dart';
// import 'package:partyit/party_model.dart';
// import 'package:provider/provider.dart';
//
// import 'app_state.dart';
// import 'firestore_service.dart';
//
// class RecommendedScreen extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     final user = Provider.of<AppState>(context).currentUser!;
//
//     return Scaffold(
//       appBar: AppBar(title: Text("Recommended Parties")),
//       body: FutureBuilder<List<PartyModel>>(
//         future: FirestoreService().getRecommendedParties(user),
//         builder: (c, s) {
//           if (!s.hasData) return Center(child: CircularProgressIndicator());
//           final list = s.data!;
//
//           return ListView.builder(
//             itemCount: list.length,
//             itemBuilder: (c, i) {
//               final p = list[i];
//               return ListTile(
//                 leading: CircleAvatar(backgroundImage: NetworkImage(p.gallery[0])),
//                 title: Text(p.title),
//                 subtitle: Text("${p.city} • ₹${p.price}"),
//                 onTap: () => Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => PartyDetailsScreen(partyId: p.id),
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
import 'package:partyit/party_details_screen.dart';
import 'package:partyit/party_model.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'firestore_service.dart';
import 'main.dart';
import 'party_widgets.dart';

class RecommendedScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AppState>(context).currentUser!;

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('FOR YOU')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FutureBuilder<List<PartyModel>>(
          future: FirestoreService().getRecommendedParties(user),
          builder: (c, s) {
            if (!s.hasData) {
              return const PartyLoadingWidget(message: '✨ Finding your vibe...');
            }

            final list = s.data!;

            if (list.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🔍', style: TextStyle(fontSize: 48)),
                    SizedBox(height: 16),
                    Text(
                      'No recommendations yet',
                      style: TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 22,
                        color: PartyTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: list.length,
              itemBuilder: (c, i) {
                final p = list[i];
                return AnimatedListItem(
                  index: i,
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => PartyDetailsScreen(partyId: p.id)),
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
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: p.gallery.isNotEmpty
                                ? Image.network(p.gallery[0], width: 60, height: 60, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 60, height: 60, color: PartyTheme.bgElevated,
                                  child: const Icon(Icons.image, color: PartyTheme.textMuted),
                                ))
                                : Container(
                              width: 60, height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: const LinearGradient(colors: [PartyTheme.purple, PartyTheme.pink]),
                              ),
                              child: const Icon(Icons.celebration, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.title,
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
                                  '${p.city} • ${p.entryType == 'Free' ? 'FREE' : '₹${p.price.toInt()}'}',
                                  style: const TextStyle(fontSize: 12, color: PartyTheme.textSecondary),
                                ),
                                if (p.reasons.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      p.reasons.first.replaceAll('🌠', '✨'),
                                      style: const TextStyle(fontSize: 11, color: PartyTheme.purpleLight),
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