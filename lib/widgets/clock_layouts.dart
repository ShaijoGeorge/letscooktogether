import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/app_preferences.dart';
import 'digital_clock.dart';

/// Shared immutable clock readout consumed by all clock layout widgets.
class ClockDisplayData {
  final String hoursText;
  final String minutesText;
  final String? secondsText;
  final String fullTimeText;
  final String? periodText;
  final String? dateText;
  final ClockFont clockFont;
  final double clockScale;
  final bool showWordmark;

  const ClockDisplayData({
    required this.hoursText,
    required this.minutesText,
    this.secondsText,
    required this.fullTimeText,
    this.periodText,
    this.dateText,
    this.clockFont = ClockFont.inter,
    this.clockScale = AppPreferences.defaultClockScale,
    this.showWordmark = true,
  });

  String get semanticLabel => periodText != null && periodText!.isNotEmpty
      ? '$fullTimeText $periodText'
      : fullTimeText;
}

/// Renders the shared [ClockDisplayData] using the selected [ClockLayout].
class ClockLayoutView extends StatelessWidget {
  final ClockLayout layout;
  final ClockDisplayData data;

  const ClockLayoutView({
    super.key,
    required this.layout,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    switch (layout) {
      case ClockLayout.classic:
        return DigitalClock(
          displayText: data.fullTimeText,
          periodText: data.periodText,
          clockFont: data.clockFont,
          clockScale: data.clockScale,
          showWordmark: data.showWordmark,
        );
      case ClockLayout.editorial:
        return _EditorialClockLayout(data: data);
      case ClockLayout.compact:
        return _CompactClockLayout(data: data);
      case ClockLayout.stacked:
        return _StackedClockLayout(data: data);
    }
  }
}

class _WordmarkFooter extends StatelessWidget {
  const _WordmarkFooter();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
    );
  }
}

/// Editorial layout: asymmetric hero HH:mm paired with crisp metadata column.
class _EditorialClockLayout extends StatelessWidget {
  final ClockDisplayData data;

  const _EditorialClockLayout({required this.data});

