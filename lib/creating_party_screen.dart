import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';

import '../app_state.dart';
import '../firestore_service.dart';

class CreatingPartyScreen extends StatefulWidget {
  final Map<String, dynamic> partyData;
  final List<File> images;

  const CreatingPartyScreen({
    Key? key,
    required this.partyData,
    required this.images,
  }) : super(key: key);

  @override
  State<CreatingPartyScreen> createState() => _CreatingPartyScreenState();
}

class _CreatingPartyScreenState extends State<CreatingPartyScreen> {
  final List<String> lotties = [
    'assets/party1.json',
    'assets/party2.json',
    'assets/party3.json',
    'assets/party4.json',
    'assets/party5.json',
    'assets/party6.json'
  ];

  int currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startAnimationLoop();
    _createParty();
  }

  void _startAnimationLoop() {
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      setState(() {
        currentIndex = (currentIndex + 1) % lotties.length;
      });
    });
  }

  Future<List<String>> _uploadGallery(String partyId) async {
    List<String> urls = [];
    for (var img in widget.images) {
      final ref = FirebaseStorage.instance.ref(
          'party_images/$partyId/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putFile(img);
      urls.add(await ref.getDownloadURL());
    }
    return urls;
  }

  Future<void> _createParty() async {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final partyId = const Uuid().v4();

      final galleryUrls = widget.images.isNotEmpty
          ? await _uploadGallery(partyId)
          : [];

      final data = {
        ...widget.partyData,
        'gallery': galleryUrls,
        'hostId': appState.currentUser!.uid,
        'guests': [],
        'allUsers': FieldValue.arrayUnion([appState.currentUser!.uid]),
      };

      await FirestoreService().createParty(data);

      if (mounted) {
        Navigator.pop(context, true); // return success
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context, false);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: animation,
                    child: child,
                  ),
                );
              },
              child: Lottie.asset(
                lotties[currentIndex],
                key: ValueKey(lotties[currentIndex]),
                width: 260,
                repeat: true,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              "Creating Your Party...",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Fantastic things take some time😉🎉",
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}