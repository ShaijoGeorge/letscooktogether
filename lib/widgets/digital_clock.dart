import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// Displays centered, scaled tabular digits with an optional helper caption.
class DigitalClock extends StatelessWidget {
  final String displayText;
  final Color textColor;
  final String? helperText;

  const DigitalClock({
    super.key,
    required this.displayText,
    this.textColor = AppTheme.primaryText,
    this.helperText,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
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
      ],
    );
  }
}
