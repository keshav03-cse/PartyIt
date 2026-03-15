// import 'package:flutter/material.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
//
// class MapPickerScreen extends StatefulWidget {
//   final LatLng pos;
//   MapPickerScreen({required this.pos});
//   @override
//   State<MapPickerScreen> createState() => _MapPickerScreenState();
//
// }
//
// class _MapPickerScreenState extends State<MapPickerScreen> {
//    // default
//   LatLng _picked = LatLng(28.6139, 77.2090);
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Pick Party Location')),
//       body: GoogleMap(
//         initialCameraPosition: CameraPosition(
//           target: _picked,
//           zoom: 8,
//         ),
//         myLocationButtonEnabled: true,
//         myLocationEnabled: true,
//         onTap: (pos) => setState(() => _picked = pos),
//         markers: {
//           Marker(markerId: MarkerId('picked'), position: _picked),
//         },
//       ),
//       floatingActionButton: FloatingActionButton.extended(
//         label: const Text('Confirm'),
//         icon: const Icon(Icons.check),
//         onPressed: () => Navigator.pop(context, _picked),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'main.dart';

class MapPickerScreen extends StatefulWidget {
  final LatLng pos;
  const MapPickerScreen({required this.pos});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _picked;

  @override
  void initState() {
    super.initState();
    _picked = widget.pos;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(
        title: const Text('PICK LOCATION'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: true,
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(target: _picked, zoom: 8),
              myLocationButtonEnabled: true,
              myLocationEnabled: true,
              onTap: (pos) => setState(() => _picked = pos),
              markers: {
                Marker(markerId: const MarkerId('picked'), position: _picked),
              },
            ),
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: PartyTheme.bgCard.withOpacity(0.9),
                  border: Border.all(color: PartyTheme.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.touch_app_rounded, color: PartyTheme.purpleLight, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Tap on map to set party location',
                      style: TextStyle(color: PartyTheme.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context, _picked),
        backgroundColor: PartyTheme.purple,
        icon: const Icon(Icons.check_rounded, color: Colors.white),
        label: const Text(
          'CONFIRM',
          style: TextStyle(fontFamily: 'Rajdhani', fontWeight: FontWeight.w700, letterSpacing: 1, color: Colors.white),
        ),
      ),
    );
  }
}
