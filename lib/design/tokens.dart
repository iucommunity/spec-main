import 'package:flutter/material.dart';

/// Single source of truth for the SpectraVen dark-glassmorphism design system.
///
/// Every visual value in the app should reference these tokens.

// ──────────────────────────── COLORS ────────────────────────────

class AppColors {
  const AppColors._();

  // ── Base backgrounds ──
  static const Color background = Color(0xFF0A0E21);
  static const Color backgroundDeep = Color(0xFF050816);
  static const Color surface = Color(0xFF0F1328);

  // ── Primary (electric blue) ──
  static const Color primary = Color(0xFF4A7DFF);
  static const Color primaryLight = Color(0xFF6FA0FF);
  static const Color primaryDark = Color(0xFF3460D4);

  // ── Secondary (soft blue) ──
  static const Color secondary = Color(0xFF1E2B5E);
  static const Color secondaryLight = Color(0xFF2A3A7A);

  // ── Accent / highlight ──
  static const Color accent = Color(0xFF00C2FF);

  // ── Glass surfaces ──
  static const Color glassFill = Color(0x59131A35); // ~0.35 opacity
  static const Color glassFillLight = Color(0x8C1A2340); // ~0.55 opacity
  static const Color glassBorder = Color(0x1FFFFFFF); // white 0.12
  static const Color glassBorderBlue = Color(0x244A7DFF); // blue 0.14
  static const Color glassBorderSubtle = Color(0x14FFFFFF); // white 0.08

  // ── Text ──
  static const Color textPrimary = Color(0xFFF0F2FF);
  static const Color textSecondary = Color(0xFF8B98C4);
  static const Color textMuted = Color(0xFF5A6688);
  static const Color textOnPrimary = Colors.white;

  // ── Semantic ──
  static const Color success = Color(0xFF26EF76);
  static const Color error = Color(0xFFFF4D6A);
  static const Color warning = Color(0xFFFFBB33);
  static const Color info = Color(0xFF4A7DFF);

  // ── Misc ──
  static const Color divider = Color(0x1AFFFFFF);
  static const Color icon = Color(0xFF8B98C4);
  static const Color iconActive = Color(0xFF4A7DFF);
  static const Color badge = Color(0xFFFF4D6A);
  static const Color shimmer = Color(0x0DFFFFFF);
  static const Color scrim = Color(0xCC000000);
}

// ──────────────────────────── GRADIENTS ────────────────────────────

class AppGradients {
  const AppGradients._();

  /// Main background gradient (deep navy → near-black with subtle blue haze).
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0D1330),
      Color(0xFF080C1E),
      Color(0xFF050816),
    ],
  );

  /// Primary gradient for buttons, selected segments, etc.
  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF4A7DFF),
      Color(0xFF6FA0FF),
    ],
  );

  /// Subtle blue glow gradient for selected / active states.
  static const LinearGradient glow = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x334A7DFF),
      Color(0x004A7DFF),
    ],
  );

  /// Image scrim (transparent → black) for text readability on images.
  static const LinearGradient imageScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.transparent,
      Color(0xCC000000),
    ],
  );

  /// Image scrim from bottom only (for cards).
  static const LinearGradient imageScrimBottom = LinearGradient(
    begin: Alignment(0, -0.4),
    end: Alignment.bottomCenter,
    colors: [
      Colors.transparent,
      Color(0xE6000000),
    ],
  );

  /// Glass card subtle gradient overlay.
  static const LinearGradient glass = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x14FFFFFF),
      Color(0x05FFFFFF),
    ],
  );
}

// ──────────────────────────── RADII ────────────────────────────

class AppRadii {
  const AppRadii._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double pill = 100;

  /// Default card radius.
  static const double card = xl;

  static const BorderRadius cardBorder = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillBorder =
      BorderRadius.all(Radius.circular(pill));
}

// ──────────────────────────── SPACING ────────────────────────────

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: 20, vertical: 16);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets cardPaddingLg = EdgeInsets.all(20);
}

// ──────────────────────────── BLUR / SHADOW ────────────────────────────

class AppEffects {
  const AppEffects._();

  /// Standard glass blur sigma.
  static const double blurSigma = 18;

  /// Low-end / performance fallback blur sigma.
  static const double blurSigmaLow = 10;

  /// Active blur sigma (currently used).
  /// Toggle this to [blurSigmaLow] for low-end devices.
  static const double activeBlurSigma = blurSigma;

  /// Subtle blue glow shadow for primary / selected elements.
  static const List<BoxShadow> glowShadow = [
    BoxShadow(
      color: Color(0x404A7DFF),
      blurRadius: 20,
      spreadRadius: 0,
      offset: Offset(0, 4),
    ),
  ];

  /// Soft elevation shadow for cards.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 16,
      spreadRadius: 0,
      offset: Offset(0, 6),
    ),
  ];

  /// Minimal shadow.
  static const List<BoxShadow> subtleShadow = [
    BoxShadow(
      color: Color(0x20000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
}

// ──────────────────────────── ANIMATION ────────────────────────────

class AppDurations {
  const AppDurations._();

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);

  /// Stagger entrance animation for list items.
  static const Duration stagger = Duration(milliseconds: 500);

  /// Delay between each item in a staggered list.
  static const Duration staggerInterval = Duration(milliseconds: 60);
}

class AppCurves {
  const AppCurves._();

  static const Curve standard = Curves.easeOutCubic;
  static const Curve enter = Curves.easeOut;
  static const Curve exit = Curves.easeIn;

  /// Cartoon pop-in with slight overshoot (like items bouncing into place).
  static const Curve popIn = Curves.easeOutBack;
}

// ──────────────────────────── PRESS SCALE ────────────────────────────

/// The scale factor applied during press/tap animation.
const double kPressScale = 0.98;
