// import 'package:flutter/material.dart';
//
// class NoInternetScreen extends StatelessWidget {
//   const NoInternetScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.wifi_off, size: 80),
//             const SizedBox(height: 16),
//             const Text(
//               "No Internet Connection",
//               style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//             ),
//             const SizedBox(height: 8),
//             const Text("Please turn on mobile data or WiFi"),
//           ],
//         ),
//       ),
//     );
//   }
// }

// ─── no_internet_screen.dart ──────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'main.dart';

class NoInternetScreen extends StatefulWidget {
  const NoInternetScreen({super.key});
  @override
  State<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.8, end: 1.2).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartyTheme.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Transform.scale(
                scale: _pulse.value,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: PartyTheme.bgCard,
                    border: Border.all(color: PartyTheme.border, width: 2),
                  ),
                  child: const Icon(Icons.wifi_off_rounded, size: 48, color: PartyTheme.textSecondary),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Connection',
              style: TextStyle(
                fontFamily: 'Rajdhani',
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: PartyTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Turn on mobile data or WiFi\nto find your next party 🎉',
              textAlign: TextAlign.center,
              style: TextStyle(color: PartyTheme.textSecondary, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
