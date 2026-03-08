import 'dart:math' as math;
import 'package:flutter/material.dart';


/// Animated icon for marketplace categories.
/// Each category has a unique playful animation loop.
enum CategoryType { catering, decoration, venue }

class AnimatedCategoryIcon extends StatefulWidget {
  final CategoryType type;
  final double size;

  const AnimatedCategoryIcon({
    super.key,
    required this.type,
    this.size = 24,
  });

  @override
  State<AnimatedCategoryIcon> createState() => _AnimatedCategoryIconState();
}

class _AnimatedCategoryIconState extends State<AnimatedCategoryIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _CategoryIconPainter(
            type: widget.type,
            progress: _controller.value,
          ),
        );
      },
    );
  }
}

class _CategoryIconPainter extends CustomPainter {
  final CategoryType type;
  final double progress;

  _CategoryIconPainter({required this.type, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case CategoryType.catering:
        _paintCatering(canvas, size);
      case CategoryType.decoration:
        _paintDecoration(canvas, size);
      case CategoryType.venue:
        _paintVenue(canvas, size);
    }
  }

  void _paintCatering(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final s = size.width;

    // Fork and knife animation: they cross, separate, and cross again
    // Phase 0-0.4: together (crossed), 0.4-0.6: separate outward, 0.6-1.0: come back
    double spread;
    double rotation;
    if (progress < 0.3) {
      // Resting crossed
      spread = 0;
      rotation = 0;
    } else if (progress < 0.5) {
      // Separate outward with slight rotation
      final t = (progress - 0.3) / 0.2;
      final ease = Curves.easeOutBack.transform(t);
      spread = ease * s * 0.18;
      rotation = ease * 0.15;
    } else if (progress < 0.7) {
      // Hold apart
      spread = s * 0.18;
      rotation = 0.15;
    } else {
      // Come back together
      final t = (progress - 0.7) / 0.3;
      final ease = Curves.easeInOutCubic.transform(t);
      spread = (1 - ease) * s * 0.18;
      rotation = (1 - ease) * 0.15;
    }

    // Fork (left side)
    canvas.save();
    canvas.translate(cx - spread, cy);
    canvas.rotate(-rotation);
    canvas.translate(-cx, -cy);
    _drawFork(canvas, size, paint);
    canvas.restore();

    // Knife (right side)
    canvas.save();
    canvas.translate(cx + spread, cy);
    canvas.rotate(rotation);
    canvas.translate(-cx, -cy);
    _drawKnife(canvas, size, paint);
    canvas.restore();

    // Small sparkle when they meet
    if (progress < 0.15 || progress > 0.9) {
      final sparkleT = progress < 0.15
          ? progress / 0.15
          : (progress - 0.9) / 0.1;
      final sparkleAlpha = math.sin(sparkleT * math.pi);
      final sparklePaint = Paint()
        ..color = Colors.white.withValues(alpha: sparkleAlpha * 0.8)
        ..style = PaintingStyle.fill;
      // Small star burst at top
      canvas.drawCircle(
        Offset(cx, cy - s * 0.25),
        s * 0.04 * sparkleAlpha,
        sparklePaint,
      );
      canvas.drawCircle(
        Offset(cx + s * 0.08, cy - s * 0.2),
        s * 0.025 * sparkleAlpha,
        sparklePaint,
      );
    }
  }

  void _drawFork(Canvas canvas, Size size, Paint paint) {
    final s = size.width;
    final cx = s * 0.42;

    // Handle
    canvas.drawLine(
      Offset(cx, s * 0.75),
      Offset(cx, s * 0.35),
      paint,
    );
    // Tines
    for (final dx in [-0.08, 0.0, 0.08]) {
      canvas.drawLine(
        Offset(cx + s * dx, s * 0.35),
        Offset(cx + s * dx, s * 0.2),
        paint,
      );
    }
  }

  void _drawKnife(Canvas canvas, Size size, Paint paint) {
    final s = size.width;
    final cx = s * 0.58;

    // Handle
    canvas.drawLine(
      Offset(cx, s * 0.75),
      Offset(cx, s * 0.4),
      paint,
    );
    // Blade (filled)
    final bladePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(cx - s * 0.05, s * 0.4)
      ..lineTo(cx + s * 0.05, s * 0.4)
      ..lineTo(cx + s * 0.02, s * 0.18)
      ..lineTo(cx - s * 0.02, s * 0.18)
      ..close();
    canvas.drawPath(path, bladePaint);
  }

