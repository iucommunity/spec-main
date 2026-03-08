import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A scaffold wrapper that paints the dark gradient background
/// and applies SafeArea handling.
///
/// Use this instead of bare [Scaffold] across the app.
class AppGradientBackground extends StatelessWidget {
  final Widget child;

  /// Whether to apply SafeArea. Defaults to true.
  final bool useSafeArea;

  const AppGradientBackground({
    super.key,
    required this.child,
    this.useSafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (useSafeArea) {
      content = SafeArea(child: content);
    }
    return Stack(
      children: [
        const Positioned.fill(child: _DreamyBackground()),
        content,
      ],
    );
  }
}

/// Full scaffold with gradient background, optional app bar slot, and body.
class AppScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool useSafeArea;
  final bool extendBodyBehindAppBar;

  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.useSafeArea = false,
    this.extendBodyBehindAppBar = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: _DreamyBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: extendBodyBehindAppBar,
          appBar: appBar,
          body: useSafeArea ? SafeArea(child: body) : body,
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation: floatingActionButtonLocation,
          bottomNavigationBar: bottomNavigationBar,
        ),
      ],
    );
  }
}

// ─── Animated dreamy background ───

class _DreamyBackground extends StatefulWidget {
  const _DreamyBackground();

  @override
  State<_DreamyBackground> createState() => _DreamyBackgroundState();
}

class _DreamyBackgroundState extends State<_DreamyBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final Stopwatch _stopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    _stopwatch.start();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Elapsed seconds as a continuously increasing value
          final elapsed = _stopwatch.elapsedMilliseconds / 1000.0;
          return CustomPaint(
            painter: _DreamyPainter(elapsed),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _DreamyPainter extends CustomPainter {
  final double t;
  _DreamyPainter(this.t);

  // shape: 0 = circle, 1 = rounded triangle, 2 = irregular blob
  static const _shapes = <_Shape>[
    // Pink circles — large and prominent
    _Shape(0.20, 0.25, 0.38, Color(0x45D946A8), 0.031, 0.023, 0.0, 1.5, 0, 0.008),
    _Shape(0.70, 0.65, 0.34, Color(0x40E060B0), 0.019, 0.027, 2.1, 0.8, 0, 0.0),
    // Rounded triangle — pink
    _Shape(0.45, 0.80, 0.28, Color(0x38C44090), 0.025, 0.017, 4.0, 3.2, 1, 0.012),
    // Blue circle
    _Shape(0.80, 0.20, 0.32, Color(0x3E4A7DFF), 0.022, 0.030, 1.2, 4.5, 0, 0.0),
    // Irregular blob — blue
    _Shape(0.30, 0.50, 0.26, Color(0x386FA0FF), 0.028, 0.021, 3.5, 2.0, 2, 0.010),
    // Red circle
    _Shape(0.55, 0.35, 0.24, Color(0x30FF4D6A), 0.015, 0.026, 5.0, 1.0, 0, 0.0),
    // Rounded triangle — red
    _Shape(0.15, 0.75, 0.20, Color(0x2AFF3050), 0.024, 0.018, 0.7, 3.8, 1, 0.015),
    // Irregular blob — purple
    _Shape(0.85, 0.55, 0.22, Color(0x309060DD), 0.018, 0.024, 1.8, 5.2, 2, 0.009),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A0515),
    );

    for (final s in _shapes) {
      final dx = math.sin(t * s.speedX * math.pi * 2 + s.phaseX) * 0.08;
      final dy = math.cos(t * s.speedY * math.pi * 2 + s.phaseY) * 0.08;

      final center = Offset(
        (s.cx + dx) * size.width,
        (s.cy + dy) * size.height,
      );
      final radius = s.r * size.width;

      final paint = Paint()
        ..shader = RadialGradient(
          colors: [s.color, s.color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50);

      // Slow rotation for non-circle shapes
      final rotation = t * s.rotSpeed * math.pi * 2;

      switch (s.shape) {
        case 1: // Rounded triangle
          _drawRoundedTriangle(canvas, center, radius, rotation, paint);
        case 2: // Irregular blob
          _drawBlob(canvas, center, radius, rotation, paint);
        default: // Circle
          canvas.drawCircle(center, radius, paint);
      }
    }
  }

  void _drawRoundedTriangle(
      Canvas canvas, Offset center, double radius, double rotation, Paint paint) {
    final path = Path();
    const cornerRadius = 0.25; // ratio of radius used for rounding
    final cr = radius * cornerRadius;

    // 3 vertices of an equilateral triangle
    final vertices = <Offset>[];
    for (int i = 0; i < 3; i++) {
      final angle = rotation + (i * 2 * math.pi / 3) - math.pi / 2;
      vertices.add(Offset(
        center.dx + radius * 0.85 * math.cos(angle),
        center.dy + radius * 0.85 * math.sin(angle),
      ));
    }

    // Build rounded triangle by arcing between edge midpoints through vertices
    for (int i = 0; i < 3; i++) {
      final curr = vertices[i];
      final next = vertices[(i + 1) % 3];
      final prev = vertices[(i + 2) % 3];

      // Points along edges, pulled inward for rounding
      final toPrev = Offset(prev.dx - curr.dx, prev.dy - curr.dy);
      final toNext = Offset(next.dx - curr.dx, next.dy - curr.dy);
      final lenPrev = toPrev.distance;
      final lenNext = toNext.distance;

      final p1 = Offset(
        curr.dx + toPrev.dx / lenPrev * cr,
        curr.dy + toPrev.dy / lenPrev * cr,
      );
      final p2 = Offset(
        curr.dx + toNext.dx / lenNext * cr,
        curr.dy + toNext.dy / lenNext * cr,
      );

      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawBlob(
      Canvas canvas, Offset center, double radius, double rotation, Paint paint) {
    // Irregular blob using 6 control points with varying radii
    const pointCount = 6;
    final path = Path();

    final points = <Offset>[];
    for (int i = 0; i < pointCount; i++) {
      final angle = rotation + (i * 2 * math.pi / pointCount);
      // Vary radius per point using sin with different phases for organic feel
      final r = radius * (0.7 + 0.3 * math.sin(angle * 2.3 + t * 0.5 + i * 1.7));
      points.add(Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      ));
    }

    // Smooth closed curve through the points using cubic beziers
    path.moveTo(
      (points.last.dx + points.first.dx) / 2,
      (points.last.dy + points.first.dy) / 2,
    );
    for (int i = 0; i < pointCount; i++) {
      final curr = points[i];
      final next = points[(i + 1) % pointCount];
      final mid = Offset((curr.dx + next.dx) / 2, (curr.dy + next.dy) / 2);
      path.quadraticBezierTo(curr.dx, curr.dy, mid.dx, mid.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_DreamyPainter old) => true;
}

class _Shape {
  final double cx, cy, r;
  final Color color;
  final double speedX, speedY;
  final double phaseX, phaseY;
  final int shape; // 0 = circle, 1 = rounded triangle, 2 = blob
  final double rotSpeed;
  const _Shape(
    this.cx, this.cy, this.r, this.color,
    this.speedX, this.speedY, this.phaseX, this.phaseY,
    this.shape, this.rotSpeed,
  );
}
