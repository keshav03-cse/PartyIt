// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'ai_tags.dart';
// import 'map_picker_screen.dart';
// import 'notification_service.dart';
//
// class CompleteProfileScreen extends StatefulWidget {
//   const CompleteProfileScreen({super.key});
//
//   @override
//   State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
// }
//
// class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final nameCtrl = TextEditingController();
//   final emailCtrl = TextEditingController();
//   final addressCtrl = TextEditingController();
//   LatLng? selectedLatLng;
//   DateTime? _dob;
//   List<String> _selectedInterests = [];
//   final cityController = TextEditingController();
//
//
//
//   bool loading = false;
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
//   Future<void> submit() async {
//     if (!_formKey.currentState!.validate()) return;
//
//     setState(() => loading = true);
//
//     final uid = FirebaseAuth.instance.currentUser!.uid;
//
//     await FirebaseFirestore.instance.collection('users').doc(uid).set({
//       'name': nameCtrl.text.trim(),
//       'email': emailCtrl.text.trim(),
//       'address': addressCtrl.text.trim(),
//       'phone': FirebaseAuth.instance.currentUser!.phoneNumber,
//       'isProfileComplete': true,
//       'createdAt': FieldValue.serverTimestamp(),
//       'location': GeoPoint(selectedLatLng!.latitude, selectedLatLng!.longitude),
//       'dob': Timestamp.fromDate(_dob!),
//       'interests': _selectedInterests,
//       'city': cityController.text.toLowerCase(),
//
//     }, SetOptions(merge: true));
//
//     final token = await NotificationService.getToken();
//
//     await FirebaseFirestore.instance
//         .collection('users')
//         .doc(uid)
//         .update({'fcmToken': token});
//
//
//     Navigator.pushReplacementNamed(context, '/home');
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Complete Profile")),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Form(
//             key: _formKey,
//             child: Column(
//               children: [
//                 TextFormField(
//                   controller: nameCtrl,
//                   textCapitalization: TextCapitalization.words,
//                   decoration: const InputDecoration(labelText: "Name"),
//                   validator: (v) => v!.isEmpty ? "Required" : null,
//                 ),
//                 TextFormField(
//                   controller: emailCtrl,
//                   decoration: const InputDecoration(labelText: "Email"),
//                   validator: (v) => v!.isEmpty ? "Required" : null,
//                 ),
//                 TextFormField(
//                   controller: addressCtrl,
//                   textCapitalization: TextCapitalization.sentences,
//                   decoration: const InputDecoration(labelText: "Address"),
//                   validator: (v) => v!.isEmpty ? "Required" : null,
//                 ),
//                 const SizedBox(height: 20),
//                 TextFormField(
//                   controller: cityController,
//                   textCapitalization: TextCapitalization.words,
//                   decoration: const InputDecoration(labelText: "City"),
//                   validator: (v) => v!.isEmpty ? "Required" : null,
//                 ),
//                 const SizedBox(height: 20),
//                 Text("Date of Birth"),
//                 TextButton(
//                   child: Text(_dob == null ? "Select DOB" : _dob!.toLocal().toString().split(' ')[0]),
//                   onPressed: () async {
//                     final d = await showDatePicker(
//                       context: context,
//                       firstDate: DateTime(1950),
//                       lastDate: DateTime.now(),
//                       initialDate: DateTime(2002),
//                     );
//                     if (d != null) setState(() => _dob = d);
//                   },
//                 ),
//
//                 Text("Your Interests"),
//                 Wrap(
//                   spacing: 6,
//                   children: kPartyTags.map((tag) {
//                     final selected = _selectedInterests.contains(tag);
//                     return FilterChip(
//                       label: Text(tag),
//                       selected: selected,
//                       onSelected: (v) {
//                         setState(() {
//                           selected
//                               ? _selectedInterests.remove(tag)
//                               : _selectedInterests.add(tag);
//                         });
//                       },
//                     );
//                   }).toList(),
//                 ),
//
//                 const SizedBox(height: 20),
//                 Row(
//                   children: [
//                     Expanded(
//                       child: ElevatedButton.icon(
//                         icon: Icon(Icons.my_location),
//                         label: Text('Use My Location'),
//                         onPressed: () async {
//                           final pos = await _getLocation();
//                           setState(() {
//                             selectedLatLng = LatLng(pos.latitude, pos.longitude);
//                           });
//                         },
//                       ),
//                     ),
//                     const SizedBox(width: 10),
//                     Expanded(
//                       child: ElevatedButton.icon(
//                         icon: Icon(Icons.map),
//                         label: Text('Pick on Map'),
//                         onPressed: () async {
//                           final LatLng? picked = await Navigator.push(
//                             context,
//                             MaterialPageRoute(builder: (_) => MapPickerScreen(pos: selectedLatLng ?? LatLng(28.6139, 77.2090))),
//                           );
//                           if (picked != null) {
//                             setState(() => selectedLatLng = picked);
//                           }
//                         },
//                       ),
//                     ),
//                   ],
//                 ),
//
//                 if (selectedLatLng != null)
//                   Padding(
//                     padding: const EdgeInsets.only(top: 8),
//                     child: Text(
//                       'Location selected ✔',
//                       style: TextStyle(color: Colors.green),
//                     ),
//                   ),
//                 const SizedBox(height: 20),
//                 ElevatedButton(
//                   onPressed: loading ? null : submit,
//                   child: loading
//                       ? const CircularProgressIndicator()
//                       : const Text("Save"),
//                 ),
//                 const SizedBox(height: 40),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'ai_tags.dart';
import 'map_picker_screen.dart';
import 'notification_service.dart';
import 'main.dart';
import 'party_widgets.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});
  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final cityController = TextEditingController();
  LatLng? selectedLatLng;
  DateTime? _dob;
  List<String> _selectedInterests = [];
  bool loading = false;

  late AnimationController _animCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
    _fade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    addressCtrl.dispose();
    cityController.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<Position> _getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services disabled');
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.deniedForever) throw Exception('Location permission permanently denied');
    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedLatLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select your location')));
      return;
    }
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select your date of birth')));
      return;
    }

    setState(() => loading = true);

    final uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'name': nameCtrl.text.trim(),
      'email': emailCtrl.text.trim(),
      'address': addressCtrl.text.trim(),
      'phone': FirebaseAuth.instance.currentUser!.phoneNumber,
      'isProfileComplete': true,
      'createdAt': FieldValue.serverTimestamp(),
      'location': GeoPoint(selectedLatLng!.latitude, selectedLatLng!.longitude),
      'dob': Timestamp.fromDate(_dob!),
      'interests': _selectedInterests,
      'city': cityController.text.toLowerCase(),
    }, SetOptions(merge: true));

    final token = await NotificationService.getToken();
    await FirebaseFirestore.instance.collection('users').doc(uid).update({'fcmToken': token});

    Navigator.pushReplacementNamed(context, '/home');
  }

  Widget _buildField(TextEditingController ctrl, String label, {String? hint, TextCapitalization cap = TextCapitalization.none, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        textCapitalization: cap,
        validator: validator ?? (v) => v!.isEmpty ? 'Required' : null,
        style: const TextStyle(color: PartyTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: const TextStyle(color: PartyTheme.textMuted),
          filled: true,
          fillColor: PartyTheme.bgElevated,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: PartyTheme.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: PartyTheme.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: PartyTheme.purple, width: 2)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
          labelStyle: const TextStyle(color: PartyTheme.textSecondary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(title: const Text('COMPLETE PROFILE')),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FadeTransition(
          opacity: _fade,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: [PartyTheme.purple.withOpacity(0.15), PartyTheme.pink.withOpacity(0.1)],
                      ),
                      border: Border.all(color: PartyTheme.purple.withOpacity(0.3)),
                    ),
                    child: const Row(
                      children: [
                        Text('🎊', style: TextStyle(fontSize: 28)),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Almost there!', style: TextStyle(fontFamily: 'Rajdhani', fontSize: 18, fontWeight: FontWeight.w700, color: PartyTheme.textPrimary)),
                              Text('Complete your profile to start partying', style: TextStyle(fontSize: 12, color: PartyTheme.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  _buildField(nameCtrl, 'Full Name', hint: 'Your name', cap: TextCapitalization.words),
                  _buildField(emailCtrl, 'Email', hint: 'your@email.com'),
                  _buildField(addressCtrl, 'Address', hint: 'Your address', cap: TextCapitalization.sentences),
                  _buildField(cityController, 'City', hint: 'e.g. Delhi', cap: TextCapitalization.words),

                  // DOB
                  const SizedBox(height: 4),
                  const Text('Date of Birth', style: TextStyle(fontFamily: 'Rajdhani', fontSize: 16, fontWeight: FontWeight.w700, color: PartyTheme.textPrimary)),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        firstDate: DateTime(1950),
                        lastDate: DateTime.now().subtract(const Duration(days: 365 * 13)),
                        initialDate: DateTime(2002),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.dark(primary: PartyTheme.purple, surface: PartyTheme.bgElevated)),
                          child: child!,
                        ),
                      );
                      if (d != null) setState(() => _dob = d);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: PartyTheme.bgElevated,
                        border: Border.all(color: _dob != null ? PartyTheme.purple : PartyTheme.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.cake_rounded, color: _dob != null ? PartyTheme.purple : PartyTheme.textSecondary, size: 18),
                          const SizedBox(width: 10),
                          Text(
                            _dob == null ? 'Select date of birth' : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
                            style: TextStyle(color: _dob != null ? PartyTheme.textPrimary : PartyTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Interests
                  const Text('Your Interests', style: TextStyle(fontFamily: 'Rajdhani', fontSize: 16, fontWeight: FontWeight.w700, color: PartyTheme.textPrimary)),
                  const SizedBox(height: 4),
                  const Text('Pick what you love 🎉', style: TextStyle(fontSize: 12, color: PartyTheme.textSecondary)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kPartyTags.map((tag) {
                      final selected = _selectedInterests.contains(tag);
                      return PartyTagChip(
                        label: tag,
                        selected: selected,
                        onTap: () => setState(() {
                          selected ? _selectedInterests.remove(tag) : _selectedInterests.add(tag);
                        }),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  // Location
                  const Text('Your Location', style: TextStyle(fontFamily: 'Rajdhani', fontSize: 16, fontWeight: FontWeight.w700, color: PartyTheme.textPrimary)),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            final pos = await _getLocation();
                            setState(() => selectedLatLng = LatLng(pos.latitude, pos.longitude));
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: PartyTheme.bgElevated,
                              border: Border.all(color: PartyTheme.border),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.my_location_rounded, color: PartyTheme.purpleLight, size: 18),
                                SizedBox(width: 8),
                                Text('Use GPS', style: TextStyle(color: PartyTheme.textPrimary)),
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
                              MaterialPageRoute(builder: (_) => MapPickerScreen(pos: selectedLatLng ?? const LatLng(28.6139, 77.2090))),
                            );
                            if (picked != null) setState(() => selectedLatLng = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: PartyTheme.bgElevated,
                              border: Border.all(color: PartyTheme.border),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.map_rounded, color: PartyTheme.purpleLight, size: 18),
                                SizedBox(width: 8),
                                Text('Pick on Map', style: TextStyle(color: PartyTheme.textPrimary)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (selectedLatLng != null)
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.green.withOpacity(0.1),
                        border: Border.all(color: Colors.green.withOpacity(0.4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Text('Location selected ✔', style: TextStyle(color: Colors.green)),
                        ],
                      ),
                    ),

                  const SizedBox(height: 28),

                  NeonButton(
                    label: 'LET\'S PARTY! 🎉',
                    isLoading: loading,
                    width: double.infinity,
                    onPressed: submit,
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