  void _paintDecoration(Canvas canvas, Size size) {
    final s = size.width;
    final cx = s / 2;
    final cy = s / 2;

    // Palette base (rotating slowly)
    final baseRotation = progress * math.pi * 2 * 0.3; // slow spin
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(baseRotation);
    canvas.translate(-cx, -cy);

    // Palette shape (oval with thumb hole)
    final palettePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;

    final paletteRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: s * 0.7,
      height: s * 0.55,
    );
    canvas.drawOval(paletteRect, palettePaint);

    // Thumb hole
    canvas.drawCircle(
      Offset(cx - s * 0.12, cy + s * 0.05),
      s * 0.07,
      palettePaint,
    );

    canvas.restore();

    // Animated paint dabs — appear one by one in a cycle
    final dabColors = [
      const Color(0xFFFF6B8A),
      const Color(0xFF4ECDC4),
      const Color(0xFFFFD93D),
      const Color(0xFF6C5CE7),
    ];
    final dabOffsets = [
      Offset(cx + s * 0.15, cy - s * 0.12),
      Offset(cx + s * 0.08, cy - s * 0.2),
      Offset(cx - s * 0.05, cy - s * 0.18),
      Offset(cx + s * 0.2, cy + s * 0.02),
    ];

    for (int i = 0; i < dabColors.length; i++) {
      final dabPhase = (progress * 2 + i * 0.25) % 1.0;
      // Each dab pulses: grows and shrinks
      final pulse = math.sin(dabPhase * math.pi * 2) * 0.5 + 0.5;
      final dabSize = s * 0.04 * (0.6 + pulse * 0.4);
      final dabPaint = Paint()
        ..color = dabColors[i].withValues(alpha: 0.6 + pulse * 0.4)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(dabOffsets[i], dabSize, dabPaint);
    }
  }

  void _paintVenue(Canvas canvas, Size size) {
    final s = size.width;
    final cx = s / 2;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Building body
    final buildingPath = Path()
      ..moveTo(s * 0.2, s * 0.8)
      ..lineTo(s * 0.2, s * 0.35)
      ..lineTo(cx, s * 0.18) // roof peak
      ..lineTo(s * 0.8, s * 0.35)
      ..lineTo(s * 0.8, s * 0.8);
    canvas.drawPath(buildingPath, paint);

    // Ground line
    canvas.drawLine(
      Offset(s * 0.12, s * 0.8),
      Offset(s * 0.88, s * 0.8),
      paint,
    );

    // Windows (small squares)
    // Animated window glow — lights turn on/off
    for (int row = 0; row < 2; row++) {
      for (int col = 0; col < 2; col++) {
        final wx = s * 0.32 + col * s * 0.22;
        final wy = s * 0.42 + row * s * 0.16;
        // Each window has its own phase
        final windowPhase = (progress * 1.5 + (row * 2 + col) * 0.25) % 1.0;
        final glow = math.sin(windowPhase * math.pi * 2) * 0.5 + 0.5;
        final wp = Paint()
          ..color = Color.lerp(
            Colors.white.withValues(alpha: 0.3),
            const Color(0xFFFFD93D),
            glow,
          )!
          ..style = PaintingStyle.fill;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(wx, wy),
              width: s * 0.1,
              height: s * 0.1,
            ),
            Radius.circular(s * 0.02),
          ),
          wp,
        );
      }
    }

    // Door — pulses open/close
    final doorOpen = math.sin(progress * math.pi * 2) * 0.5 + 0.5;
    final doorPaint = Paint()
      ..color = Color.lerp(
        Colors.white.withValues(alpha: 0.5),
        const Color(0xFF4ECDC4),
        doorOpen,
      )!
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - s * 0.06, s * 0.62, s * 0.12, s * 0.18),
        Radius.circular(s * 0.02),
      ),
      doorPaint,
    );
  }

  @override
  bool shouldRepaint(_CategoryIconPainter old) => old.progress != progress;
}
