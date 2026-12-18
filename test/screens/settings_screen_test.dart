import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:niyata/app/app_theme.dart';
import 'package:niyata/models/app_preferences.dart';
import 'package:niyata/models/timer_state.dart';
import 'package:niyata/screens/settings_screen.dart';
import 'package:niyata/widgets/settings_tile.dart';

void main() {
  tearDown(() {
    AppTheme.appFontNotifier.value = AppFont.inter;
  });

  testWidgets(
    'SettingsScreen renders live preview, font selectors, and updates durations',
    (WidgetTester tester) async {
      AppPreferences? latestPrefs;
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(
            onPreferencesChanged: (prefs) => latestPrefs = prefs,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('LIVE PREVIEW'), findsOneWidget);
      expect(find.text('Clock Font'), findsOneWidget);
      expect(find.text('App Font'), findsOneWidget);
      expect(find.text('Digital-7'), findsOneWidget);

      await tester.tap(find.text('Digital-7'));
      await tester.pump();
      expect(latestPrefs?.clockFont, ClockFont.digital7);

      await tester.tap(find.text('Space Grotesk').last);
      await tester.pump();
      expect(latestPrefs?.appFont, AppFont.spaceGrotesk);
      expect(AppTheme.appFontNotifier.value, AppFont.spaceGrotesk);

      await tester.scrollUntilVisible(find.text('Clock Layout'), 200);
      await tester.pump();
      expect(find.text('Clock Layout'), findsOneWidget);
      await tester.tap(find.text('Editorial'));
      await tester.pump();
      expect(latestPrefs?.clockLayout, ClockLayout.editorial);

      await tester.scrollUntilVisible(find.text('Clock Size'), 200);
      await tester.pump();
      expect(find.text('Clock Size'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      await tester.drag(find.byType(Slider), const Offset(80, 0));
      await tester.pump();
      expect(latestPrefs?.clockScale, greaterThan(1.0));
      expect(find.text('Reset'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(latestPrefs?.clockScale, 1.0);
      expect(find.text('100%'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Focus Duration'), 200);
      await tester.pump();
      expect(find.text('Focus Duration'), findsOneWidget);
      expect(find.text('25 min'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_circle_outline).first);
      await tester.pump();
      expect(latestPrefs?.focusDurationMinutes, 30);
      expect(find.text('30 min'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Break Duration'), 200);
      await tester.pump();
      expect(find.text('Break Duration'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.remove_circle_outline).last);
      await tester.pump();
      expect(latestPrefs?.breakDurationMinutes, 4);
      expect(find.text('4 min'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('SettingsScreen cycles clock format and toggles switches', (
    WidgetTester tester,
  ) async {
    AppPreferences? latestPrefs;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          onPreferencesChanged: (prefs) => latestPrefs = prefs,
        ),
      ),
    );
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Clock Format'), 200);
    await tester.pump();
    expect(find.text('12-hour'), findsOneWidget);
    await tester.tap(find.text('Clock Format'));
    await tester.pump();
    expect(latestPrefs?.clockFormat, ClockFormat.h24);
    expect(find.text('24-hour'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Show Milliseconds'), 200);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Show Milliseconds'),
          matching: find.byType(SettingsTile),
        ),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(latestPrefs?.showMilliseconds, isTrue);
    expect(latestPrefs?.showSeconds, isTrue);

    await tester.scrollUntilVisible(find.text('Show Seconds'), -200);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Show Seconds'),
          matching: find.byType(SettingsTile),
        ),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(latestPrefs?.showSeconds, isFalse);
    expect(latestPrefs?.showMilliseconds, isFalse);

    await tester.scrollUntilVisible(find.text('Completion Vibration'), 200);
    await tester.pump();
    expect(find.text('Completion Sound'), findsOneWidget);
    expect(find.text('Completion Vibration'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Completion Sound'),
          matching: find.byType(SettingsTile),
        ),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(latestPrefs?.soundEnabled, isFalse);

    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Completion Vibration'),
          matching: find.byType(SettingsTile),
        ),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(latestPrefs?.vibrationEnabled, isFalse);
    expect(tester.takeException(), isNull);
  });
}