  @override
  Widget build(BuildContext context) {
    final heroText = '${data.hoursText}:${data.minutesText}';
    final safeScale = AppPreferences.clampClockScale(data.clockScale);
    final boxFactor = (0.76 * safeScale).clamp(0.45, 0.96);

    return Stack(
      children: [
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscape = constraints.maxWidth > constraints.maxHeight;
              return Center(
                child: Semantics(
                  readOnly: true,
                  label: data.semanticLabel,
                  child: SizedBox(
                    width: constraints.maxWidth * boxFactor,
                    height: constraints.maxHeight * boxFactor,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: isLandscape
                          ? _buildLandscape(heroText)
                          : _buildPortrait(heroText),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (data.showWordmark) const _WordmarkFooter(),
      ],
    );
  }

  Widget _buildLandscape(String heroText) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          heroText,
          maxLines: 1,
          style: AppTheme.displayTextStyle(clockFont: data.clockFont),
        ),
        const SizedBox(width: 36),
        Container(
          width: 2,
          height: 120,
          color: AppTheme.surfaceBorder,
        ),
        const SizedBox(width: 36),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (data.secondsText != null)
              Text(
                data.secondsText!,
                style: AppTheme.periodTextStyle(
                  color: AppTheme.secondaryText,
                  clockFont: data.clockFont,
                ).copyWith(fontSize: 56),
              ),
            if (data.periodText != null) ...[
              const SizedBox(height: 6),
              Text(
                data.periodText!,
                style: AppTheme.periodTextStyle(
                  color: AppTheme.subtleText,
                  clockFont: data.clockFont,
                ).copyWith(fontSize: 28, letterSpacing: 3.0),
              ),
            ],
            if (data.dateText != null) ...[
              const SizedBox(height: 10),
              Text(
                data.dateText!,
                style: AppTheme.dateTextStyle.copyWith(fontSize: 20),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildPortrait(String heroText) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.dateText != null || data.periodText != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (data.dateText != null)
                Text(
                  data.dateText!,
                  style: AppTheme.dateTextStyle.copyWith(fontSize: 22),
                ),
              if (data.dateText != null && data.periodText != null)
                const SizedBox(width: 18),
              if (data.periodText != null)
                Text(
                  data.periodText!,
                  style: AppTheme.periodTextStyle(
                    color: AppTheme.subtleText,
                    clockFont: data.clockFont,
                  ).copyWith(fontSize: 24),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Text(
          heroText,
          maxLines: 1,
          style: AppTheme.displayTextStyle(clockFont: data.clockFont),
        ),
        if (data.secondsText != null)
          Text(
            ':${data.secondsText}',
            style: AppTheme.periodTextStyle(
              color: AppTheme.subtleText,
              clockFont: data.clockFont,
            ).copyWith(fontSize: 54),
          ),
      ],
    );
  }
}

/// Compact layout: restrained, quiet readout framed with generous negative space.
class _CompactClockLayout extends StatelessWidget {
  final ClockDisplayData data;

  const _CompactClockLayout({required this.data});

  @override
  Widget build(BuildContext context) {
    final safeScale = AppPreferences.clampClockScale(data.clockScale);
    final boxFactor = (0.52 * safeScale).clamp(0.31, 0.78);

    return Stack(
      children: [
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: Semantics(
                  readOnly: true,
                  label: data.semanticLabel,
                  child: SizedBox(
                    width: constraints.maxWidth * boxFactor,
                    height: constraints.maxHeight * boxFactor,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 44,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: AppTheme.surfaceBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: data.fullTimeText,
                                style: AppTheme.displayTextStyle(
                                  clockFont: data.clockFont,
                                ).copyWith(fontSize: 120),
                                children: [
                                  if (data.periodText != null)
                                    TextSpan(
                                      text: ' ${data.periodText}',
                                      style: AppTheme.periodTextStyle(
                                        color: AppTheme.secondaryText,
                                        clockFont: data.clockFont,
                                      ).copyWith(fontSize: 34),
                                    ),
                                ],
                              ),
                              maxLines: 1,
                            ),
                            if (data.dateText != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                data.dateText!,
                                style: AppTheme.dateTextStyle.copyWith(
                                  fontSize: 22,
                                  letterSpacing: 3.0,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (data.showWordmark) const _WordmarkFooter(),
      ],
    );
  }
}

/// Stacked layout: bold vertical hours over minutes, adapting to orientation.
class _StackedClockLayout extends StatelessWidget {
  final ClockDisplayData data;

  const _StackedClockLayout({required this.data});

  @override
  Widget build(BuildContext context) {
    final safeScale = AppPreferences.clampClockScale(data.clockScale);
    final boxFactor = (0.76 * safeScale).clamp(0.45, 0.96);

    return Stack(
      children: [
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscape = constraints.maxWidth > constraints.maxHeight;
              return Center(
                child: Semantics(
                  readOnly: true,
                  label: data.semanticLabel,
                  child: SizedBox(
                    width: constraints.maxWidth * boxFactor,
                    height: constraints.maxHeight * boxFactor,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: isLandscape
                          ? _buildLandscape()
                          : _buildPortrait(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (data.showWordmark) const _WordmarkFooter(),
      ],
    );
  }

  Widget _buildFixedSeconds(
    String secondsText,
    TextStyle style, {
    Alignment alignment = Alignment.centerLeft,
  }) {
    // Use an invisible wide-digit template so the box width never shifts
    // between ticks across proportional fonts and Digital-7.
    final template = secondsText.contains('.') ? '00.00' : '00';
    return Stack(
      alignment: alignment,
      children: [
        Opacity(
          opacity: 0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Text(template, maxLines: 1, style: style),
            ),
          ),
        ),
        Text(secondsText, maxLines: 1, style: style),
      ],
    );
  }

  Widget _buildPortrait() {
    final digitStyle = AppTheme.displayTextStyle(
      clockFont: data.clockFont,
    ).copyWith(height: 0.92);
    final secondsStyle = AppTheme.periodTextStyle(
      color: AppTheme.subtleText,
      clockFont: data.clockFont,
    ).copyWith(fontSize: 42);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(data.hoursText, style: digitStyle),
        Text(
          data.minutesText,
          style: digitStyle.copyWith(color: AppTheme.secondaryText),
        ),
        if (data.secondsText != null || data.periodText != null) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (data.secondsText != null)
                _buildFixedSeconds(
                  data.secondsText!,
                  secondsStyle,
                  alignment: Alignment.center,
                ),
              if (data.secondsText != null && data.periodText != null)
                const SizedBox(width: 18),
              if (data.periodText != null)
                Text(
                  data.periodText!,
                  style: AppTheme.periodTextStyle(
                    color: AppTheme.mutedText,
                    clockFont: data.clockFont,
                  ).copyWith(fontSize: 32),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildLandscape() {
    final digitStyle = AppTheme.displayTextStyle(
      clockFont: data.clockFont,
    ).copyWith(fontSize: 160, height: 0.92);
    final secondsStyle = AppTheme.periodTextStyle(
      color: AppTheme.subtleText,
      clockFont: data.clockFont,
    ).copyWith(fontSize: 48);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(data.hoursText, style: digitStyle),
            Text(
              data.minutesText,
              style: digitStyle.copyWith(color: AppTheme.secondaryText),
            ),
          ],
        ),
        if (data.secondsText != null || data.periodText != null) ...[
          const SizedBox(width: 28),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (data.secondsText != null)
                  _buildFixedSeconds(data.secondsText!, secondsStyle),
                if (data.periodText != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    data.periodText!,
                    style: AppTheme.periodTextStyle(
                      color: AppTheme.mutedText,
                      clockFont: data.clockFont,
                    ).copyWith(fontSize: 28),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
