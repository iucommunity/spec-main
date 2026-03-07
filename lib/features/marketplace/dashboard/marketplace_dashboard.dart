import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';

class MarketplaceDashboard extends StatefulWidget {
  const MarketplaceDashboard({super.key});

  @override
  _MarketplaceDashboardState createState() => _MarketplaceDashboardState();
}

class _MarketplaceDashboardState extends State<MarketplaceDashboard> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Marketplace",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _buildVendorButton(),
                  ],
                ),
                const SizedBox(height: 20),
                _buildMarketPlaceItem(
                  "Catering",
                  "Discover a wide range of catering services for your events. From gourmet meals to casual buffets, find the perfect match for your occasion and dietary needs.",
                  const _AnimatedServiceIcon(icon: Icons.restaurant_rounded),
                  () => context.push('/marketplace/caterings'),
                ),
                const SizedBox(height: 16),
                _buildMarketPlaceItem(
                  "Decorations",
                  "Explore creative and elegant decoration options to transform your venue. Choose from themes, lighting, and custom setups to make your event unforgettable.",
                  const _AnimatedServiceIcon(icon: Icons.palette_rounded),
                  () => context.push('/marketplace/decorations'),
                ),
                const SizedBox(height: 16),
                _buildMarketPlaceItem(
                  "Venues",
                  "Browse our curated list of venues for weddings, parties, and corporate events. Filter by capacity, location, and amenities to find your ideal space.",
                  const _AnimatedServiceIcon(icon: Icons.location_city_rounded),
                  () => context.push('/marketplace/venues'),
                ),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildVendorButton() {
    final uid = AuthService.me?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        final isVendor = snapshot.hasData &&
            snapshot.data!.exists &&
            (snapshot.data!.data() as Map<String, dynamic>?)?['is_vendor'] == true;
        return GestureDetector(
          onTap: () {
            if (isVendor) {
              context.push('/marketplace/vendor/dashboard');
            } else {
              context.push('/marketplace/vendor/register');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: AppRadii.pillBorder,
              boxShadow: AppEffects.glowShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isVendor ? Icons.storefront_rounded : Icons.add_rounded,
                  size: 16,
                  color: AppColors.textOnPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  isVendor ? 'View Your Service' : 'Add your service',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textOnPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMarketPlaceItem(
    String title,
    String description,
    Widget iconWidget,
    GestureTapCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.glassBorderBlue),
          boxShadow: AppEffects.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            iconWidget,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'Browse',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated service icon with a gentle pulse and rotating glow ring.
class _AnimatedServiceIcon extends StatefulWidget {
  final IconData icon;
  const _AnimatedServiceIcon({required this.icon});

  @override
  State<_AnimatedServiceIcon> createState() => _AnimatedServiceIconState();
}

class _AnimatedServiceIconState extends State<_AnimatedServiceIcon>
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
    const double size = 48;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _stopwatch.elapsedMilliseconds / 1000.0;
        // Gentle pulse: scale between 0.95 and 1.05
        final pulse = 1.0 + math.sin(t * 1.8) * 0.05;
        // Glow ring rotation
        final rotation = (t % 4.0) / 4.0;

        return SizedBox(
          width: size + 6,
          height: size + 6,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rotating glow ring
              CustomPaint(
                size: const Size(size + 6, size + 6),
                painter: _IconGlowRingPainter(
                  progress: rotation,
                  radius: (size + 4) / 2,
                ),
              ),
              // Icon container with pulse
              Transform.scale(
                scale: pulse,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    boxShadow: AppEffects.glowShadow,
                  ),
                  child: Icon(widget.icon,
                      color: AppColors.textOnPrimary, size: 24),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Paints a rotating white glow arc around a rounded-rect icon.
class _IconGlowRingPainter extends CustomPainter {
  final double progress;
  final double radius;

  _IconGlowRingPainter({required this.progress, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final startAngle = progress * 2 * math.pi - math.pi / 2;
    const sweepAngle = math.pi * 0.5;

    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.6),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(_IconGlowRingPainter old) => true;
}
