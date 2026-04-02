import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// Floating glass bottom navigation bar — icons only, no movement.
/// Active icon gets a gradient circle + glow highlight in place.
class GlassBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<GlassNavItem> items;

  const GlassBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(20, 0, 20, bottomPad > 0 ? bottomPad : 12),
      child: ClipRRect(
        borderRadius: AppRadii.pillBorder,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppEffects.activeBlurSigma,
            sigmaY: AppEffects.activeBlurSigma,
          ),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: AppRadii.pillBorder,
              border: Border.all(color: AppColors.glassBorder),
              boxShadow: AppEffects.cardShadow,
            ),
            child: Stack(
              children: [
                // Top-edge highlight for glass depth
                Positioned(
                  top: 0,
                  left: 24,
                  right: 24,
                  child: Container(
                    height: 0.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.08),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Icons
                Row(
                  children: List.generate(items.length, (i) {
                    final item = items[i];
                    final isActive =
                        i == currentIndex && !item.isAction;
                    return Expanded(
                      child: _NavIcon(
                        icon: item.icon,
                        isActive: isActive,
                        isAction: item.isAction,
                        onTap: () => onTap(i),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon with in-place glow highlight, bounce animation, and sunbeam effect.
class _NavIcon extends StatefulWidget {
  final IconData icon;
  final bool isActive;
  final bool isAction;
  final VoidCallback onTap;

  const _NavIcon({
    required this.icon,
    required this.isActive,
    required this.isAction,
    required this.onTap,
  });

  @override
  State<_NavIcon> createState() => _NavIconState();
}

class _NavIconState extends State<_NavIcon> with TickerProviderStateMixin {
  double _scale = 1.0;

  // Bounce animation when becoming active
  late final AnimationController _bounceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late final Animation<double> _bounceAnim = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.25, end: 0.9), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.9, end: 1.0), weight: 40),
  ]).animate(CurvedAnimation(
    parent: _bounceController,
    curve: Curves.easeOutCubic,
  ));

  // Sunbeam: continuously increasing time via Stopwatch
  late final AnimationController _sunbeamTicker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  final Stopwatch _sunbeamWatch = Stopwatch();
  static const double _sunbeamPeriod = 3.5; // seconds per revolution

  bool _wasActive = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive && !widget.isAction) {
      _sunbeamWatch.start();
      _sunbeamTicker.repeat();
      _wasActive = true;
    }
  }

  @override
  void didUpdateWidget(_NavIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !widget.isAction) {
      if (!_wasActive) {
        _bounceController.forward(from: 0);
        _sunbeamWatch.start();
        _sunbeamTicker.repeat();
        _wasActive = true;
      }
    } else {
      if (_wasActive) {
        _sunbeamTicker.stop();
        _sunbeamWatch.stop();
        _sunbeamWatch.reset();
        _wasActive = false;
      }
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _sunbeamTicker.dispose();
    _sunbeamWatch.stop();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) => setState(() => _scale = 0.85);
  void _onTapUp(TapUpDetails _) {
    setState(() => _scale = 1.0);
    widget.onTap();
  }

  void _onTapCancel() => setState(() => _scale = 1.0);

  @override
  Widget build(BuildContext context) {
    final isActive = widget.isActive && !widget.isAction;
    final iconSize = widget.isAction ? 28.0 : 22.0;
    // Circle inner radius = padding + half icon
    const padding = 10.0;
    final circleSize = iconSize + padding * 2;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedScale(
          scale: _scale,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedBuilder(
            animation: _bounceAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: _bounceController.isAnimating ? _bounceAnim.value : 1.0,
                child: child,
              );
            },
            child: SizedBox(
              width: circleSize + 6,
              height: circleSize + 6,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Sunbeam ring (only when active)
                  if (isActive)
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _sunbeamTicker,
                        builder: (context, _) {
                          final elapsed =
                              _sunbeamWatch.elapsedMilliseconds / 1000.0;
                          final progress =
                              (elapsed % _sunbeamPeriod) / _sunbeamPeriod;
                          return CustomPaint(
                            painter: _SunbeamPainter(
                              progress: progress,
                              radius: (circleSize + 4) / 2,
                            ),
                          );
                        },
                      ),
                    ),
                  // Main circle
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.all(padding),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isActive ? AppGradients.primary : null,
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color:
                                    AppColors.primary.withValues(alpha: 0.45),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      widget.icon,
                      size: iconSize,
                      color: isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a rotating white arc (sunbeam) around the circle edge.
class _SunbeamPainter extends CustomPainter {
  final double progress;
  final double radius;

  _SunbeamPainter({required this.progress, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final startAngle = progress * 2 * math.pi - math.pi / 2;
    const sweepAngle = math.pi * 0.4; // ~72° arc

    final rect = Rect.fromCircle(center: center, radius: radius);

    // Gradient arc from transparent → white → transparent
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.8),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(_SunbeamPainter old) =>
      old.progress != progress || old.radius != radius;
}

/// Data class for a bottom nav item.
class GlassNavItem {
  final IconData icon;
  final bool isAction;

  const GlassNavItem({required this.icon, this.isAction = false});

  /// Creates a centre action entry (e.g. the "+" button).
  const GlassNavItem.action({required this.icon}) : isAction = true;
}
