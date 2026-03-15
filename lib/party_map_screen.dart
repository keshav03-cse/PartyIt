import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:http/http.dart' as http;

class PartyMapScreen extends StatefulWidget {
  final LatLng partyLatLng;
  final String partyTitle;

  PartyMapScreen({
    required this.partyLatLng,
    required this.partyTitle,
  });

  @override
  State<PartyMapScreen> createState() => _PartyMapScreenState();
}

class _PartyMapScreenState extends State<PartyMapScreen> {
  GoogleMapController? _mapController;
  final Set<Polyline> _polylines = {};
  String? distance;
  String? duration;
  bool loadingRoute = false;

  String darkPurpleMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#1a0f2e"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#bb86fc"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#000000"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#311b92"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#4527a0"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#4a148c"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#2c1259"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#5e35b1"}]}
]
''';

  static const String googleApiKey = 'AIzaSyAVv_t9uLQ6PK7gTtOX8DxlwBJxCGcjSdU';

  Future<Position> _getUserLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> _showDirections() async {
    setState(() => loadingRoute = true);

    final userPos = await _getUserLocation();
    final origin =
    LatLng(userPos.latitude, userPos.longitude);
    final destination = widget.partyLatLng;

    final url =
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '&mode=driving'
        '&key=$googleApiKey';

    final response = await http.get(Uri.parse(url));
    final data = json.decode(response.body);

    if (data['routes'].isEmpty) {
      setState(() => loadingRoute = false);
      return;
    }

    final route = data['routes'][0];
    final leg = route['legs'][0];

    distance = leg['distance']['text'];
    duration = leg['duration']['text'];

    final polylinePoints =
    PolylinePoints.decodePolyline(
      route['overview_polyline']['points'],
    );

    final polylineCoords = polylinePoints
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();

    setState(() {
      _polylines.clear();
      _polylines.add(
        Polyline(
          polylineId: PolylineId('route'),
          points: polylineCoords,
          width: 5,
          color: Colors.blue,
        ),
      );
      loadingRoute = false;
    });

    LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
      double x0 = list.first.latitude;
      double x1 = list.first.latitude;
      double y0 = list.first.longitude;
      double y1 = list.first.longitude;

      for (LatLng latLng in list) {
        if (latLng.latitude > x1) x1 = latLng.latitude;
        if (latLng.latitude < x0) x0 = latLng.latitude;
        if (latLng.longitude > y1) y1 = latLng.longitude;
        if (latLng.longitude < y0) y0 = latLng.longitude;
      }

      return LatLngBounds(
        southwest: LatLng(x0, y0),
        northeast: LatLng(x1, y1),
      );
    }


    final bounds = _boundsFromLatLngList(polylineCoords);

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 80),
    );

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.partyTitle)),
      body: SafeArea(
        top: true,
        bottom: true,
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.partyLatLng,
                zoom: 13,
              ),
              onMapCreated: (c) {
                _mapController = c;
                _mapController?.setMapStyle(darkPurpleMapStyle);
              },
              markers: {
                Marker(
                  markerId: MarkerId('party'),
                  position: widget.partyLatLng,
                  infoWindow: InfoWindow(title: widget.partyTitle),
                ),
              },
              polylines: _polylines,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
            ),

            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: Column(
                children: [
                  if (distance != null && duration != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '🚗 $distance • ⏱ $duration',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),

                  SizedBox(height: 8),

                  ElevatedButton.icon(
                    icon: Icon(Icons.directions),
                    label: loadingRoute
                        ? CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : Text('Show Directions'),
                    onPressed: loadingRoute ? null : _showDirections,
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
