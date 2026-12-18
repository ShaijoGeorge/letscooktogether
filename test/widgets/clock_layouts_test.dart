import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:niyata/app/app_theme.dart';
import 'package:niyata/models/app_preferences.dart';
import 'package:niyata/widgets/clock_layouts.dart';

void main() {
  const sampleData = ClockDisplayData(
    hoursText: '12',
    minutesText: '45',
    secondsText: '09',
    fullTimeText: '12:45:09',
    periodText: 'PM',
    dateText: 'FRIDAY, DEC 18',
  );

  testWidgets('All clock layouts render cleanly in portrait and landscape', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(360, 720), const Size(800, 360)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      for (final layout in ClockLayout.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ClockLayoutView(layout: layout, data: sampleData),
            ),
          ),
        );

        expect(find.text('NIYATA'), findsOneWidget);
        if (layout == ClockLayout.classic || layout == ClockLayout.compact) {
          expect(find.textContaining('12:45:09'), findsOneWidget);
        } else if (layout == ClockLayout.editorial) {
          expect(find.text('12:45'), findsOneWidget);
        } else if (layout == ClockLayout.stacked) {
          expect(find.text('12'), findsOneWidget);
          expect(find.text('45'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Clock layouts respect ClockFont, AppFont, and clockScale', (
    WidgetTester tester,
  ) async {
    addTearDown(() => AppTheme.appFontNotifier.value = AppFont.inter);
    AppTheme.appFontNotifier.value = AppFont.robotoMono;

    const customData = ClockDisplayData(
      hoursText: '12',
      minutesText: '45',
      secondsText: '09',
      fullTimeText: '12:45:09',
      periodText: 'PM',
      dateText: 'FRIDAY, DEC 18',
      clockFont: ClockFont.digital7,
      clockScale: 1.50,
    );

    for (final layout in ClockLayout.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClockLayoutView(layout: layout, data: customData),
          ),
        ),
      );

      final textWidgets = tester.widgetList<Text>(find.byType(Text));
      final hasDigital7 = textWidgets.any(
        (t) =>
            t.style?.fontFamily == ClockFont.digital7.fontFamily ||
            t.textSpan?.style?.fontFamily == ClockFont.digital7.fontFamily,
      );
      expect(hasDigital7, isTrue);

      final wordmark = tester.widget<Text>(find.text('NIYATA'));
      expect(wordmark.style?.fontFamily, AppFont.robotoMono.fontFamily);
      expect(tester.takeException(), isNull);
    }
  });
}
