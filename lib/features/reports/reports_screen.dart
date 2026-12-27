// Port of legacy-rn/src/app/(tabs)/reports.tsx: the Reports Center. One
// dataset per filter selection; every tab derives from it.
//
// Deep links: /reports?tab=expense&category=Fuel&vehicle=3. `tab` and
// `vehicle` live in the URL (legacy `router.setParams`); an unknown tab falls
// back to General. `category`, `fuelType` and `serviceType` narrow a donut,
// presentation only.
//
// Deliberate changes from legacy, recorded in the tracker: report keys used
// as labels (`reports.slices.*`) are translated for display, and the empty
// state drops `reports.empty.hint`, a key no locale defines (legacy showed it
// raw).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../data/activity/dashboard.dart';
import '../../data/vehicles/vehicles.dart';
import '../../domain/reports/budget.dart';
import '../../domain/reports/dataset.dart';
import '../../domain/reports/expense.dart';
import '../../domain/reports/general.dart';
import '../../domain/reports/income.dart';
import '../../domain/reports/reading.dart';
import '../../domain/reports/refueling.dart';
import '../../domain/reports/route.dart';
import '../../domain/reports/schedules.dart';
import '../../domain/reports/service.dart';
import '../../domain/reports/types.dart';
import '../../domain/reports/vehicle_comparison.dart';
import '../../core/dates.dart';
import '../../core/utils/device_media.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../l10n/report_strings.dart';
import '../../shared/focus_task.dart';
import '../../shared/share_report_pdf.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/main_tabs_header.dart';
import '../../shared/widgets/tw.dart';
import 'pdf_document.dart';
import '../../shared/widgets/vehicle_selector_header.dart';
import 'ui/period_selector.dart';
import 'ui/report_parts.dart';
import 'ui/reports_tab_bar.dart';
import 'ui/reveal.dart';
import 'ui/summary_grid.dart';

const _builders = <ReportTab, ReportResult Function(ReportDataset)>{
  ReportTab.general: buildGeneralReport,
  ReportTab.refueling: buildRefuelingReport,
  ReportTab.expense: buildExpenseReport,
  ReportTab.income: buildIncomeReport,
  ReportTab.service: buildServiceReport,
  ReportTab.route: buildRouteReport,
  ReportTab.reading: buildReadingReport,
  ReportTab.maintenance: buildScheduleReport,
};

/// Which deep-link parameter narrows which donut.
const donutFilterParams = {
  'expenseByCategory': 'category',
  'topExpenseCategories': 'category',
  'incomeByCategory': 'category',
  'fuelTypeDistribution': 'fuelType',
  'costByServiceType': 'serviceType',
  'serviceKindSplit': 'serviceType',
};

String? donutFilterFor(String chartKey, Map<String, String> params) {
  final which = donutFilterParams[chartKey];
  final value = which == null ? null : params[which];
  return value == null || value.trim().isEmpty ? null : value;
}

/// Rows the reports count, for the period summary line.
int countEntries(ReportDataset d) =>
    d.fuelLogs.length +
    d.expenses.length +
    d.services.length +
    d.incomes.length +
    d.routes.length +
    d.readings.length;

