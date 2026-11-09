import 'package:flutter/material.dart';
import 'package:vlon/screens/login_screen.dart';
import 'package:vlon/vlon_colors.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 240,
                width: double.infinity,
                child: CustomPaint(
                  painter: LaundryIllustrationPainter(),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                "Welcome to VLON",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: VlonColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Fastest laundry pickup & delivery",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                  color: VlonColors.textLabel,
                ),
              ),
              const SizedBox(height: 40),
              GestureDetector(
                onTap: () {
                  // One login for everyone; role decides the next screen.
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) {
                      return const LoginScreen();
                    }),
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: VlonColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Text(
                      "Get Started",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () {},
                child: const Text(
                  "Skip",
                  style: TextStyle(
                    color: VlonColors.textGray,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Illustration colors: this painter is a one-off decorative drawing, not
// reusable UI chrome, so most of its shades (bubbles, drum glass, accents)
// stay as local constants here rather than in VlonColors. The two spots that
// use the actual brand purple/navy now reference VlonColors directly, so if
// the brand gradient ever changes, this illustration updates automatically.
// ---------------------------------------------------------------------------
class LaundryIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Background circle
    canvas.drawCircle(
      Offset(cx, cy),
      105,
      Paint()..color = const Color(0xFFEDE9FE),
    );

    // Machine body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 20), width: 130, height: 120),
        const Radius.circular(18),
      ),
      Paint()..color = VlonColors.gradientTop,
    );

    // Machine top panel
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 65, cy - 40, 130, 28),
        const Radius.circular(12),
      ),
      Paint()..color = const Color(0xFF6A1B9A),
    );

    // Buttons on panel
    canvas.drawCircle(
      Offset(cx - 35, cy - 26),
      5,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.8),
    );
    canvas.drawCircle(
      Offset(cx - 18, cy - 26),
      5,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.8),
    );
    canvas.drawCircle(
      Offset(cx + 5, cy - 26),
      5,
      Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.9),
    );

    // Drum outer
    canvas.drawCircle(
      Offset(cx, cy + 32),
      42,
      Paint()..color = VlonColors.gradientBottom,
    );

    // Drum glass
    canvas.drawCircle(
      Offset(cx, cy + 32),
      34,
      Paint()..color = const Color(0xFFBBDEFB).withValues(alpha: 0.35),
    );

    // Drum inner ring
    canvas.drawCircle(
      Offset(cx, cy + 32),
      28,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Spinning clothes arc 1
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 32), width: 40, height: 40),
      0.3,
      2.0,
      false,
      Paint()
        ..color = const Color(0xFF7C4DFF).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    // Spinning clothes arc 2
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 32), width: 40, height: 40),
      3.0,
      1.5,
      false,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // Bubbles
    final bubbles = [
      [cx - 55, cy - 18, 8.0],
      [cx + 58, cy - 10, 6.0],
      [cx - 40, cy - 50, 5.0],
      [cx + 42, cy - 52, 9.0],
      [cx - 62, cy + 10, 5.0],
      [cx + 65, cy + 5, 7.0],
    ];
    for (final b in bubbles) {
      canvas.drawCircle(
        Offset(b[0], b[1]),
        b[2],
        Paint()..color = const Color(0xFF7C4DFF).withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        Offset(b[0], b[1]),
        b[2],
        Paint()
          ..color = const Color(0xFF7C4DFF).withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // Hanger
    final hangerPath = Path()
      ..moveTo(cx, cy - 88)
      ..lineTo(cx, cy - 80)
      ..quadraticBezierTo(cx, cy - 68, cx - 28, cy - 58)
      ..lineTo(cx + 28, cy - 58);
    canvas.drawPath(
      hangerPath,
      Paint()
        ..color = VlonColors.gradientBottom
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      Offset(cx, cy - 88),
      4,
      Paint()..color = VlonColors.gradientTop,
    );

    // Shirt
    final shirtPath = Path()
      ..moveTo(cx - 28, cy - 58)
      ..lineTo(cx - 40, cy - 45)
      ..lineTo(cx - 28, cy - 40)
      ..lineTo(cx - 22, cy - 28)
      ..lineTo(cx + 22, cy - 28)
      ..lineTo(cx + 28, cy - 40)
      ..lineTo(cx + 40, cy - 45)
      ..lineTo(cx + 28, cy - 58)
      ..quadraticBezierTo(cx + 14, cy - 64, cx, cy - 62)
      ..quadraticBezierTo(cx - 14, cy - 64, cx - 28, cy - 58)
      ..close();
    canvas.drawPath(
      shirtPath,
      Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.85),
    );

    // Speed lines
    for (int i = 0; i < 4; i++) {
      final y = cy + 65 + i * 10.0;
      canvas.drawLine(
        Offset(cx - 60 - i * 6, y),
        Offset(cx - 20 + i * 3, y),
        Paint()
          ..color = VlonColors.gradientTop.withValues(alpha: 0.18)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}