import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/timer_state.dart';

/// Corner overlay controls for guide, settings, orientation, mode toggle, and date.
class ClockControls extends StatelessWidget {
  final bool visible;
  final AppMode currentMode;
  final String? formattedDate;
  final VoidCallback onShowGuide;
  final VoidCallback? onOpenSettings;
  final VoidCallback onToggleOrientation;
  final VoidCallback onToggleMode;

  const ClockControls({
    super.key,
    required this.visible,
    required this.currentMode,
    required this.onShowGuide,
    required this.onToggleOrientation,
    required this.onToggleMode,
    this.onOpenSettings,
    this.formattedDate,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          // Mode Toggle Button (Bottom Right)
          Positioned(
            bottom: 20,
            right: 20,
            child: AnimatedOpacity(
              opacity: visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: IconButton(
                onPressed: visible ? onToggleMode : null,
                icon: Icon(
                  currentMode == AppMode.clock
                      ? Icons.timer_outlined
                      : Icons.access_time,
                  color: AppTheme.mutedText,
                  size: AppTheme.controlIconSize,
                ),
                tooltip: currentMode == AppMode.clock
                    ? 'Switch to Timer'
                    : 'Switch to Clock',
              ),
            ),
          ),

          // Rotation Toggle Button (Top Right)
          Positioned(
            top: 20,
            right: 20,
            child: AnimatedOpacity(
              opacity: visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: IconButton(
                onPressed: visible ? onToggleOrientation : null,
                icon: const Icon(
                  Icons.screen_rotation_alt,
                  color: AppTheme.mutedText,
                  size: AppTheme.controlIconSize,
                ),
                tooltip: 'Rotate Screen',
              ),
            ),
          ),

          // Guide & Settings Buttons (Top Left)
          Positioned(
            top: 20,
            left: 20,
            child: AnimatedOpacity(
              opacity: visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: visible ? onShowGuide : null,
                    icon: const Icon(
                      Icons.info_outline,
                      color: AppTheme.mutedText,
                      size: AppTheme.controlIconSize,
                    ),
                    tooltip: 'How to use',
                  ),
                  if (onOpenSettings != null)
                    IconButton(
                      onPressed: visible ? onOpenSettings : null,
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: AppTheme.mutedText,
                        size: AppTheme.controlIconSize,
                      ),
                      tooltip: 'Settings',
                    ),
                ],
              ),
            ),
          ),

          if (formattedDate != null)
            Positioned(
              bottom: 32,
              left: 28,
              child: AnimatedOpacity(
                opacity: visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 250),
                child: Text(
                  formattedDate!,
                  style: AppTheme.dateTextStyle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
