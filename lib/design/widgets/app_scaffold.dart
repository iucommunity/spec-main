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

  static const _circles = <_Circle>[
    // Pink circles — large and prominent
    _Circle(0.20, 0.25, 0.38, Color(0x45D946A8), 0.031, 0.023, 0.0, 1.5),
    _Circle(0.70, 0.65, 0.34, Color(0x40E060B0), 0.019, 0.027, 2.1, 0.8),
    _Circle(0.45, 0.80, 0.30, Color(0x38C44090), 0.025, 0.017, 4.0, 3.2),
    // Blue circles — large
    _Circle(0.80, 0.20, 0.32, Color(0x3E4A7DFF), 0.022, 0.030, 1.2, 4.5),
    _Circle(0.30, 0.50, 0.28, Color(0x386FA0FF), 0.028, 0.021, 3.5, 2.0),
    // Red circles — medium
    _Circle(0.55, 0.35, 0.24, Color(0x30FF4D6A), 0.015, 0.026, 5.0, 1.0),
    _Circle(0.15, 0.75, 0.22, Color(0x2AFF3050), 0.024, 0.018, 0.7, 3.8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Dark base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A0515),
    );

    for (final c in _circles) {
      // Each circle drifts using sin/cos with unique, incommensurate speeds
      // so the pattern never visibly repeats
      final dx = math.sin(t * c.speedX * math.pi * 2 + c.phaseX) * 0.08;
      final dy = math.cos(t * c.speedY * math.pi * 2 + c.phaseY) * 0.08;

      final center = Offset(
        (c.cx + dx) * size.width,
        (c.cy + dy) * size.height,
      );
      final radius = c.r * size.width;

      final paint = Paint()
        ..shader = RadialGradient(
          colors: [c.color, c.color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50);

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_DreamyPainter old) => true;
}

class _Circle {
  final double cx, cy, r;
  final Color color;
  final double speedX, speedY;
  final double phaseX, phaseY;
  const _Circle(
    this.cx, this.cy, this.r, this.color,
    this.speedX, this.speedY, this.phaseX, this.phaseY,
  );
}
