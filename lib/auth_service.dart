import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get userChanges => _auth.userChanges();
  Stream<User?> get authStateChanges => _auth.authStateChanges();


  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> sendOtp(
      String phone, {
        required Function(String verificationId) onCodeSent,
        required Function(String error) onFailed,
      }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // 🔥 Auto-login handling (VERY IMPORTANT)
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (e) {
          onFailed(e.message ?? 'Verification failed');
        },
        codeSent: (verificationId, resendToken) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      onFailed(e.toString());
    }
  }

  Future<UserCredential?> verifyOtp(
      String verificationId,
      String smsCode,
      ) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      throw Exception('Invalid OTP');
    }
  }

  Future<UserModel?> getUserModel(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!doc.exists) return null;
    return UserModel.fromMap(uid, doc.data()!);
  }


  Future<UserModel> createOrGetUser(
      User user, {
        String? name,
      }) async {
    final ref = _db.collection('users').doc(user.uid);

    try {
      final snap = await ref.get();

      if (snap.exists) {
        return UserModel.fromMap(user.uid, snap.data()!);
      } else {
        final model = UserModel(
          uid: user.uid,
          name: name ?? '',
          phone: user.phoneNumber ?? '',
          photoUrl: null,
          verified: false,
          ratingAvg: 0,
          ratingCount: 0,
          location: GeoPoint(28.6139, 77.2090),
          isProfileComplete: false,
        );

        await ref.set(model.toMap());
        return model;
      }
    } catch (e) {
      throw Exception('User creation failed');
    }
  }
}
