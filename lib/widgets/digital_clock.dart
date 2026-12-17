import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// Displays large scaled tabular digits with an optional helper caption below.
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
    return Center(
      child: FittedBox(
        fit: BoxFit.contain,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                displayText,
                style: AppTheme.displayTextStyle(color: textColor),
              ),
              if (helperText != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    helperText!,
                    style: AppTheme.helperTextStyle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

