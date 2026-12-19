import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/app_preferences.dart';
import '../models/timer_state.dart';
import '../services/auth_service.dart';
import '../services/measurement_service.dart';
import '../widgets/settings_tile.dart';
import 'account_screen.dart';

/// Application settings screen for clock, display, feedback, and durations.
class SettingsScreen extends StatefulWidget {
  final AppPreferences initialPreferences;
  final ValueChanged<AppPreferences>? onPreferencesChanged;
  final AuthService? authService;
  final MeasurementService? measurementService;

  const SettingsScreen({
    super.key,
    this.initialPreferences = const AppPreferences(),
    this.onPreferencesChanged,
    this.authService,
    this.measurementService,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppPreferences _prefs;
  late final MeasurementService _measurementService;
  bool _analyticsOptedOut = false;

  @override
  void initState() {
    super.initState();
    _prefs = widget.initialPreferences;
    _measurementService = widget.measurementService ?? MeasurementService();
    _loadAnalyticsOptOut();
  }

  Future<void> _loadAnalyticsOptOut() async {
    final optedOut = await _measurementService.isOptedOut();
    if (!mounted) return;
    setState(() {
      _analyticsOptedOut = optedOut;
    });
  }

  Future<void> _toggleAnalytics(bool enabled) async {
    final optedOut = !enabled;
    setState(() {
      _analyticsOptedOut = optedOut;
    });
    await _measurementService.setOptedOut(optedOut);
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

  Widget _buildFontPreviewCard() {
    final previewScale = _prefs.clockScale.clamp(0.60, 1.50);
    final clockStyle = AppTheme.displayTextStyle(clockFont: _prefs.clockFont)
        .copyWith(
          fontSize: 32 * previewScale,
          letterSpacing: _prefs.clockFont == ClockFont.digital7 ? 1.5 : 2.0,
        );
    final periodStyle = AppTheme.periodTextStyle(
      clockFont: _prefs.clockFont,
    ).copyWith(fontSize: 12 * previewScale, letterSpacing: 1.2);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LIVE PREVIEW',
            style: TextStyle(
              color: AppTheme.mutedText,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              fontFamily: _prefs.appFont.fontFamily,
              fontVariations: AppTheme.weightVariations(
                _prefs.appFont.isVariable,
                600,
              ),
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _buildPreviewContent(clockStyle, periodStyle),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'FRI, DEC 18',
                style: TextStyle(
                  color: AppTheme.subtleText,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  fontFamily: _prefs.appFont.fontFamily,
                  fontVariations: AppTheme.weightVariations(
                    _prefs.appFont.isVariable,
                    500,
                  ),
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewContent(TextStyle clockStyle, TextStyle periodStyle) {
    switch (_prefs.clockLayout) {
      case ClockLayout.classic:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('12:45:09', style: clockStyle),
            const SizedBox(width: 6),
            Text('PM', style: periodStyle),
          ],
        );
      case ClockLayout.editorial:
        return Row(
          children: [
            Text('12:45', style: clockStyle),
            const SizedBox(width: 10),
            Container(width: 1.5, height: 24, color: AppTheme.surfaceBorder),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('09', style: periodStyle),
                Text(
                  'PM',
                  style: periodStyle.copyWith(
                    fontSize: periodStyle.fontSize! * 0.75,
                    color: AppTheme.subtleText,
                  ),
                ),
              ],
            ),
          ],
        );
      case ClockLayout.compact:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.surfaceBorder),
          ),
          child: Row(
            children: [
              Text(
                '12:45:09',
                style: clockStyle.copyWith(
                  fontSize: clockStyle.fontSize! * 0.75,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'PM',
                style: periodStyle.copyWith(
                  fontSize: periodStyle.fontSize! * 0.8,
                ),
              ),
            ],
          ),
        );
      case ClockLayout.stacked:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '12',
                  style: clockStyle.copyWith(
                    fontSize: clockStyle.fontSize! * 0.72,
                    height: 0.95,
                  ),
                ),
                Text(
                  '45',
                  style: clockStyle.copyWith(
                    fontSize: clockStyle.fontSize! * 0.72,
                    color: AppTheme.secondaryText,
                    height: 0.95,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Text('09 PM', style: periodStyle),
          ],
        );
    }
  }

  Widget _buildFontSelectorCard<T>({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<T> options,
    required T selected,
    required String Function(T) labelOf,
    required String Function(T) familyOf,
    required bool Function(T) isVariableOf,
    required ValueChanged<T> onSelected,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.secondaryText, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppTheme.subtleText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((option) {
              final isSelected = option == selected;
              return ChoiceChip(
                label: Text(
                  labelOf(option),
                  style: TextStyle(
                    fontFamily: familyOf(option),
                    fontVariations: AppTheme.weightVariations(
                      isVariableOf(option),
                      isSelected ? 600 : 400,
                    ),
                    fontSize: 12,
                    color: isSelected
                        ? AppTheme.background
                        : AppTheme.secondaryText,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) => onSelected(option),
                selectedColor: AppTheme.primaryText,
                backgroundColor: AppTheme.background,
                side: BorderSide(
                  color: isSelected
                      ? AppTheme.primaryText
                      : AppTheme.surfaceBorder,
                ),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildClockLayoutCard() {
    return _buildFontSelectorCard<ClockLayout>(
      icon: Icons.dashboard_outlined,
      title: 'Clock Layout',
      subtitle: 'Visual arrangement of clock digits',
      options: ClockLayout.values,
      selected: _prefs.clockLayout,
      labelOf: (l) => l.displayName,
      familyOf: (_) => _prefs.appFont.fontFamily,
      isVariableOf: (_) => _prefs.appFont.isVariable,
      onSelected: (layout) => _update(_prefs.copyWith(clockLayout: layout)),
    );
  }

  Widget _buildClockScaleCard() {
    final percent = (_prefs.clockScale * 100).round();
    final isDefault = percent == 100;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.format_size,
                color: AppTheme.secondaryText,
                size: 22,
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clock Size',
                      style: TextStyle(
                        color: AppTheme.primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Scale clock digits (60%–150%)',
                      style: TextStyle(
                        color: AppTheme.subtleText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isDefault)
                TextButton(
                  onPressed: () => _update(
                    _prefs.copyWith(
                      clockScale: AppPreferences.defaultClockScale,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.subtleText,
                    minimumSize: const Size(48, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('Reset', style: TextStyle(fontSize: 12)),
                ),
              Text(
                '$percent%',
                style: const TextStyle(
                  color: AppTheme.primaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Slider(
            value: _prefs.clockScale,
            min: AppPreferences.minClockScale,
            max: AppPreferences.maxClockScale,
            divisions: 18,
            activeColor: AppTheme.primaryText,
            inactiveColor: AppTheme.surfaceBorder,
            onChanged: (value) => _update(_prefs.copyWith(clockScale: value)),
          ),
        ],
      ),
    );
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
          _buildFontPreviewCard(),
          _buildFontSelectorCard<ClockFont>(
            icon: Icons.text_fields,
            title: 'Clock Font',
            subtitle: 'Typography for clock & Pomodoro digits',
            options: ClockFont.values,
            selected: _prefs.clockFont,
            labelOf: (f) => f.displayName,
            familyOf: (f) => f.fontFamily,
            isVariableOf: (f) => f.isVariable,
            onSelected: (font) => _update(_prefs.copyWith(clockFont: font)),
          ),
          _buildFontSelectorCard<AppFont>(
            icon: Icons.font_download_outlined,
            title: 'App Font',
            subtitle: 'Typography for settings, dialogs & onboarding',
            options: AppFont.values,
            selected: _prefs.appFont,
            labelOf: (f) => f.displayName,
            familyOf: (f) => f.fontFamily,
            isVariableOf: (f) => f.isVariable,
            onSelected: (font) {
              AppTheme.appFontNotifier.value = font;
              _update(_prefs.copyWith(appFont: font));
            },
          ),
          _buildClockLayoutCard(),
          _buildClockScaleCard(),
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
                  focusDurationMinutes:
                      _prefs.focusDurationMinutes -
                      AppPreferences.focusStepMinutes,
                ),
              ),
              onIncrement: () => _update(
                _prefs.copyWith(
                  focusDurationMinutes:
                      _prefs.focusDurationMinutes +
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
                  breakDurationMinutes:
                      _prefs.breakDurationMinutes -
                      AppPreferences.breakStepMinutes,
                ),
              ),
              onIncrement: () => _update(
                _prefs.copyWith(
                  breakDurationMinutes:
                      _prefs.breakDurationMinutes +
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
          SettingsTile(
            icon: Icons.analytics_outlined,
            title: 'Anonymous Usage Metrics',
            subtitle:
                'Share a random install ID, app version, and daily activity. No ads or tracking.',
            trailing: Switch(
              value: !_analyticsOptedOut,
              onChanged: _toggleAnalytics,
            ),
          ),
          SettingsTile(
            icon: Icons.account_circle_outlined,
            title: 'Account',
            subtitle: 'Optional sign-in and Plus recovery',
            trailing: const Icon(
              Icons.chevron_right,
              color: AppTheme.mutedText,
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      AccountScreen(authService: widget.authService),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
