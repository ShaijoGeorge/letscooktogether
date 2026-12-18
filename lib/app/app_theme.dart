import 'package:material_ui/material_ui.dart';

import '../models/app_preferences.dart';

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

  static const double controlIconSize = 26.0;
  static const double minTouchTarget = 48.0;

  /// Reactive notifier for the user-selected application UI font.
  static final ValueNotifier<AppFont> appFontNotifier = ValueNotifier<AppFont>(
    AppFont.inter,
  );

  static String get fontFamily => appFontNotifier.value.fontFamily;

  static List<FontVariation>? weightVariations(bool isVariable, double weight) {
    return isVariable ? [FontVariation('wght', weight)] : null;
  }

  static ThemeData get themeData => buildThemeData(appFontNotifier.value);

  static ThemeData buildThemeData(AppFont appFont) {
    final baseTheme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      fontFamily: appFont.fontFamily,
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
    if (!appFont.isVariable) return baseTheme;
    return baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(fontFamily: appFont.fontFamily),
    );
  }

  static TextStyle displayTextStyle({
    Color color = primaryText,
    ClockFont clockFont = ClockFont.inter,
  }) {
    final isDigital = clockFont == ClockFont.digital7;
    return TextStyle(
      fontSize: 200,
      fontWeight: isDigital ? FontWeight.w400 : FontWeight.w900,
      fontVariations: weightVariations(clockFont.isVariable, 800),
      color: color,
      fontFamily: clockFont.fontFamily,
      letterSpacing: isDigital ? 2.0 : 4.0,
      fontFeatures: isDigital ? null : const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle periodTextStyle({
    Color color = secondaryText,
    ClockFont clockFont = ClockFont.inter,
  }) {
    final isDigital = clockFont == ClockFont.digital7;
    return TextStyle(
      fontSize: 44,
      fontWeight: FontWeight.w600,
      fontVariations: weightVariations(clockFont.isVariable, 600),
      color: color,
      fontFamily: clockFont.fontFamily,
      letterSpacing: 2.0,
      fontFeatures: isDigital ? null : const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle get dateTextStyle => TextStyle(
    color: mutedText,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    fontVariations: weightVariations(appFontNotifier.value.isVariable, 500),
    fontFamily: fontFamily,
    letterSpacing: 1.6,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get helperTextStyle => TextStyle(
    color: mutedText,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    fontVariations: weightVariations(appFontNotifier.value.isVariable, 500),
    fontFamily: fontFamily,
    letterSpacing: 1.2,
  );

  static TextStyle get sectionHeadingStyle => TextStyle(
    color: primaryText,
    fontSize: 24,
    fontWeight: FontWeight.bold,
    fontVariations: weightVariations(appFontNotifier.value.isVariable, 700),
    fontFamily: fontFamily,
    letterSpacing: 2.0,
  );

  static TextStyle get guideTitleStyle => TextStyle(
    color: primaryText,
    fontWeight: FontWeight.bold,
    fontVariations: weightVariations(appFontNotifier.value.isVariable, 700),
    fontSize: 14,
    fontFamily: fontFamily,
  );

  static TextStyle get guideBodyStyle => TextStyle(
    color: secondaryText,
    fontSize: 14,
    height: 1.4,
    fontVariations: weightVariations(appFontNotifier.value.isVariable, 400),
    fontFamily: fontFamily,
  );
}
