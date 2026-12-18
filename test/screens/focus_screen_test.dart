import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:niyata/models/timer_state.dart';
import 'package:niyata/screens/focus_screen.dart';

void main() {
  testWidgets(
    'FocusScreen renders idle state and triggers start and session switch',
    (WidgetTester tester) async {
      int startPauseTaps = 0;
      TimerSessionType? switchedTo;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FocusScreen(
              timerState: const TimerState(),
              onLifecycleSync: () {},
              onToggleStartPause: () => startPauseTaps++,
              onReset: () {},
              onSwitchSession: (type) => switchedTo = type,
            ),
          ),
        ),
      );

      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('FOCUS'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      expect(startPauseTaps, 1);

      await tester.tap(find.text('FOCUS'));
      expect(switchedTo, TimerSessionType.breakSession);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FocusScreen shows pause and reset controls while running and paused',
    (WidgetTester tester) async {
      int resetTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FocusScreen(
              timerState: const TimerState(
                status: TimerStatus.running,
                remaining: Duration(minutes: 14, seconds: 20),
              ),
              onLifecycleSync: () {},
              onToggleStartPause: () {},
              onReset: () => resetTaps++,
            ),
          ),
        ),
      );

      expect(find.text('14:20'), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.refresh_rounded));
      expect(resetTaps, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FocusScreen(
              timerState: const TimerState(
                status: TimerStatus.paused,
                remaining: Duration(minutes: 14, seconds: 20),
              ),
              onLifecycleSync: () {},
              onToggleStartPause: () {},
              onReset: () => resetTaps++,
            ),
          ),
        ),
      );

      expect(find.text('PAUSED'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FocusScreen shows completion action and reset in finished state',
    (WidgetTester tester) async {
      int startBreakTaps = 0;
      int resetTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FocusScreen(
              timerState: const TimerState(
                status: TimerStatus.finished,
                remaining: Duration.zero,
              ),
              onLifecycleSync: () {},
              onStartBreak: () => startBreakTaps++,
              onReset: () => resetTaps++,
            ),
          ),
        ),
      );

      expect(find.text('DONE'), findsOneWidget);
      expect(find.text('START 5M BREAK'), findsOneWidget);

      await tester.tap(find.text('START 5M BREAK'));
      expect(startBreakTaps, 1);

      await tester.tap(find.byIcon(Icons.refresh_rounded));
      expect(resetTaps, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FocusScreen syncs on lifecycle changes and hides controls when invisible',
    (WidgetTester tester) async {
      int lifecycleSyncCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FocusScreen(
              timerState: const TimerState(status: TimerStatus.running),
              controlsVisible: false,
              onLifecycleSync: () => lifecycleSyncCount++,
              onToggleStartPause: () {},
            ),
          ),
        ),
      );

      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        0.0,
      );
      expect(find.text('NIYATA'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(lifecycleSyncCount, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