/// Labels that are report keys (`reports.slices.preventive`) are shown
/// translated; names and months pass through.
ChartSpec translateChartLabels(AppLocalizations l, ChartSpec chart) {
  String tr(String label) =>
      label.startsWith('reports.') ? reportString(l, label) : label;
  return switch (chart) {
    DonutChartSpec(:final slices) => DonutChartSpec(chart.key, [
      for (final s in slices) (label: tr(s.label), value: s.value),
    ]),
    BarChartSpec(:final series) => BarChartSpec(chart.key, [
      for (final s in series)
        ChartSeries(
          nameKey: s.nameKey,
          points: [
            for (final p in s.points) (label: tr(p.label), value: p.value),
          ],
        ),
    ]),
    LineChartSpec() => chart,
  };
}

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key, this.params = const {}});

  /// The route's query parameters.
  final Map<String, String> params;

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with FocusTask<ReportsScreen>, SingleTickerProviderStateMixin {
  var _range = RangeKey.currentYear;
  var _customStart = oneYearAgoIso();
  var _customEnd = isoDate(DateTime.now());
  ReportDataset? _dataset;
  List<Vehicle> _vehicles = const [];

  /// Legacy `pdfState`: null is idle, true is busy, false is failed.
  bool? _pdf;
  var _sharing = false;
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _progress = CurvedAnimation(
    parent: _entrance,
    curve: Curves.easeOutCubic,
  );

  @override
  String get focusPath => '/reports';

  ReportTab get _tab =>
      ReportTab.values
          .where((t) => t.name == widget.params['tab'])
          .firstOrNull ??
      ReportTab.general;

  VehicleScope get _scope {
    final id = int.tryParse(widget.params['vehicle'] ?? '');
    return id != null && id > 0
        ? VehicleScope.vehicle(id)
        : const VehicleScope.all();
  }

  @override
  void didUpdateWidget(ReportsScreen old) {
    super.didUpdateWidget(old);
    final was = old.params['vehicle'], now = widget.params['vehicle'];
    if (int.tryParse(was ?? '') != int.tryParse(now ?? '')) {
      unawaited(refresh());
    } else if (old.params['tab'] != widget.params['tab']) {
      _replay();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    setState(() => _dataset = null);
    final db = ref.read(databaseProvider);
    final fleet = await VehicleRepository(db).all();
    if (!isCurrent()) return;
    final next = await loadReportDataset(
      db,
      ReportFilter(
        range: _range,
        customStart: _customStart,
        customEnd: _customEnd,
        scope: _scope,
      ),
      cachedVehicles: fleet,
    );
    if (!isCurrent()) return;
    setState(() {
      _dataset = next;
      _vehicles = fleet;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _replay());
  }

  /// Legacy replays the entrance whenever a result appears or the tab
  /// changes.
  void _replay() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward(from: 0);
    }
  }

  /// Legacy `router.setParams`: same route, new query, no history entry.
  void _setParam(String key, String value) {
    final next = {...widget.params, key: value};
    context.go(Uri(path: '/reports', queryParameters: next).toString());
  }

  void _setFilter(void Function() change) {
    setState(change);
    unawaited(refresh());
  }

  ReportResult? get _result {
    final d = _dataset;
    if (d == null || loading || failed) return null;
    final report = _builders[_tab]!(d);
    return ReportResult(
      widgets: report.widgets,
      charts: [...buildVehicleComparison(d), ...report.charts],
    );
  }

  /// Legacy `shareSummary`: export the computed report with the same donut
  /// filters the screen shows.
  Future<void> _share() async {
    final result = _result, dataset = _dataset;
    if (result == null || dataset == null || loading || _sharing) return;
    _sharing = true;
    setState(() => _pdf = true);
    final l = AppLocalizations.of(context);
    final tab = _tab, scope = _scope;
    final owner = scope.isAll
        ? null
        : _vehicles.where((v) => v.id == scope.vehicleId).firstOrNull;
    final bounds = dataset.bounds;
    try {
      final html = buildReportPdfHtml(
        ReportPdfInput(
          title: '${l.reportsTitle} — ${reportTabLabel(l, tab)}',
          vehicle: owner?.displayName ?? l.reportsFiltersAllVehicles,
          period: bounds == null
              ? l.reportsPeriodAllTime
              : '${bounds.from} – ${bounds.to}',
          entries: l.reportsPeriodEntries(countEntries(dataset)),
          result: ReportResult(
            widgets: result.widgets,
            charts: [
              for (final chart in result.charts)
                _filtered(translateChartLabels(l, chart)),
            ],
          ),
          tab: tab.name,
          rtl: Directionality.of(context) == TextDirection.rtl,
          unit: owner?.odometerUnit.name,
          translate: (key) => reportString(l, key),
          empty: l.reportsEmptyNoData,
          format: ref.read(appFormatProvider),
        ),
      );
      await shareReportPdf(
        ref.read(deviceMediaProvider),
        html,
        'myMovo-${tab.name}-${scope.vehicleId ?? 'all'}-'
        '${isoDate(DateTime.now())}.pdf',
      );
      if (mounted) setState(() => _pdf = null);
    } catch (_) {
      if (mounted) setState(() => _pdf = false);
    } finally {
      _sharing = false;
    }
  }

  ChartSpec _filtered(ChartSpec chart) {
    final filter = donutFilterFor(chart.key, widget.params);
    return chart is DonutChartSpec && filter != null
        ? DonutChartSpec(chart.key, [
            for (final s in chart.slices)
              if (s.label == filter) s,
          ])
        : chart;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final tab = _tab;
    final scope = _scope;
    final result = _result;
    final total = (result?.charts.length ?? 0) + 1;

    final List<Widget> body;
    if (failed) {
      body = [LoadError(onRetry: retry)];
    } else if (loading) {
      body = [
        Padding(
          padding: EdgeInsets.symmetric(vertical: sp(10)),
          child: Text(
            l.commonLoading,
            textAlign: TextAlign.center,
            style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
          ),
        ),
      ];
    } else if (result != null && result.widgets.isNotEmpty) {
      body = [
        Reveal(
          progress: _progress,
          index: 0,
          total: total,
          child: tab == ReportTab.general
              ? SummaryGrid(
                  widgets: result.widgets,
                  tab: tab.name,
                  budgetMonths: budgetMonths(_dataset!, DateTime.now()),
                )
              : KpiRow(widgets: result.widgets, tab: tab.name),
        ),
        for (final (i, chart) in _boardOrder(result.charts).indexed)
          Reveal(
            key: ValueKey('${tab.name}.${chart.key}'),
            progress: _progress,
            index: i + 1,
            total: total,
            child: ChartCard(
              chart: translateChartLabels(l, chart),
              tab: tab.name,
              sliceFilter: chart is DonutChartSpec
                  ? switch (donutFilterFor(chart.key, widget.params)) {
                      final f? when f.startsWith('reports.') => reportString(
                        l,
                        f,
                      ),
                      final f => f,
                    }
                  : null,
            ),
          ),
      ];
    } else {
      body = [
        Padding(
          padding: EdgeInsets.symmetric(vertical: sp(16)),
          child: Text(
            l.reportsEmptyNoData,
            textAlign: TextAlign.center,
            style: tw(TwSize.base, TwWeight.medium, p.foreground),
          ),
        ),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MainTabsHeader(
          title: l.commonTabsReports,
          vehicles: _vehicles,
          selectedId: scope.vehicleId ?? _vehicles.firstOrNull?.id,
          onSelectVehicle: (id) => _setParam('vehicle', '$id'),
          showVehicleSelector: false,
          actions: [
            MainTabsHeaderIcon(
              icon: Ionicons.shareOutline,
              label: l.reportsHeaderShare,
              onTap: () => unawaited(_share()),
            ),
          ],
        ),
        VehicleSelectorHeader(
          vehicles: _vehicles,
          scope: scope,
          onScope: (s) =>
              _setParam('vehicle', s.isAll ? 'all' : '${s.vehicleId}'),
          // App UI design: the dates as a pill beside the vehicle.
          trailing: Align(
            alignment: AlignmentDirectional.centerStart,
            child: PeriodSelector(
              range: _range,
              onRange: (r) => _setFilter(() => _range = r),
              customStart: _customStart,
              onCustomStart: (v) => _setFilter(() => _customStart = v),
              customEnd: _customEnd,
              onCustomEnd: (v) => _setFilter(() => _customEnd = v),
              entryCount: _dataset == null ? 0 : countEntries(_dataset!),
            ),
          ),
        ),
        ReportsTabBar(value: tab, onChange: (t) => _setParam('tab', t.name)),
        SizedBox(height: sp(3)),
        if (_pdf != null)
          Padding(
            padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(2)),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _pdf! ? l.reportsExportPreparing : l.reportsExportFailed,
                style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
              ),
            ),
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(32)),
            children: [
              for (final (i, w) in body.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : sp(4)),
                  child: w,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// App UI design: a tab leads with its breakdown and its months; the
/// comparisons and trends follow. Order is otherwise kept.
List<ChartSpec> _boardOrder(List<ChartSpec> charts) {
  int rank(ChartSpec c) => c is DonutChartSpec
      ? 0
      : c is BarChartSpec && c.key.startsWith('monthly')
      ? 1
      : 2;
  final indexed = charts.indexed.toList()
    ..sort((a, b) {
      final r = rank(a.$2) - rank(b.$2);
      return r != 0 ? r : a.$1 - b.$1;
    });
  return [for (final e in indexed) e.$2];
}
