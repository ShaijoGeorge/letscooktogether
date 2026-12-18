import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/app_preferences.dart';
import '../models/timer_state.dart';
import '../widgets/settings_tile.dart';

/// Application settings screen for clock, display, feedback, and durations.
class SettingsScreen extends StatefulWidget {
  final AppPreferences initialPreferences;
  final ValueChanged<AppPreferences>? onPreferencesChanged;

  const SettingsScreen({
    super.key,
    this.initialPreferences = const AppPreferences(),
    this.onPreferencesChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _prefs = widget.initialPreferences;
  }

  void _update(AppPreferences next) {
    setState(() {
      _prefs = next;
    });
    widget.onPreferencesChanged?.call(next);
  }

  String _formatLabel(ClockFormat format) {
    switch (format) {
      case ClockFormat.h12:
        return '12-hour';
      case ClockFormat.h12AmPm:
        return '12-hour (AM/PM)';
      case ClockFormat.h24:
        return '24-hour';
    }
  }

  void _cycleClockFormat() {
    final ClockFormat next;
    switch (_prefs.clockFormat) {
      case ClockFormat.h12:
        next = ClockFormat.h24;
        break;
      case ClockFormat.h24:
        next = ClockFormat.h12AmPm;
        break;
      case ClockFormat.h12AmPm:
        next = ClockFormat.h12;
        break;
    }
    _update(_prefs.copyWith(clockFormat: next));
  }

  Widget _buildStepper({
    required String label,
    required bool canDecrement,
    required bool canIncrement,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: canDecrement ? onDecrement : null,
          icon: const Icon(Icons.remove_circle_outline, size: 22),
          color: AppTheme.secondaryText,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        ),
        SizedBox(
          width: 56,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.primaryText,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        IconButton(
          onPressed: canIncrement ? onIncrement : null,
          icon: const Icon(Icons.add_circle_outline, size: 22),
          color: AppTheme.secondaryText,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.primaryText,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SettingsTile(
            icon: Icons.access_time,
            title: 'Clock Format',
            subtitle: _formatLabel(_prefs.clockFormat),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppTheme.mutedText,
            ),
            onTap: _cycleClockFormat,
          ),
          SettingsTile(
            icon: Icons.timelapse,
            title: 'Show Seconds',
            subtitle: 'Display seconds on the clock',
            trailing: Switch(
              value: _prefs.showSeconds,
              onChanged: (value) => _update(
                _prefs.copyWith(
                  showSeconds: value,
                  showMilliseconds: value ? _prefs.showMilliseconds : false,
                ),
              ),
            ),
          ),
          SettingsTile(
            icon: Icons.speed,
            title: 'Show Milliseconds',
            subtitle: 'Display milliseconds alongside seconds',
            trailing: Switch(
              value: _prefs.showMilliseconds,
              onChanged: (value) => _update(
                _prefs.copyWith(
                  showMilliseconds: value,
                  showSeconds: value ? true : _prefs.showSeconds,
                ),
              ),
            ),
          ),
          SettingsTile(
            icon: Icons.calendar_today_outlined,
            title: 'Show Date',
            subtitle: 'Display date in clock mode',
            trailing: Switch(
              value: _prefs.showDate,
              onChanged: (value) => _update(_prefs.copyWith(showDate: value)),
            ),
          ),
          SettingsTile(
            icon: Icons.brightness_high_outlined,
            title: 'Keep Screen Awake',
            subtitle: 'Prevent display sleep while active',
            trailing: Switch(
              value: _prefs.keepScreenAwake,
              onChanged: (value) =>
                  _update(_prefs.copyWith(keepScreenAwake: value)),
            ),
          ),
          SettingsTile(
            icon: Icons.timer_outlined,
            title: 'Focus Duration',
            subtitle: 'Applies to next focus session (5–120 min)',
            trailing: _buildStepper(
              label: '${_prefs.focusDurationMinutes} min',
              canDecrement:
                  _prefs.focusDurationMinutes > AppPreferences.minFocusMinutes,
              canIncrement:
                  _prefs.focusDurationMinutes < AppPreferences.maxFocusMinutes,
              onDecrement: () => _update(
                _prefs.copyWith(
                  focusDurationMinutes: _prefs.focusDurationMinutes -
                      AppPreferences.focusStepMinutes,
                ),
              ),
              onIncrement: () => _update(
                _prefs.copyWith(
                  focusDurationMinutes: _prefs.focusDurationMinutes +
                      AppPreferences.focusStepMinutes,
                ),
              ),
            ),
          ),
          SettingsTile(
            icon: Icons.free_breakfast_outlined,
            title: 'Break Duration',
            subtitle: 'Applies to next break session (1–30 min)',
            trailing: _buildStepper(
              label: '${_prefs.breakDurationMinutes} min',
              canDecrement:
                  _prefs.breakDurationMinutes > AppPreferences.minBreakMinutes,
              canIncrement:
                  _prefs.breakDurationMinutes < AppPreferences.maxBreakMinutes,
              onDecrement: () => _update(
                _prefs.copyWith(
                  breakDurationMinutes: _prefs.breakDurationMinutes -
                      AppPreferences.breakStepMinutes,
                ),
              ),
              onIncrement: () => _update(
                _prefs.copyWith(
                  breakDurationMinutes: _prefs.breakDurationMinutes +
                      AppPreferences.breakStepMinutes,
                ),
              ),
            ),
          ),
          SettingsTile(
            icon: Icons.volume_up_outlined,
            title: 'Completion Sound',
            subtitle: 'Play chime when timer finishes',
            trailing: Switch(
              value: _prefs.soundEnabled,
              onChanged: (value) =>
                  _update(_prefs.copyWith(soundEnabled: value)),
            ),
          ),
          SettingsTile(
            icon: Icons.vibration,
            title: 'Completion Vibration',
            subtitle: 'Haptic feedback when timer finishes',
            trailing: Switch(
              value: _prefs.vibrationEnabled,
              onChanged: (value) =>
                  _update(_prefs.copyWith(vibrationEnabled: value)),
            ),
          ),
        ],
      ),
    );
  }
}
