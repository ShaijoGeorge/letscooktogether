import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// Displays centered, scaled tabular digits with an optional helper caption.
class DigitalClock extends StatelessWidget {
  final String displayText;
  final Color textColor;
  final String? helperText;
  final String? semanticLabel;
  final bool showWordmark;

  const DigitalClock({
    super.key,
    required this.displayText,
    this.textColor = AppTheme.primaryText,
    this.helperText,
    this.semanticLabel,
    this.showWordmark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: Semantics(
            readOnly: true,
            label: semanticLabel ?? displayText,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  displayText,
                  maxLines: 1,
                  style: AppTheme.displayTextStyle(color: textColor),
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
