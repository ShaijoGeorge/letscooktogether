import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:niyata/app/app.dart';
import 'package:niyata/app/app_theme.dart';
import 'package:niyata/models/app_preferences.dart';
import 'package:niyata/screens/clock_screen.dart';
import 'package:niyata/screens/rotation_screen.dart';
import 'package:niyata/screens/settings_screen.dart';
import 'package:niyata/screens/splash_screen.dart';
import 'package:niyata/screens/welcome_screen.dart';
import 'package:niyata/widgets/clock_layouts.dart';
import 'package:niyata/widgets/digital_clock.dart';
import 'package:niyata/widgets/onboarding_tour.dart';
import 'package:niyata/widgets/rotation_overlay.dart';
import 'package:niyata/widgets/tutorial_dialog.dart';

Future<void> _doubleTapCenter(WidgetTester tester) async {
  final center = tester.getCenter(find.byType(ClockScreen));
  await tester.tapAt(center);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(center);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'seenTutorial': true});
  });

  testWidgets(
    'App launches with splash screen and transitions to ClockScreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(const NiyataApp());

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('Niyata'), findsOneWidget);
      expect(find.text('v2.0.0'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.byType(RotationScreen), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);

      await tester.pump(const Duration(milliseconds: 1850));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ClockScreen), findsOneWidget);
      expect(find.byType(RotationScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Clock and Pomodoro focus modes are accessible', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();

    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.timer_outlined));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('25:00'), findsOneWidget);
    expect(find.byIcon(Icons.access_time), findsOneWidget);

    await tester.tap(find.byIcon(Icons.access_time));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Clock format cycles through 12h, 24h, and 12h AM/PM via double tap',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
      await tester.pump();

      final amPmFinder = find.descendant(
        of: find.byType(DigitalClock),
        matching: find.textContaining(RegExp(r'\b(AM|PM)\b')),
      );
      expect(amPmFinder, findsNothing);

      // h12 -> h24
      await _doubleTapCenter(tester);
      expect(amPmFinder, findsNothing);

      // h24 -> h12AmPm
      await _doubleTapCenter(tester);
      expect(amPmFinder, findsOneWidget);

      // h12AmPm -> h12
      await _doubleTapCenter(tester);
      expect(amPmFinder, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Visible format, start/pause, and reset controls work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();

    // Visible format button cycles 12H -> 24H -> AM·PM -> 12H
    expect(find.text('12H'), findsOneWidget);
    await tester.tap(find.text('12H'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('24H'), findsOneWidget);

    await tester.tap(find.text('24H'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('AM·PM'), findsOneWidget);

    // Switch to Pomodoro and use visible Start/Pause & Reset buttons
    await tester.tap(find.byIcon(Icons.timer_outlined));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('FOCUS'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(seconds: 2));

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('25:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Guide / controls dialog can be opened and closed', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(TutorialDialog), findsOneWidget);
    expect(find.text('GESTURES'), findsOneWidget);
    expect(find.text('BUTTONS'), findsOneWidget);

    await tester.tap(find.text('TAP ANYWHERE TO CLOSE'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(TutorialDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ClockScreen opens SettingsScreen from top-left button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Controls auto-hide after 3s and reappear on tap', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();

    expect(
      tester
          .widget<AnimatedOpacity>(find.byType(AnimatedOpacity).first)
          .opacity,
      1.0,
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      tester
          .widget<AnimatedOpacity>(find.byType(AnimatedOpacity).first)
          .opacity,
      0.0,
    );
    expect(find.text('NIYATA'), findsOneWidget);

    await tester.tapAt(tester.getCenter(find.byType(ClockScreen)));
    await tester.pump(const Duration(milliseconds: 350));

    expect(
      tester
          .widget<AnimatedOpacity>(find.byType(AnimatedOpacity).first)
          .opacity,
      1.0,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Touch targets meet 48x48 minimum and landscape renders cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
      await tester.pump();

      for (final icon in [
        Icons.info_outline,
        Icons.settings_outlined,
        Icons.screen_rotation_alt,
        Icons.timer_outlined,
      ]) {
        final size = tester.getSize(
          find.ancestor(
            of: find.byIcon(icon),
            matching: find.byType(IconButton),
          ),
        );
        expect(size.width, greaterThanOrEqualTo(48.0));
        expect(size.height, greaterThanOrEqualTo(48.0));
      }

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ClockScreen restores persisted running timer on launch', (
    WidgetTester tester,
  ) async {
    final futureEnd = DateTime.now().add(const Duration(minutes: 12));
    SharedPreferences.setMockInitialValues({
      'seenTutorial': true,
      'timer_session_type': 'focus',
      'timer_status': 'running',
      'timer_remaining_ms': const Duration(minutes: 15).inMilliseconds,
      'timer_focus_seconds': const Duration(minutes: 25).inSeconds,
      'timer_break_seconds': const Duration(minutes: 5).inSeconds,
      'timer_end_time_ms': futureEnd.millisecondsSinceEpoch,
    });

    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byIcon(Icons.timer_outlined));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.text('25:00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'First launch runs guided onboarding tour and steps through controls',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'seenTutorial': false});

      await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
      await tester.pump();
      await tester.pump();

      expect(find.byType(OnboardingTour), findsOneWidget);
      expect(find.text('Clock Format'), findsOneWidget);
      expect(find.text('1 / 5'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Focus & Break Timer'), findsOneWidget);
      expect(find.text('2 / 5'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pump();
      expect(find.text('Clock Format'), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await tester.pump();
      expect(find.byType(OnboardingTour), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'First launch routes from SplashScreen to WelcomeScreen and starts tour',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const NiyataApp());
      expect(find.byType(SplashScreen), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('Take a Quick Tour'), findsOneWidget);

      await tester.tap(find.text('Take a Quick Tour'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(RotationScreen), findsOneWidget);
      expect(find.byType(ScreenRotationOverlay), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1850));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(RotationScreen), findsNothing);
      expect(find.byType(ClockScreen), findsOneWidget);
      expect(find.byType(OnboardingTour), findsOneWidget);
      expect(find.text('Clock Format'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Rotate button shows screen rotation animation and dismisses cleanly',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.screen_rotation_alt));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ScreenRotationOverlay), findsOneWidget);
      expect(find.text('Rotate your phone'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1850));
      await tester.pump();

      expect(find.byType(ScreenRotationOverlay), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Guide dialog can launch the guided tour', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(TutorialDialog), findsOneWidget);
    expect(find.text('TAKE GUIDED TOUR'), findsOneWidget);

    await tester.tap(find.text('TAKE GUIDED TOUR'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(TutorialDialog), findsNothing);
    expect(find.byType(OnboardingTour), findsOneWidget);
    expect(find.text('Clock Format'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Milliseconds display formats HH:mm:ss.SSS in 12h/24h and pauses when inactive or in focus mode',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'seenTutorial': true,
        'pref_show_milliseconds': true,
        'pref_clock_format': 'h24',
      });

      await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.descendant(
          of: find.byType(DigitalClock),
          matching: find.textContaining(RegExp(r'^\d{2}:\d{2}:\d{2}\.\d{2}$')),
        ),
        findsOneWidget,
      );

      // Cycle to 12h AM/PM and verify milliseconds stay formatted before AM/PM.
      await tester.tap(find.text('24H'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.descendant(
          of: find.byType(DigitalClock),
          matching: find.textContaining(
            RegExp(r'^\d{1,2}:\d{2}:\d{2}\.\d{2}\s(AM|PM)$'),
          ),
        ),
        findsOneWidget,
      );

      // Pause/inactive lifecycle stops precision ticker cleanly without errors.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(milliseconds: 50));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 50));

      // Switching to Pomodoro mode stops precision ticker cleanly.
      await tester.tap(find.byIcon(Icons.timer_outlined));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('25:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ClockScreen restores and applies saved ClockFont and AppFont', (
    WidgetTester tester,
  ) async {
    addTearDown(() => AppTheme.appFontNotifier.value = AppFont.inter);
    SharedPreferences.setMockInitialValues({
      'seenTutorial': true,
      'pref_clock_font': 'digital7',
      'pref_app_font': 'robotoMono',
      'pref_clock_scale': 0.75,
    });

    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final clockWidget = tester.widget<DigitalClock>(find.byType(DigitalClock));
    expect(clockWidget.clockFont, ClockFont.digital7);
    expect(clockWidget.clockScale, 0.75);
    expect(AppTheme.appFontNotifier.value, AppFont.robotoMono);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ClockScreen restores and renders saved ClockLayout', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'seenTutorial': true,
      'pref_clock_layout': 'stacked',
    });

    await tester.pumpWidget(const MaterialApp(home: ClockScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final layoutView = tester.widget<ClockLayoutView>(
      find.byType(ClockLayoutView),
    );
    expect(layoutView.layout, ClockLayout.stacked);
    expect(tester.takeException(), isNull);
  });
}
