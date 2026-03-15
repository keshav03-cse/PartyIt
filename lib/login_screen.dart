// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../auth_service.dart';
// import 'otp_verify_screen.dart';
// import 'package:flutter_animate/flutter_animate.dart';
//
// class LoginScreen extends StatefulWidget{
//   @override
//   _LoginScreenState createState() => _LoginScreenState();
// }
//
// class _LoginScreenState extends State<LoginScreen>{
//   final _phoneController = TextEditingController();
//   bool _loading = false;
//
//   @override
//   Widget build(BuildContext context){
//     final auth = Provider.of<AuthService>(context, listen: false);
//
//     return Scaffold(
//       body: SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(20.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.stretch,
//             children: [
//               SizedBox(height: 30),
//               Hero(tag: 'logo', child: Icon(Icons.cake, size: 72, color: Colors.deepPurple)),
//               SizedBox(height: 20),
//               Text('Welcome to PartyIt', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
//               SizedBox(height: 10),
//               Text('Discover house parties nearby and meet new people.'),
//               SizedBox(height: 30),
//               TextField(
//                 controller: _phoneController,
//                 keyboardType: TextInputType.phone,
//                 decoration: InputDecoration(labelText: 'Phone (with country code)', prefixText: '+91 '),
//               ),
//               SizedBox(height: 16),
//               ElevatedButton(
//                 onPressed: _loading ? null : () async {
//                   final phone = '+91' + _phoneController.text.replaceAll(RegExp(r'\D'), '');
//                   setState(() => _loading = true);
//                   await auth.sendOtp(phone, onCodeSent: (vid){
//                     setState(() => _loading = false);
//                     Navigator.push(context, MaterialPageRoute(builder: (_) => OtpVerifyScreen(verificationId: vid)));
//                   }, onFailed: (err){
//                     setState(() => _loading = false);
//                     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
//                   });
//                 },
//                 child: _loading ? CircularProgressIndicator(color: Colors.white) : Text('Send OTP'),
//               ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
//
//               Spacer(),
//               Text('By continuing, you agree to our Terms & Privacy', textAlign: TextAlign.center, style: TextStyle(fontSize: 12))
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../auth_service.dart';
import 'otp_verify_screen.dart';
import 'main.dart';
import 'party_widgets.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _phoneController = TextEditingController();
  bool _loading = false;

  late AnimationController _fadeCtrl;
  late AnimationController _slideCtrl;
  late AnimationController _glowCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _logoSlide;
  late Animation<Offset> _formSlide;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();

    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn),
    );
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));

    _formSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
        parent: _slideCtrl,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut)));

    _glow = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _slideCtrl.dispose();
    _glowCtrl.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: PartyTheme.bg,
      body: SafeArea(
        top: true,
        bottom: true,
        child: Stack(
          children: [
            // Background gradient
            Positioned(
              top: -100,
              left: -100,
              child: AnimatedBuilder(
                animation: _glow,
                builder: (_, __) => Container(
                  width: 400,
                  height: 400,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        PartyTheme.purple.withOpacity(_glow.value * 0.3),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              right: -80,
              child: AnimatedBuilder(
                animation: _glow,
                builder: (_, __) => Container(
                  width: 300,
                  height: 300,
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
              child: FadeTransition(
                opacity: _fade,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: SizedBox(
                    height: size.height - MediaQuery.of(context).padding.top - 20,
                    child: Column(
                      children: [
                        const SizedBox(height: 60),

                        // Logo section
                        SlideTransition(
                          position: _logoSlide,
                          child: Column(
                            children: [
                              Hero(
                                tag: 'logo',
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        PartyTheme.purple,
                                        PartyTheme.pink
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: PartyTheme.purple.withOpacity(0.4),
                                        blurRadius: 30,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                  ),
                                  child: const Center(
                                    child:
                                    Text('🎉', style: TextStyle(fontSize: 40)),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      colors: [PartyTheme.purple, PartyTheme.pink],
                                    ).createShader(bounds),
                                child: const Text(
                                  'PARTYIT',
                                  style: TextStyle(
                                    fontFamily: 'Rajdhani',
                                    fontSize: 42,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Discover house parties nearby\nand meet your crew.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: PartyTheme.textSecondary,
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Form section
                        SlideTransition(
                          position: _formSlide,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Enter your phone',
                                style: TextStyle(
                                  fontFamily: 'Rajdhani',
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: PartyTheme.textPrimary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                "We'll send you an OTP to verify",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: PartyTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Phone input
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: PartyTheme.border),
                                  color: PartyTheme.bgElevated,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                      decoration: const BoxDecoration(
                                        border: Border(
                                          right: BorderSide(
                                              color: PartyTheme.border),
                                        ),
                                      ),
                                      child: const Text(
                                        '🇮🇳  +91',
                                        style: TextStyle(
                                          color: PartyTheme.textPrimary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(10),
                                        ],
                                        style: const TextStyle(
                                          color: PartyTheme.textPrimary,
                                          fontSize: 18,
                                          letterSpacing: 2,
                                        ),
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 16),
                                          hintText: '9876543210',
                                          hintStyle: TextStyle(
                                            color: PartyTheme.textMuted,
                                            letterSpacing: 1,
                                          ),
                                          filled: false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              NeonButton(
                                label: 'Send OTP',
                                icon: Icons.send_rounded,
                                isLoading: _loading,
                                width: double.infinity,
                                onPressed: () async {
                                  final phone =
                                      '+91${_phoneController.text.replaceAll(RegExp(r'\D'), '')}';
                                  if (_phoneController.text.length < 10) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content:
                                        Text('Enter a valid 10-digit number'),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() => _loading = true);
                                  await auth.sendOtp(
                                    phone,
                                    onCodeSent: (vid) {
                                      setState(() => _loading = false);
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => OtpVerifyScreen(
                                              verificationId: vid),
                                        ),
                                      );
                                    },
                                    onFailed: (err) {
                                      setState(() => _loading = false);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(err)));
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 40),

                        const Text(
                          'By continuing, you agree to our Terms & Privacy Policy',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: PartyTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}