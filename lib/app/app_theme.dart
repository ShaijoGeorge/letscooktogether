import 'package:material_ui/material_ui.dart';

/// Centralized dark monochrome theme and typography for Niyata.
class AppTheme {
  AppTheme._();

  static const Color background = Colors.black;
  static const Color surface = Color(0xFF121212);
  static const Color surfaceBorder = Colors.white12;

  static const Color primaryText = Colors.white;
  static const Color secondaryText = Colors.white70;
  static const Color subtleText = Colors.white54;
  static const Color mutedText = Colors.white38;
  static const Color footerText = Colors.white38;

  static const String fontFamily = 'Inter';
  static const double controlIconSize = 26.0;
  static const double minTouchTarget = 48.0;

  static ThemeData get themeData {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      fontFamily: fontFamily,
      useMaterial3: true,
      colorScheme: const ColorScheme.dark(
        surface: surface,
        primary: primaryText,
        secondary: secondaryText,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: mutedText,
          iconSize: controlIconSize,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
    );
  }

  static TextStyle displayTextStyle({Color color = primaryText}) {
    return TextStyle(
      fontSize: 200,
      fontWeight: FontWeight.w900,
      color: color,
      fontFamily: fontFamily,
      letterSpacing: 4.0,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static const TextStyle dateTextStyle = TextStyle(
    color: mutedText,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    fontFamily: fontFamily,
    letterSpacing: 1.6,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle helperTextStyle = TextStyle(
    color: mutedText,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    fontFamily: fontFamily,
    letterSpacing: 1.2,
  );

  static const TextStyle sectionHeadingStyle = TextStyle(
    color: primaryText,
    fontSize: 24,
    fontWeight: FontWeight.bold,
    fontFamily: fontFamily,
    letterSpacing: 2.0,
  );

  static const TextStyle guideTitleStyle = TextStyle(
    color: primaryText,
    fontWeight: FontWeight.bold,
    fontSize: 14,
    fontFamily: fontFamily,
  );

  static const TextStyle guideBodyStyle = TextStyle(
    color: secondaryText,
    fontSize: 14,
    height: 1.4,
    fontFamily: fontFamily,
  );
}
