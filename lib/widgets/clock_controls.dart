import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/timer_state.dart';

/// Corner overlay controls for info guide, orientation, mode toggle, and date.
class ClockControls extends StatelessWidget {
  final bool visible;
  final AppMode currentMode;
  final String? formattedDate;
  final VoidCallback onShowGuide;
  final VoidCallback onToggleOrientation;
  final VoidCallback onToggleMode;

  const ClockControls({
    super.key,
    required this.visible,
    required this.currentMode,
    required this.onShowGuide,
    required this.onToggleOrientation,
    required this.onToggleMode,
    this.formattedDate,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Mode Toggle Button (Bottom Right)
        Positioned(
          bottom: 30,
          right: 30,
          child: AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: IconButton(
              onPressed: visible ? onToggleMode : null,
              icon: Icon(
                currentMode == AppMode.clock
                    ? Icons.timer_outlined
                    : Icons.access_time,
                color: AppTheme.mutedText,
                size: 32,
              ),
              tooltip: currentMode == AppMode.clock
                  ? 'Switch to Timer'
                  : 'Switch to Clock',
            ),
          ),
        ),

        // Rotation Toggle Button (Top Right)
        Positioned(
          top: 30,
          right: 30,
          child: AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: IconButton(
              onPressed: visible ? onToggleOrientation : null,
              icon: const Icon(
                Icons.screen_rotation_alt,
                color: AppTheme.mutedText,
                size: 32,
              ),
              tooltip: 'Rotate Screen',
            ),
          ),
        ),

        // Tutorial Info Button (Top Left)
        Positioned(
          top: 30,
          left: 30,
          child: AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: IconButton(
              onPressed: visible ? onShowGuide : null,
              icon: const Icon(
                Icons.info_outline,
                color: AppTheme.mutedText,
                size: 32,
              ),
              tooltip: 'How to use',
            ),
          ),
        ),

        if (formattedDate != null)
          Positioned(
            bottom: 40,
            left: 40,
            child: AnimatedOpacity(
              opacity: visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: Text(
                formattedDate!,
                style: AppTheme.dateTextStyle,
              ),
            ),
          ),
      ],
    );
  }
}

