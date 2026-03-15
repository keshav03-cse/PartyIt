// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
//
// class GuestProfileScreen extends StatelessWidget {
//   final String userId;
//   const GuestProfileScreen({super.key, required this.userId});
//
//   Widget _buildProfileImage(String? photoUrl) {
//     if (photoUrl == null || photoUrl.trim().isEmpty) {
//       return Container(
//         color: Colors.grey.shade300,
//         child: const Center(
//           child: Icon(Icons.person, size: 80, color: Colors.grey),
//         ),
//       );
//     }
//
//     return Image.network(
//       photoUrl,
//       fit: BoxFit.cover,
//       errorBuilder: (context, error, stackTrace) {
//         return Container(
//           color: Colors.grey.shade300,
//           child: const Center(
//             child: Icon(Icons.person, size: 80, color: Colors.grey),
//           ),
//         );
//       },
//       loadingBuilder: (context, child, progress) {
//         if (progress == null) return child;
//         return const Center(child: CircularProgressIndicator());
//       },
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Guest Details")),
//       body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
//     stream: FirebaseFirestore.instance
//         .collection('users')
//         .doc(userId)
//         .snapshots(),
//     builder: (context, snapshot) {
//
//       if (snapshot.connectionState == ConnectionState.waiting) {
//         return const Center(child: CircularProgressIndicator());
//       }
//
//       if (!snapshot.hasData || !snapshot.data!.exists) {
//         return const Center(child: Text("User not found"));
//       }
//
//       final data = snapshot.data!.data();
//       if (data == null) {
//         return const Center(child: Text("No user data"));
//       }
//
//       final String name = data['name']?.toString() ?? "Unknown";
//       final String email = data['email']?.toString() ?? "Not provided";
//       final String address = data['address']?.toString() ?? "Not provided";
//       final String photoUrl = data['photoUrl']?.toString() ?? "";
//
//       final ratings = data['ratings'] ?? {'avg': 0.0, 'count': 0};
//
//       return Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//
//             Container(
//               height: MediaQuery.of(context).size.height * 0.4,
//               width: MediaQuery.of(context).size.width * 0.9,
//               clipBehavior: Clip.hardEdge,
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: _buildProfileImage(photoUrl),
//             ),
//
//             const SizedBox(height: 12),
//
//             Text("Name: $name"),
//             Text("Email: $email"),
//             Text("Address: $address"),
//
//             const SizedBox(height: 12),
//
//             Row(
//               children: [
//                 const Text("Guest Rating : "),
//                 const Icon(Icons.star, color: Colors.amber),
//                 const SizedBox(width: 5),
//                 Text(
//                   "${(ratings['avg'] ?? 0).toDouble().toStringAsFixed(1)}  (${ratings['count'] ?? 0})",
//                 ),
//               ],
//             ),
//           ],
//         ),
//       );
//     },
//     ),
//
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'main.dart';
import 'party_widgets.dart';

class GuestProfileScreen extends StatelessWidget {
  final String userId;
  const GuestProfileScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('GUEST PROFILE')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const PartyLoadingWidget();
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(child: Text('User not found', style: TextStyle(color: PartyTheme.textSecondary)));
            }

            final data = snapshot.data!.data();
            if (data == null) return const SizedBox();

            final name = data['name']?.toString() ?? 'Unknown';
            final email = data['email']?.toString() ?? 'Not provided';
            final address = data['address']?.toString() ?? 'Not provided';
            final photoUrl = data['photoUrl']?.toString() ?? '';
            final ratings = data['ratings'] ?? {'avg': 0.0, 'count': 0};
            final interests = List<String>.from(data['interests'] ?? []);
            final city = data['city']?.toString() ?? '';

            return SingleChildScrollView(
              child: Column(
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1A0A2E), Color(0xFF0A0A1A)],
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(colors: [PartyTheme.purple, PartyTheme.pink]),
                            boxShadow: [BoxShadow(color: PartyTheme.purple.withOpacity(0.4), blurRadius: 20)],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: CircleAvatar(
                              backgroundColor: PartyTheme.bgCard,
                              backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                              child: photoUrl.isEmpty
                                  ? const Icon(Icons.person, size: 40, color: PartyTheme.textSecondary)
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(name, style: const TextStyle(fontFamily: 'Rajdhani', fontSize: 24, fontWeight: FontWeight.w700, color: PartyTheme.textPrimary)),
                        if (city.isNotEmpty)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.location_on_rounded, color: PartyTheme.pink, size: 12),
                              const SizedBox(width: 4),
                              Text(city.toUpperCase(), style: const TextStyle(fontSize: 11, color: PartyTheme.textSecondary, letterSpacing: 1)),
                            ],
                          ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Rating
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: PartyTheme.bgCard,
                            border: Border.all(color: PartyTheme.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.star_rounded, color: PartyTheme.gold, size: 20),
                              const SizedBox(width: 8),
                              const Text('Guest Rating', style: TextStyle(color: PartyTheme.textSecondary)),
                              const Spacer(),
                              Text(
                                '${(ratings['avg'] ?? 0).toDouble().toStringAsFixed(1)} (${ratings['count'] ?? 0})',
                                style: const TextStyle(color: PartyTheme.textPrimary, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Info
                        _InfoTile(icon: Icons.email_rounded, label: 'Email', value: email),
                        const SizedBox(height: 10),
                        _InfoTile(icon: Icons.home_rounded, label: 'Address', value: address),

                        if (interests.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const Text('Interests', style: TextStyle(fontFamily: 'Rajdhani', fontSize: 16, fontWeight: FontWeight.w700, color: PartyTheme.textPrimary)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: interests.map((i) => PartyTagChip(label: i, selected: true)).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: PartyTheme.bgCard,
        border: Border.all(color: PartyTheme.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: PartyTheme.textSecondary, size: 18),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: PartyTheme.textMuted)),
              Text(value, style: const TextStyle(color: PartyTheme.textPrimary, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }
}
