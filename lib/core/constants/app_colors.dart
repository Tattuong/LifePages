import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF3F5346);
  static const Color primaryLight = Color(0xFF6E8B6A);
  static const Color coral = Color(0xFFE98978);
  static const Color coralSoft = Color(0xFFF6D7D0);
  static const Color ink = Color(0xFF2A332C);

  static const Color accent = primary;
  static const Color success = Color(0xFF16C47F);
  static const Color warning = Color(0xFFF5C542);
  static const Color error = Color(0xFFE5484D);
  static const Color coin = Color(0xFFFFC107);
  static const Color onGold = Color(0xFF3B1408);
  static const Color onPrimary = Colors.white;

  static const Color background = Color(0xFFF6F1E7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFBF8F2);
  static const Color surfaceVariant = Color(0xFFE7EDE4);
  static const Color border = Color(0xFFE2D9CC);

  static const Color textPrimary = Color(0xFF2A332C);
  static const Color textSecondary = Color(0xFF5E6A60);
  static const Color textMuted = Color(0xFF7A8478);

  static const Color darkBackground = Color(0xFF141A16);
  static const Color darkSurface = Color(0xFF1E2822);
  static const Color darkInk = Color(0xFFF6F1E7);
  static const Color darkTextSecondary = Color(0xFFC9D2C8);
  static const Color darkTextMuted = Color(0xFF8E9B90);
  static const Color lightBackground = Color(0xFFF7F3EA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF2A332C);
  static const Color onSurfaceVariant = Color(0xFF5E6A60);

  static const List<Color> listPalette = [
    Color(0xFF3F5346),
    Color(0xFFE07A6A),
    Color(0xFFC4A484),
    Color(0xFF6E8B6A),
    Color(0xFF2F6E90),
    Color(0xFFE8A0B0),
  ];

  static Color brand(BuildContext context) => Theme.of(context).colorScheme.primary;
  static Color primaryOf(BuildContext context) => Theme.of(context).colorScheme.primary;
  static Color onPrimaryOf(BuildContext context) => Theme.of(context).colorScheme.onPrimary;
  static Color primaryLightOf(BuildContext context) => Theme.of(context).colorScheme.secondary;
  static Color canvasOf(BuildContext context) => Theme.of(context).scaffoldBackgroundColor;
  static Color surfaceOf(BuildContext context) => Theme.of(context).colorScheme.surface;
  static Color borderOf(BuildContext context) => Theme.of(context).colorScheme.outline;
  static Color inkOf(BuildContext context) => Theme.of(context).colorScheme.onSurface;

  static Color secondaryInk(BuildContext context) => Theme.of(context).colorScheme.onSurfaceVariant;

  static Color mutedInk(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextMuted : textMuted;

  static Color primarySoftOf(BuildContext context) =>
      Color.lerp(primaryOf(context), surfaceOf(context), 0.78) ?? primaryLightOf(context);

  static Color listColor(int index) => listPalette[index % listPalette.length];

  static List<BoxShadow> softShadow({double opacity = 0.10}) => [
        BoxShadow(
          color: const Color(0xFF111111).withValues(alpha: opacity),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6E8B6A), Color(0xFF3F5346)],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6E8B6A), Color(0xFF3F5346)],
  );

  static const LinearGradient gameGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3F5346), Color(0xFF6E8B6A)],
  );
}
