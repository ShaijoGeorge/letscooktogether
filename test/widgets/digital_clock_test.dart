import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:niyata/widgets/digital_clock.dart';

void main() {
  testWidgets('DigitalClock renders display text and optional helper text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DigitalClock(displayText: '10:45:30', helperText: 'PAUSED'),
        ),
      ),
    );

    expect(find.text('10:45:30'), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DigitalClock omits empty helper text and exposes semantic label',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DigitalClock(
              displayText: '25:00',
              helperText: '',
              semanticLabel: 'Focus timer 25 minutes remaining',
            ),
          ),
        ),
      );

      expect(find.text('25:00'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Focus timer 25 minutes remaining')),
        findsOneWidget,
      );
      expect(find.text('NIYATA'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DigitalClock renders subtle NIYATA wordmark when enabled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DigitalClock(displayText: '10:45:30', showWordmark: true),
        ),
      ),
    );

    expect(find.text('NIYATA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DigitalClock scales cleanly at 60% and 150% without overflow in portrait and landscape',
    (WidgetTester tester) async {
      for (final size in [const Size(360, 720), const Size(800, 360)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        for (final scale in [0.60, 1.0, 1.50]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: DigitalClock(
                  displayText: '12:45:09',
                  periodText: 'PM',
                  clockScale: scale,
                ),
              ),
            ),
          );
          expect(find.textContaining('12:45:09'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}
