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

/// Icon with in-place glow highlight and tap-scale feedback.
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

class _NavIconState extends State<_NavIcon> {
  double _scale = 1.0;

  void _onTapDown(TapDownDetails _) => setState(() => _scale = 0.85);
  void _onTapUp(TapUpDetails _) {
    setState(() => _scale = 1.0);
    widget.onTap();
  }

  void _onTapCancel() => setState(() => _scale = 1.0);

  @override
  Widget build(BuildContext context) {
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
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.isActive ? AppGradients.primary : null,
              boxShadow: widget.isActive
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.45),
                        blurRadius: 14,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              widget.icon,
              size: widget.isAction ? 28 : 22,
              color: widget.isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.45),
            ),
          ),
        ),
      ),
    );
  }
}

/// Data class for a bottom nav item.
class GlassNavItem {
  final IconData icon;
  final bool isAction;

  const GlassNavItem({required this.icon, this.isAction = false});

  /// Creates a centre action entry (e.g. the "+" button).
  const GlassNavItem.action({required this.icon}) : isAction = true;
}
