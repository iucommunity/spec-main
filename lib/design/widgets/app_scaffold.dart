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

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _DreamyPainter(_controller.value),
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

  @override
  void paint(Canvas canvas, Size size) {
    // Dark base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A0515),
    );

    final circles = <_Circle>[
      // Pink circles
      _Circle(0.15, 0.20, 0.35, const Color(0x40D946A8), 0.7, 0.4),
      _Circle(0.75, 0.70, 0.30, const Color(0x35E060B0), 0.5, 0.8),
      _Circle(0.50, 0.85, 0.25, const Color(0x30C44090), 1.0, 0.3),
      // Blue circles
      _Circle(0.80, 0.15, 0.28, const Color(0x384A7DFF), 0.6, 0.9),
      _Circle(0.25, 0.55, 0.22, const Color(0x306FA0FF), 0.9, 0.6),
      // Red circles
      _Circle(0.60, 0.40, 0.18, const Color(0x28FF4D6A), 0.3, 0.7),
      _Circle(0.10, 0.80, 0.15, const Color(0x22FF3050), 0.8, 0.5),
    ];

    for (final c in circles) {
      final dx = math.sin((t * 2 * math.pi * c.speedX) + c.phaseX) * 0.06;
      final dy = math.cos((t * 2 * math.pi * c.speedY) + c.phaseY) * 0.06;

      final center = Offset(
        (c.cx + dx) * size.width,
        (c.cy + dy) * size.height,
      );
      final radius = c.r * size.width;

      final paint = Paint()
        ..shader = RadialGradient(
          colors: [c.color, c.color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_DreamyPainter old) => old.t != t;
}

class _Circle {
  final double cx, cy, r;
  final Color color;
  final double speedX, speedY;
  late final double phaseX = cx * 3.14;
  late final double phaseY = cy * 3.14;
  _Circle(this.cx, this.cy, this.r, this.color, this.speedX, this.speedY);
}
