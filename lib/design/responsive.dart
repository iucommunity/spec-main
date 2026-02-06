import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Breakpoints and helpers for responsive / adaptive layout.
///
/// Usage:
///   final bp = Breakpoint.of(context);
///   final padding = bp.screenPadding;

enum Breakpoint {
  compact, // < 360
  medium, // 360–419
  large, // 420–599
  tablet; // >= 600

  static Breakpoint of(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 360) return compact;
    if (w < 420) return medium;
    if (w < 600) return large;
    return tablet;
  }

  bool get isTablet => this == tablet;
  bool get isCompact => this == compact;
  bool get isAtLeastLarge => this == large || this == tablet;
}

/// Extension helpers on [Breakpoint].
extension BreakpointHelpers on Breakpoint {
  /// Horizontal screen padding.
  double get screenHPadding {
    switch (this) {
      case Breakpoint.compact:
        return 12;
      case Breakpoint.medium:
        return 16;
      case Breakpoint.large:
        return 20;
      case Breakpoint.tablet:
        return 24;
    }
  }

  /// Vertical screen padding.
  double get screenVPadding {
    switch (this) {
      case Breakpoint.compact:
        return 12;
      case Breakpoint.medium:
        return 16;
      case Breakpoint.large:
        return 16;
      case Breakpoint.tablet:
        return 20;
    }
  }

  EdgeInsets get screenPadding =>
      EdgeInsets.symmetric(horizontal: screenHPadding, vertical: screenVPadding);

  /// Max content width for tablets (center the content).
  double? get maxContentWidth {
    if (this == Breakpoint.tablet) return 680;
    return null;
  }

  /// Grid cross-axis count for list-to-grid conversion in landscape / tablet.
  int get gridColumns {
    switch (this) {
      case Breakpoint.compact:
      case Breakpoint.medium:
      case Breakpoint.large:
        return 1;
      case Breakpoint.tablet:
        return 2;
    }
  }

  /// Card aspect ratio in landscape.
  double get cardAspectRatio {
    if (this == Breakpoint.tablet) return 1.4;
    return 1.0;
  }
}

/// Scales a value with clamping based on screen width.
///
/// [base] is the value at 375 logical px.
/// Returns a scaled version clamped to [min]..[max].
double scaleValue(
  BuildContext context,
  double base, {
  double? min,
  double? max,
}) {
  final w = MediaQuery.sizeOf(context).width;
  final scale = w / 375.0;
  final v = base * scale;
  return v.clamp(min ?? base * 0.8, max ?? base * 1.3);
}

/// Scale font size, respecting system text scaler and clamping.
double scaleFontSize(BuildContext context, double base) {
  final scaler = MediaQuery.textScalerOf(context);
  final scaled = scaler.scale(base);
  // Clamp so layout doesn't break with extreme accessibility sizes,
  // but still allow up to 1.5x for readability.
  return scaled.clamp(base * 0.85, base * 1.5);
}

/// Constrains child to [maxWidth] and centres it (for tablets).
class ConstrainedContent extends StatelessWidget {
  final double maxWidth;
  final Widget child;
  const ConstrainedContent({
    super.key,
    this.maxWidth = 680,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Returns orientation-aware value.
T orientationValue<T>(BuildContext context, {required T portrait, required T landscape}) {
  final size = MediaQuery.sizeOf(context);
  return size.width > size.height ? landscape : portrait;
}

/// Minimum tap target (44x44 per HIG / Material).
const double kMinTapTarget = 44.0;

/// Ensures [size] is at least [kMinTapTarget].
double ensureTapTarget(double size) => math.max(size, kMinTapTarget);
