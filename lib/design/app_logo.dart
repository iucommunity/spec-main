import 'package:flutter/material.dart';

const _gradientColors = [
  Color(0xFFE879F9),
  Color(0xFFD946EF),
  Color(0xFFA855F7),
  Color(0xFF818CF8),
  Color(0xFF60A5FA),
];

class AppLogo extends StatelessWidget {
  final double fontSize;
  const AppLogo({super.key, this.fontSize = 44});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LogoDecorationPainter(),
      child: Padding(
        padding: EdgeInsets.only(top: fontSize * 0.55),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildGlowText(),
            _buildGradientText(),
          ],
        ),
      ),
    );
  }

  Widget _buildGlowText() {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'Spectra',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.5,
              height: 1.1,
              color: Colors.transparent,
              shadows: [
                Shadow(
                  color: const Color(0xFFA855F7).withValues(alpha: 0.6),
                  blurRadius: 30,
                ),
                Shadow(
                  color: const Color(0xFF60A5FA).withValues(alpha: 0.4),
                  blurRadius: 60,
                ),
              ],
            ),
          ),
          TextSpan(
            text: 'Ven',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w200,
              letterSpacing: 2,
              height: 1.1,
              fontStyle: FontStyle.italic,
              color: Colors.transparent,
              shadows: [
                Shadow(
                  color: const Color(0xFF60A5FA).withValues(alpha: 0.5),
                  blurRadius: 40,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientText() {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: _gradientColors,
      ).createShader(bounds),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: 'Spectra',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.5,
                height: 1.1,
              ),
            ),
            TextSpan(
              text: 'Ven',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w200,
                letterSpacing: 2,
                height: 1.1,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoDecorationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // ── Bird-wing swoosh arcing over the "S" ──
    final swooshPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE879F9), Color(0xFFA855F7), Color(0xFF818CF8)],
      ).createShader(Rect.fromLTWH(0, 0, size.width * 0.42, size.height * 0.6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final swoosh = Path();
    swoosh.moveTo(size.width * 0.04, size.height * 0.56);
    swoosh.cubicTo(
      size.width * 0.07, size.height * 0.08,
      size.width * 0.24, size.height * 0.01,
      size.width * 0.38, size.height * 0.40,
    );
    canvas.drawPath(swoosh, swooshPaint);

    // ── Upward flourish accent from the "V" ──
    final flourishPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF818CF8), Color(0xFF60A5FA)],
      ).createShader(
        Rect.fromLTWH(size.width * 0.62, 0, size.width * 0.3, size.height * 0.5),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final flourish = Path();
    flourish.moveTo(size.width * 0.68, size.height * 0.44);
    flourish.quadraticBezierTo(
      size.width * 0.76, size.height * 0.10,
      size.width * 0.86, size.height * 0.16,
    );
    canvas.drawPath(flourish, flourishPaint);

    // ── Sparkle at swoosh peak ──
    canvas.drawCircle(
      Offset(size.width * 0.20, size.height * 0.06),
      2.8,
      Paint()..color = const Color(0xFFC084FC),
    );

    // ── Sparkle at flourish tip ──
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.16),
      2.0,
      Paint()..color = const Color(0xFF60A5FA),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
