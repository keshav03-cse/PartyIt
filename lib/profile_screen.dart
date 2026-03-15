// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:provider/provider.dart';
// import '../app_state.dart';
// import 'package:image_picker/image_picker.dart';
// import 'dart:io';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
//
// import 'map_picker_screen.dart';
//
// class ProfileScreen extends StatefulWidget{
//   @override
//   _ProfileScreenState createState() => _ProfileScreenState();
// }
//
// class _ProfileScreenState extends State<ProfileScreen>{
//   File? _image;
//   bool _loading = false;
//   LatLng? selectedLatLng;
//
//   Future<void> _pick() async{
//     final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
//     if(p!=null) setState(()=> _image = File(p.path));
//   }
//
//   Future<Position> _getLocation() async {
//     bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       throw Exception('Location services disabled');
//     }
//
//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//     }
//
//     if (permission == LocationPermission.deniedForever) {
//       throw Exception('Location permission permanently denied');
//     }
//
//     return await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );
//   }
//
//   Future<void> updateLocation(LatLng? pos) async {
//     if (pos == null) return;
//
//     final uid = FirebaseAuth.instance.currentUser!.uid;
//
//
//     await FirebaseFirestore.instance.collection('users').doc(uid).update({
//       'location': GeoPoint(pos.latitude, pos.longitude),
//     });
//   }
//
//
//
//
//   Future<void> _upload(String uid) async {
//     if (_image == null) return;
//
//     setState(() => _loading = true);
//
//     try {
//       final ref = FirebaseStorage.instance
//           .ref()
//           .child('users/$uid/profile.jpg');
//
//       await ref.putFile(_image!);
//
//       final url = await ref.getDownloadURL();
//
//       await FirebaseFirestore.instance
//           .collection('users')
//           .doc(uid)
//           .update({'photoUrl': url});
//
//       // 🔥 Update app state so UI refreshes everywhere
//       Provider.of<AppState>(context, listen: false)
//           .updatePhoto(url);
//
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Profile photo updated')),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context)
//           .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
//     } finally {
//       setState(() => _loading = false);
//     }
//   }
//
//
//   @override
//   Widget build(BuildContext context){
//     final appState = Provider.of<AppState>(context);
//     final user = appState.currentUser;
//     return Scaffold(
//       appBar: AppBar(title: Text('Profile')),
//       body: Padding(
//         padding: EdgeInsets.all(16),
//         child: Column(
//           children: [
//             if(user!=null) CircleAvatar(
//               radius: 48,
//               backgroundColor: Colors.grey[200],
//               backgroundImage:
//               user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
//               child: user?.photoUrl == null
//                   ? Icon(Icons.person, size: 48, color: Colors.grey)
//                   : null,
//             ),
//
//             SizedBox(height: 8),
//             Text(user?.name ?? ''),
//             SizedBox(height: 8),
//             Text(user?.phone ?? ''),
//             SizedBox(height: 8),
//             ElevatedButton(
//               onPressed: _loading
//                   ? null
//                   : () async {
//                 await _pick();
//                 if (_image != null) {
//                   await _upload(user!.uid);
//                 }
//               },
//               child: _loading
//                   ? CircularProgressIndicator(color: Colors.white)
//                   : Text('Upload Profile Picture'),
//             ),
//
//             SizedBox(height: 20),
//
//             Row(
//               children: [
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     icon: Icon(Icons.my_location),
//                     label: Text('Use My Location'),
//                     onPressed: () async {
//                       final pos = await _getLocation();
//                       final picked = LatLng(pos.latitude, pos.longitude);
//
//                       setState(() => selectedLatLng = picked);
//
//                       await updateLocation(picked); // 🔥 write once
//                     },
//
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     icon: Icon(Icons.map),
//                     label: Text('Pick on Map'),
//                     onPressed: () async {
//                       final LatLng? picked = await Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) => MapPickerScreen(
//                             pos: selectedLatLng ?? LatLng(28.6139, 77.2090),
//                           ),
//                         ),
//                       );
//
//                       if (picked != null) {
//                         setState(() => selectedLatLng = picked);
//                         await updateLocation(picked); // 🔥 write once
//                       }
//                     },
//
//                   ),
//                 ),
//               ],
//             ),
//             if(selectedLatLng!=null)
//               Text("Location Updated successfully"),
//
//             SizedBox(height: 20),
//             ElevatedButton(onPressed: () async { await FirebaseAuth.instance.signOut(); Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false); }, child: Text('Logout'))
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'map_picker_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  File? _image;
  bool _loading = false;
  bool _locationUpdated = false;
  LatLng? selectedLatLng;

  late AnimationController _animCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final p = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (p != null) setState(() => _image = File(p.path));
  }

  Future<Position> _getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services disabled');
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied');
    }
    return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> _updateLocation(LatLng? pos) async {
    if (pos == null) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'location': GeoPoint(pos.latitude, pos.longitude),
    });
  }

  Future<void> _upload(String uid) async {
    if (_image == null) return;
    setState(() => _loading = true);
    try {
      final ref =
      FirebaseStorage.instance.ref().child('users/$uid/profile.jpg');
      await ref.putFile(_image!);
      final url = await ref.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'photoUrl': url});
      Provider.of<AppState>(context, listen: false).updatePhoto(url);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Profile photo updated!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('PROFILE')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Header gradient
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF1A0A2E),
                          Color(0xFF0A0A1A),
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        // Avatar
                        GestureDetector(
                          onTap: () async {
                            await _pick();
                            if (_image != null && user != null) {
                              await _upload(user.uid);
                            }
                          },
                          child: Stack(
                            children: [
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      PartyTheme.purple,
                                      PartyTheme.pink
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: PartyTheme.purple.withOpacity(0.4),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: CircleAvatar(
                                    backgroundColor: PartyTheme.bgCard,
                                    backgroundImage: _image != null
                                        ? FileImage(_image!) as ImageProvider
                                        : user?.photoUrl != null
                                        ? NetworkImage(user!.photoUrl!)
                                        : null,
                                    child: (user?.photoUrl == null && _image == null)
                                        ? const Icon(Icons.person,
                                        size: 48, color: PartyTheme.textSecondary)
                                        : null,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: PartyTheme.purple,
                                    border: Border.all(
                                        color: PartyTheme.bg, width: 2),
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded,
                                      size: 14, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        Text(
                          user?.name ?? 'Party Animal',
                          style: const TextStyle(
                            fontFamily: 'Rajdhani',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: PartyTheme.textPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),

                        Text(
                          user?.phone ?? '',
                          style: const TextStyle(
                            fontSize: 14,
                            color: PartyTheme.textSecondary,
                          ),
                        ),

                        if (user?.city != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.location_on_rounded,
                                  color: PartyTheme.pink, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                user!.city!.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: PartyTheme.textMuted,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 12),

                        // Rating
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: PartyTheme.gold.withOpacity(0.1),
                            border: Border.all(
                                color: PartyTheme.gold.withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: PartyTheme.gold, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                '${user?.ratingAvg.toStringAsFixed(1) ?? '0.0'} (${user?.ratingCount ?? 0} ratings)',
                                style: const TextStyle(
                                  color: PartyTheme.gold,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Content
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Update photo button
                        if (_loading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                  color: PartyTheme.purple, strokeWidth: 2),
                            ),
                          )
                        else
                          GestureDetector(
                            onTap: () async {
                              await _pick();
                              if (_image != null && user != null) {
                                await _upload(user.uid);
                              }
                            },
                            child: _ProfileActionTile(
                              icon: Icons.photo_camera_rounded,
                              label: 'Update Profile Photo',
                              subtitle: 'Tap to change your photo',
                            ),
                          ),

                        const SizedBox(height: 12),

                        const Text(
                          'Update Location',
                          style: TextStyle(
                            fontFamily: 'Rajdhani',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: PartyTheme.textPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 10),

                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final pos = await _getLocation();
                                  final picked =
                                  LatLng(pos.latitude, pos.longitude);
                                  setState(() {
                                    selectedLatLng = picked;
                                    _locationUpdated = true;
                                  });
                                  await _updateLocation(picked);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: PartyTheme.bgElevated,
                                    border: Border.all(color: PartyTheme.border),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.my_location_rounded,
                                          color: PartyTheme.purpleLight,
                                          size: 18),
                                      SizedBox(width: 8),
                                      Text('Use GPS',
                                          style: TextStyle(
                                              color: PartyTheme.textPrimary)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final LatLng? picked = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MapPickerScreen(
                                        pos: selectedLatLng ??
                                            const LatLng(28.6139, 77.2090),
                                      ),
                                    ),
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      selectedLatLng = picked;
                                      _locationUpdated = true;
                                    });
                                    await _updateLocation(picked);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: PartyTheme.bgElevated,
                                    border: Border.all(color: PartyTheme.border),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.map_rounded,
                                          color: PartyTheme.purpleLight,
                                          size: 18),
                                      SizedBox(width: 8),
                                      Text('Pick on Map',
                                          style: TextStyle(
                                              color: PartyTheme.textPrimary)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (_locationUpdated)
                          Container(
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: Colors.green.withOpacity(0.1),
                              border: Border.all(
                                  color: Colors.green.withOpacity(0.4)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.check_circle_rounded,
                                    color: Colors.green, size: 16),
                                SizedBox(width: 8),
                                Text('Location updated successfully',
                                    style: TextStyle(color: Colors.green)),
                              ],
                            ),
                          ),

                        const SizedBox(height: 32),

                        // Logout
                        GestureDetector(
                          onTap: () async {
                            final confirmed = await showPartyConfirmDialog(
                              context,
                              title: 'Logout?',
                              message: 'You will need to log in again to access your account.',
                              confirmLabel: 'Logout',
                              confirmColor: Colors.red,
                              icon: Icons.logout_rounded,
                            );
                            if (confirmed) {
                              await FirebaseAuth.instance.signOut();
                              Navigator.pushNamedAndRemoveUntil(
                                  context, '/login', (_) => false);
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: Colors.red.withOpacity(0.08),
                              border: Border.all(
                                  color: Colors.red.withOpacity(0.3)),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.logout_rounded,
                                    color: Colors.red, size: 18),
                                SizedBox(width: 10),
                                Text(
                                  'Logout',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;

  const _ProfileActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: PartyTheme.bgCard,
        border: Border.all(color: PartyTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: PartyTheme.purple.withOpacity(0.15),
            ),
            child: Icon(icon, color: PartyTheme.purpleLight, size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: PartyTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: PartyTheme.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          const Icon(Icons.chevron_right,
              color: PartyTheme.textMuted, size: 18),
        ],
      ),
    );
  }
}