import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// Full-screen gesture and button guide overlay.
class TutorialDialog extends StatelessWidget {
  final VoidCallback? onReplayTour;

  const TutorialDialog({super.key, this.onReplayTour});

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: isLandscape
                  ? _buildLandscapeLayout(context)
                  : _buildPortraitLayout(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildGesturesSection(),
        const SizedBox(height: 30),
        _buildButtonsSection(),
        const SizedBox(height: 40),
        _buildFooter(context),
      ],
    );
  }

  Widget _buildLandscapeLayout(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: _buildGesturesSection()),
            const SizedBox(width: 40),
            Expanded(child: _buildButtonsSection()),
          ],
        ),
        const SizedBox(height: 30),
        _buildFooter(context),
      ],
    );
  }

  Widget _buildGesturesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('GESTURES', style: AppTheme.sectionHeadingStyle),
        const SizedBox(height: 20),
        _buildGuideItem(Icons.touch_app, 'Single Tap', 'Hide / Show Controls'),
        _buildGuideItem(
          Icons.ads_click,
          'Double Tap',
          'Toggle Format (AM/PM)\nStart / Pause (Pomodoro Timer)',
        ),
        _buildGuideItem(
          Icons.gesture,
          'Long Press',
          'Reset Timer (Pomodoro Mode)',
        ),
      ],
    );
  }

  Widget _buildButtonsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('BUTTONS', style: AppTheme.sectionHeadingStyle),
        const SizedBox(height: 20),
        _buildGuideItem(Icons.info_outline, 'Top Left', 'Show this guide'),
        _buildGuideItem(
          Icons.screen_rotation_alt,
          'Top Right',
          'Rotate Screen',
        ),
        _buildGuideItem(
          Icons.swap_horiz,
          'Bottom Right',
          'Switch Clock / Pomodoro Timer',
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onReplayTour != null) ...[
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onReplayTour!();
              },
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text(
                'TAKE GUIDED TOUR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFamily: AppTheme.fontFamily,
                  letterSpacing: 1.4,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryText,
                side: const BorderSide(color: AppTheme.surfaceBorder),
                backgroundColor: AppTheme.surface,
                minimumSize: const Size(0, AppTheme.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'TAP ANYWHERE TO CLOSE',
            style: TextStyle(color: AppTheme.footerText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideItem(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.secondaryText, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.toUpperCase(), style: AppTheme.guideTitleStyle),
                const SizedBox(height: 4),
                Text(description, style: AppTheme.guideBodyStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

