// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../auth_service.dart';
// import '../app_state.dart';
// import 'complete_profile_screen.dart';
// import 'notification_service.dart';
//
// class OtpVerifyScreen extends StatefulWidget{
//   final String verificationId;
//   OtpVerifyScreen({required this.verificationId});
//   @override
//   _OtpVerifyScreenState createState() => _OtpVerifyScreenState();
// }
//
// class _OtpVerifyScreenState extends State<OtpVerifyScreen>{
//   final _otp = TextEditingController();
//   bool _loading = false;
//
//   @override
//   Widget build(BuildContext context){
//     final auth = Provider.of<AuthService>(context, listen: false);
//     final appState = Provider.of<AppState>(context, listen: false);
//
//     return Scaffold(
//       appBar: AppBar(title: Text('Verify OTP')),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           children: [
//             TextField(controller: _otp, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '6-digit code')),
//             SizedBox(height: 16),
//             ElevatedButton(onPressed: _loading ? null : () async {
//               setState(() => _loading = true);
//               try{
//                 final cred = await auth.verifyOtp(widget.verificationId, _otp.text.trim());
//                 if(cred!=null){
//                   final user = cred.user!;
//                   final model = await auth.createOrGetUser(user, name: user.displayName ?? '');
//
//                   if (model == null) {
//                     throw Exception('User creation failed');
//                   }
//
//                   appState.setUser(model);
//                   final userDoc = await FirebaseFirestore.instance
//                       .collection('users')
//                       .doc(user.uid)
//                       .get();
//
//                   if (!userDoc.exists || userDoc['isProfileComplete'] != true) {
//                     Navigator.pushReplacement(
//                       context,
//                       MaterialPageRoute(builder: (_) => const CompleteProfileScreen()),
//                     );
//                   } else {
//                     final token = await NotificationService.getToken();
//
//                     await FirebaseFirestore.instance
//                         .collection('users')
//                         .doc(user.uid)
//                         .update({'fcmToken': token});
//                     print("Token :${token}");
//
//                     Navigator.pushReplacementNamed(context, '/home');
//                   }
//
//                 }
//               } catch(e){
//                 ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to sign in: $e')));
//               } finally { setState(() => _loading = false); }
//             }, child: _loading ? CircularProgressIndicator(color: Colors.white) : Text('Verify & Continue')),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../auth_service.dart';
import '../app_state.dart';
import 'complete_profile_screen.dart';
import 'notification_service.dart';
import 'main.dart';
import 'party_widgets.dart';

class OtpVerifyScreen extends StatefulWidget {
  final String verificationId;
  OtpVerifyScreen({required this.verificationId});

  @override
  _OtpVerifyScreenState createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen>
    with TickerProviderStateMixin {
  final List<TextEditingController> _otpControllers =
  List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _loading = false;

  late AnimationController _fadeCtrl;
  late AnimationController _glowCtrl;
  late Animation<double> _fade;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat(reverse: true);
    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn),
    );
    _glow = Tween<double>(begin: 0.3, end: 0.8).animate(_glowCtrl);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _glowCtrl.dispose();
    for (final c in _otpControllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  String get _otpCode =>
      _otpControllers.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_otpCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the 6-digit OTP')),
      );
      return;
    }
    final auth = Provider.of<AuthService>(context, listen: false);
    final appState = Provider.of<AppState>(context, listen: false);

    setState(() => _loading = true);
    try {
      final cred = await auth.verifyOtp(widget.verificationId, _otpCode);
      if (cred != null) {
        final user = cred.user!;
        final model = await auth.createOrGetUser(user, name: user.displayName ?? '');
        if (model == null) throw Exception('User creation failed');

        appState.setUser(model);

        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (!userDoc.exists || userDoc['isProfileComplete'] != true) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const CompleteProfileScreen()),
          );
        } else {
          final token = await NotificationService.getToken();
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({'fcmToken': token});
          Navigator.pushReplacementNamed(context, '/home');
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: PartyTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: true,
        child: FadeTransition(
          opacity: _fade,
          child: Stack(
            children: [
              // Background glow
              Positioned(
                top: -50,
                right: -50,
                child: AnimatedBuilder(
                  animation: _glow,
                  builder: (_, __) => Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          PartyTheme.pink.withOpacity(_glow.value * 0.2),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),

                      // Icon
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: PartyTheme.purple.withOpacity(0.15),
                          border: Border.all(
                              color: PartyTheme.purple.withOpacity(0.4)),
                        ),
                        child: const Center(
                          child: Text('📱', style: TextStyle(fontSize: 28)),
                        ),
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'Verify OTP',
                        style: TextStyle(
                          fontFamily: 'Rajdhani',
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: PartyTheme.textPrimary,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Enter the 6-digit code sent to your phone',
                        style: TextStyle(
                          fontSize: 14,
                          color: PartyTheme.textSecondary,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 40),

                      // OTP boxes
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (i) => _buildOtpBox(i)),
                      ),

                      const SizedBox(height: 40),

                      NeonButton(
                        label: 'Verify & Continue',
                        icon: Icons.verified_user_rounded,
                        isLoading: _loading,
                        width: double.infinity,
                        onPressed: _verify,
                      ),

                      const SizedBox(height: 24),

                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            "Didn't receive? Change number",
                            style: TextStyle(color: PartyTheme.purpleLight),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index) {
    return SizedBox(
      width: 46,
      height: 56,
      child: TextField(
        controller: _otpControllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontFamily: 'Rajdhani',
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: PartyTheme.textPrimary,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: PartyTheme.bgElevated,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: PartyTheme.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: PartyTheme.purple, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: PartyTheme.border),
          ),
        ),
        onChanged: (v) {
          if (v.isNotEmpty && index < 5) {
            _focusNodes[index + 1].requestFocus();
          } else if (v.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
          if (index == 5 && v.isNotEmpty) _verify();
        },
      ),
    );
  }
}
