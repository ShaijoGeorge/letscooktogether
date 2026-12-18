import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/app_preferences.dart';

/// Displays centered, scaled tabular digits with an optional period & helper caption.
class DigitalClock extends StatelessWidget {
  final String displayText;
  final String? periodText;
  final ClockFont clockFont;
  final Color textColor;
  final String? helperText;
  final String? semanticLabel;
  final bool showWordmark;

  const DigitalClock({
    super.key,
    required this.displayText,
    this.periodText,
    this.clockFont = ClockFont.inter,
    this.textColor = AppTheme.primaryText,
    this.helperText,
    this.semanticLabel,
    this.showWordmark = false,
  });

  @override
  Widget build(BuildContext context) {
    final fullLabel = periodText != null && periodText!.isNotEmpty
        ? '$displayText $periodText'
        : displayText;

    return Stack(
      children: [
        Center(
          child: Semantics(
            readOnly: true,
            label: semanticLabel ?? fullLabel,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: periodText != null && periodText!.isNotEmpty
                    ? Text.rich(
                        TextSpan(
                          text: displayText,
                          style: AppTheme.displayTextStyle(
                            color: textColor,
                            clockFont: clockFont,
                          ),
                          children: [
                            TextSpan(
                              text: ' $periodText',
                              style: AppTheme.periodTextStyle(
                                color: textColor.withValues(alpha: 0.72),
                                clockFont: clockFont,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                      )
                    : Text(
                        displayText,
                        maxLines: 1,
                        style: AppTheme.displayTextStyle(
                          color: textColor,
                          clockFont: clockFont,
                        ),
                      ),
              ),
            ),
          ),
        ),
        if (helperText != null && helperText!.isNotEmpty)
          Align(
            alignment: const Alignment(0, 0.38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                helperText!,
                textAlign: TextAlign.center,
                style: AppTheme.helperTextStyle,
              ),
            ),
          ),
        if (showWordmark)
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14.0),
                child: ExcludeSemantics(
                  child: Text(
                    'NIYATA',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.22),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.fontFamily,
                      letterSpacing: 3.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
