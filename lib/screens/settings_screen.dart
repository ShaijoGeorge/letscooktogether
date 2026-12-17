import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../widgets/settings_tile.dart';

/// Application settings screen.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
        children: const [
          SettingsTile(
            icon: Icons.access_time,
            title: 'Clock Format',
            subtitle: 'Double tap the clock to cycle 12h / 24h / AM-PM',
          ),
          SettingsTile(
            icon: Icons.timer_outlined,
            title: 'Focus Duration',
            subtitle: '25 minutes (Pomodoro)',
          ),
        ],
      ),
    );
  }
}

