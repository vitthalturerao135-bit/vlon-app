import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vlon/screens/welcome_screen.dart';
import 'package:vlon/screens/home_screen.dart';
import 'package:vlon/screens/admin/admin_home_screen.dart';
import 'package:vlon/screens/vendor/vendor_home_screen.dart';
import 'package:vlon/screens/delivery/delivery_home_screen.dart';
import 'package:vlon/services/user_service.dart';
import 'package:vlon/vlon_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _word = 'VLON';
  static const Color _gradientEnd = Color(0xFF1E3A8A);

  // One-shot entrance sequence (badge -> letters -> tagline -> progress).
  late final AnimationController _intro;
  // Endless slow loop for the pulse rings and the drifting background glow.
  late final AnimationController _loop;

  late final Animation<double> _badgeScale;
  late final Animation<double> _badgeFade;
  late final List<Animation<double>> _letterAnims;
  late final Animation<double> _taglineFade;

  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _badgeScale = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOutBack),
      ),
    );
    _badgeFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
    );

    // Each letter of the wordmark pops in slightly after the previous one.
    _letterAnims = List.generate(_word.length, (i) {
      final start = 0.30 + i * 0.07;
      return CurvedAnimation(
        parent: _intro,
        curve: Interval(start, start + 0.25, curve: Curves.easeOutCubic),
      );
    });

    _taglineFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.65, 0.90, curve: Curves.easeOut),
    );

    _intro.forward();
    _navigateWhenReady();
  }

  // Works out where to go WHILE the animation plays, then waits until the
  // animation has had its moment (min 2.6 s) before switching screens.
  Future<void> _navigateWhenReady() async {
    final minWait = Future.delayed(const Duration(milliseconds: 2600));
    final next = await _resolveNextScreen();
    await minWait;
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  // Same routing rules as before: logged out -> Welcome, logged in -> by role.
  Future<Widget> _resolveNextScreen() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const WelcomeScreen();

    try {
      final role = await _userService.getUserRole(currentUser.uid);
      switch (role) {
        case 'admin':
          return const AdminHomeScreen();
        case 'vendor':
          return const VendorHomeScreen();
        case 'delivery':
          return const DeliveryHomeScreen();
        default:
          return const HomeScreen();
      }
    } catch (e) {
      debugPrint('Splash role lookup failed: $e');
      return const HomeScreen();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: VlonColors.verticalGradient),
        child: AnimatedBuilder(
          animation: Listenable.merge([_intro, _loop]),
          builder: (context, _) {
            final drift = math.sin(_loop.value * 2 * math.pi);
            return Stack(
              children: [
                // Soft glowing blobs for depth; they drift slowly.
                Positioned(
                  top: -size.width * 0.25 + drift * 14,
                  right: -size.width * 0.30,
                  child: _glow(size.width * 0.9, 0.10),
                ),
                Positioned(
                  bottom: -size.width * 0.35 - drift * 14,
                  left: -size.width * 0.35,
                  child: _glow(size.width * 1.0, 0.08),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      const Spacer(flex: 5),
                      _buildBadgeWithRings(),
                      const SizedBox(height: 30),
                      _buildWordmark(),
                      const SizedBox(height: 12),
                      FadeTransition(
                        opacity: _taglineFade,
                        child: Text(
                          'FRESH CLOTHES IN HOURS',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.70),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 3.2,
                          ),
                        ),
                      ),
                      const Spacer(flex: 6),
                      _buildProgressLine(),
                      const SizedBox(height: 44),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _glow(double diameter, double opacity) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Colors.white.withValues(alpha: opacity),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  // Badge in the middle, with two soft rings expanding outward from it.
  Widget _buildBadgeWithRings() {
    return SizedBox(
      height: 240,
      width: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final phase in [0.0, 0.5]) _buildRing(phase),
          FadeTransition(
            opacity: _badgeFade,
            child: ScaleTransition(
              scale: _badgeScale,
              child: _buildBadge(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRing(double phase) {
    final t = (_loop.value + phase) % 1.0;
    final diameter = 104 + t * 130;
    // Rings appear only after the badge has landed, and fade as they grow.
    final visible = _badgeFade.value;
    return Opacity(
      opacity: (1 - t) * 0.35 * visible,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.4),
        ),
      ),
    );
  }

  // White rounded badge with a gradient "V" (matches the new app logo idea).
  Widget _buildBadge() {
    return Container(
      height: 104,
      width: 104,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.25),
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [VlonColors.gradientTop, _gradientEnd],
        ).createShader(rect),
        child: const Text(
          'V',
          style: TextStyle(
            fontSize: 66,
            fontWeight: FontWeight.w900,
            color: Colors.white, // replaced by the gradient shader
            height: 1.0,
          ),
        ),
      ),
    );
  }

  // V L O N — letters rise and fade in one after another.
  Widget _buildWordmark() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(_word.length, (i) {
        final anim = _letterAnims[i];
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.45),
              end: Offset.zero,
            ).animate(anim),
            child: Padding(
              padding: EdgeInsets.only(right: i == _word.length - 1 ? 0 : 10),
              child: Text(
                _word[i],
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // Thin loading line at the bottom, fills as the intro plays.
  Widget _buildProgressLine() {
    return Opacity(
      opacity: _taglineFade.value,
      child: Container(
        width: 110,
        height: 3,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(3),
        ),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: _intro.value.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    );
  }
}