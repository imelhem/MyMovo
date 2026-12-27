// The legacy charts had no tests; these pin the ported geometry and text.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/app/theme.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/l10n/gen/app_localizations.dart';
import 'package:mymovo/shared/charts/bar_chart.dart';
import 'package:mymovo/shared/charts/donut_chart.dart';
import 'package:mymovo/shared/charts/line_chart.dart';

Future<void> pumpChart(WidgetTester tester, Widget chart) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      initialSettingsProvider.overrideWithValue(AppSettings.defaults),
      startupLanguageProvider.overrideWithValue('en'),
    ],
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SizedBox(width: 360, child: chart)),
    ),
  ),
);

void main() {
  test('bar heights scale to 140 with a 6 / 2 px floor', () {
    expect(BarChart.barHeight(100, 100), 140);
    expect(BarChart.barHeight(1, 1000), 6);
    expect(BarChart.barHeight(0, 100), 2);
  });

  testWidgets('bar chart labels values compactly and hides zeros', (
    tester,
  ) async {
    await pumpChart(
      tester,
      const BarChart(
        data: [(label: '2026-01', value: 8909.6), (label: '2026-02', value: 0)],
        compareData: [
          (label: '2026-01', value: 300),
          (label: '2026-02', value: 0),
        ],
      ),
    );
    expect(find.text('8.9k'), findsOneWidget);
    expect(find.text('300'), findsOneWidget);
    // Month buckets read as their initial (App UI design).
    expect(find.text('F'), findsOneWidget);
  });

  testWidgets('donut shows the compact total and whole percentages', (
    tester,
  ) async {
    await pumpChart(
      tester,
      const DonutChart(
        data: [
          (label: 'Shell', value: 146.5, color: Color(0xFFFF0000)),
          (label: 'BP', value: 84, color: Color(0xFF0000FF)),
        ],
      ),
    );
    expect(find.text('230.5'), findsOneWidget);
    expect(find.text('230.5 expenses'), findsOneWidget);
    expect(find.text('64%'), findsOneWidget);
    expect(find.text('36%'), findsOneWidget);
  });

  testWidgets('an empty donut renders nothing', (tester) async {
    await pumpChart(tester, const DonutChart(data: []));
    expect(
      find.descendant(
        of: find.byType(DonutChart),
        matching: find.byType(CustomPaint),
      ),
      findsNothing,
    );
  });

  test('line coordinates fill the padded viewBox', () {
    final c = lineChartCoords([(x: 0, y: 10), (x: 5, y: 20), (x: 10, y: 15)]);
    expect(c.first, const Offset(12, 138));
    expect(c[1], const Offset(160, 12));
    expect(c.last, const Offset(308, 75));
    expect(lineChartCoords([(x: 3, y: 3)]).single, const Offset(12, 138));
  });

  testWidgets('line chart captions and touch tooltip', (tester) async {
    await pumpChart(
      tester,
      const LineChart(
        points: [(x: 0, y: 8.5), (x: 31, y: 9.25)],
        xAxisLabels: (first: 'Jan', last: 'Feb'),
      ),
    );
    expect(find.text('8.5'), findsOneWidget);
    expect(find.text('9.3 L/100'), findsOneWidget);
    expect(find.text('Jan'), findsOneWidget);
    final gesture = await tester.startGesture(
      tester.getTopLeft(find.byType(LineChart)) + const Offset(350, 40),
    );
    await tester.pump();
    expect(find.text('31.0'), findsOneWidget);
    await gesture.up();
    await tester.pump();
    expect(find.text('31.0'), findsNothing);
  });
}
