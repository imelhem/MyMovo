// Port of legacy-rn/src/app/(tabs)/index.tsx: the Garage dashboard.
//
// Not yet here, tracked in docs/migration/TRACKER.md: the search panel and
// its header button, the safety-check popup, the dashboard ad banner, the
// notification resync after load, and role checks (everyone can edit).
import '../../core/platform/ads/ad_widgets.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/notification_sync.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/activity/activity.dart';
import '../../data/activity/dashboard.dart';
import '../../data/activity/record_search.dart';
import '../../data/attention/attention.dart';
import '../../data/checklists/checklists.dart';
import '../../data/schedules/schedule_reminders.dart';
import '../../data/users/users.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/brand_button.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/main_tabs_header.dart';
import '../../shared/widgets/record_timeline.dart';
import '../../shared/widgets/reminder_status_line.dart';
import '../../shared/widgets/safety_check_popup.dart';
import '../../shared/widgets/search_panel.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';

/// How many records "Recent activity" shows (legacy `slice(0, 12)`).
const _feedSize = 12;

class GarageScreen extends ConsumerStatefulWidget {
  const GarageScreen({super.key});

  @override
  ConsumerState<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends ConsumerState<GarageScreen>
    with FocusTask<GarageScreen> {
  List<Vehicle> _vehicles = const [];
  var _vehiclesLoaded = false;
  int? _selectedId;
  var _searchOpen = false;
  var _query = '';
  String _typeFilter = 'all';
  var _range = RangeKey.all;
  var _customStart = oneYearAgoIso();
  var _customEnd = todayIso();
  List<TimelineItem> _items = const [];
  List<AttentionItem> _attention = const [];

  @override
  String get focusPath => '/';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final vehicles = await VehicleRepository(db).all();
    final last = await ref.read(settingsRepositoryProvider).lastVehicleId();
    final id = vehicles.any((v) => v.id == last)
        ? last
        : vehicles.any((v) => v.id == _selectedId)
        ? _selectedId
        : vehicles.firstOrNull?.id;
    if (id != null) await syncScheduleReminders(db, vehicleId: id);
    final items = id == null
        ? const <TimelineItem>[]
        : await ActivityRepository(db).load(id);
    final attention = id == null
        ? const <AttentionItem>[]
        : await loadAttention(db, id);
    if (!isCurrent()) return;
    setState(() {
      _vehicles = vehicles;
      _selectedId = id;
      _vehiclesLoaded = true;
      _items = items;
      _attention = attention;
    });
    refreshReminderNotifications(ref);
    // Legacy SafetyCheckPopup's focus effect (once per app session).
    if (mounted) {
      unawaited(
        maybeShowSafetyCheckPrompt(
          context,
          ref,
          vehicleId: id,
          enabled: !_searchOpen,
        ),
      );
    }
  }

  Future<void> _selectVehicle(int id) async {
    try {
      await ref.read(settingsRepositoryProvider).setLastVehicleId(id);
      setState(() => _selectedId = id);
      await refresh();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).commonLoadFailed)),
      );
    }
  }

  void _toggleSearch() => setState(() {
    if (_searchOpen) {
      _query = '';
      _typeFilter = 'all';
      _range = RangeKey.all;
      _customStart = oneYearAgoIso();
      _customEnd = todayIso();
    }
    _searchOpen = !_searchOpen;
  });

  Future<void> _toggleChecklistItem(int runId, int itemId, bool checked) async {
    await ChecklistRepository(ref.read(databaseProvider))
        .setRunItemChecked(itemId, checked);
    if (!mounted) return;
    setState(() {
      _items = [
        for (final item in _items)
          item is ChecklistItem && item.run.id == runId
              ? ChecklistItem(
                  item.run.withItemChecked(itemId, checked),
                  searchText: item.searchText,
                )
              : item,
      ];
    });
  }

  Future<void> _requestDelete(TimelineItem item) async {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.commonDialogDeleteRecordTitle),
        content: Text(
          l.commonDialogDeleteRecordMessage(recordTypeLabel(l, item.kind)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            style: TextButton.styleFrom(foregroundColor: p.danger),
            child: Text(l.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ActivityRepository(ref.read(databaseProvider)).delete(item);
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    if (failed) return LoadError(onRetry: retry);
    if (loading || !_vehiclesLoaded) {
      return Center(child: CircularProgressIndicator(color: p.brand));
    }
    if (_vehicles.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(bottom: sp(24)),
        child: EmptyScreen(
          title: l.vehiclesFirstVehicleTitle,
          description: l.vehiclesFirstVehicleHint,
          action: BrandButton(
            icon: Ionicons.add,
            label: l.vehiclesFirstVehicleAction,
            onTap: () => context.openLegacy('/vehicle-form'),
          ),
        ),
      );
    }
    return Column(
      children: [
        MainTabsHeader(
          vehicles: _vehicles,
          selectedId: _selectedId,
          onSelectVehicle: _selectVehicle,
          // The vehicle picker is the odometer card below.
          showVehicleSelector: false,
          actions: [
            MainTabsHeaderIcon(
              icon: _searchOpen ? Ionicons.close : Ionicons.search,
              label: _searchOpen
                  ? l.commonSearchCloseSearch
                  : l.commonSearchSearchRecords,
              onTap: _toggleSearch,
              color: _searchOpen ? p.brand : p.foreground,
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(32)),
            children: [..._dashboard(context, l, p)],
          ),
        ),
      ],
    );
  }

  Iterable<Widget> _dashboard(
    BuildContext context,
    AppLocalizations l,
    AppPalette p,
  ) sync* {
    final f = ref.watch(appFormatProvider);
    final vehicle = _vehicles.where((v) => v.id == _selectedId).firstOrNull;
    final unit = vehicle?.odometerUnit.name;
    final now = DateTime.now();
    final monthPrefix = isoDate(now).substring(0, 7);
    final prevMonthPrefix = isoDate(DateTime(now.year, now.month - 1))
        .substring(0, 7);
    num spendIn(String prefix) =>
        activitySpend(_items.where((i) => i.date.startsWith(prefix)));
    final spend = spendIn(monthPrefix);
    final prevSpend = spendIn(prevMonthPrefix);

    final fuelLogs = [
      for (final i in _items)
        if (i is FuelItem) i.log,
    ];
    final hybrid = vehicle?.fuelType?.startsWith('Hybrid') ?? false;
    final plugInHybrid = hybrid && vehicle!.isPluginHybrid;
    final summary = dashboardEfficiency(
      hybrid
          ? [
              for (final log in fuelLogs)
                if (log.chargingKwh == null && log.fuelType != 'Electric') log,
            ]
          : fuelLogs,
      unit: unit ?? 'km',
    );
    final average = summary.average;
    final efficiency = summary.latest?.value;
    final electric = summary.latest?.electric ?? false;
    final worse =
        efficiency != null &&
        average != null &&
        (electric ? efficiency < average : efficiency > average);

    final pendingRuns = [
      for (final i in _items)
        if (i is ChecklistItem && !i.run.isComplete) i.run,
    ];
    final activeRun = pendingRuns.firstOrNull;

    final searching = _query.trim().isNotEmpty;
    final filtering =
        searching || _typeFilter != 'all' || _range != RangeKey.all;
    final bounds = rangeBounds(_range, _customStart.trim(), _customEnd.trim());
    final typeFiltered = [
      for (final item in _items)
        if ((bounds == null ||
                (item.date.compareTo(bounds.from) >= 0 &&
                    item.date.compareTo(bounds.to) <= 0)) &&
            (_typeFilter == 'all' || item.kind.name == _typeFilter))
          item,
    ];
    final labels = recordSearchLabels(l, f);
    final matched = [
      for (final item in typeFiltered)
        if (!searching || matchesTimelineItem(item, _query, labels)) item,
    ];
    final feed = _searchOpen ? matched : matched.take(_feedSize).toList();
    final groups = <({String date, List<TimelineItem> items})>[];
    for (final item in feed) {
      if (groups.isNotEmpty && groups.last.date == item.date) {
        groups.last.items.add(item);
      } else {
        groups.add((date: item.date, items: [item]));
      }
    }

    final counts = attentionCounts(_attention);
    final spendTrend = prevSpend > 0
        ? _Trend(
            percent: (spend - prevSpend) / prevSpend * 100,
            up: spend > prevSpend,
            color: spend > prevSpend ? p.danger : p.live,
            context: l.vehiclesDashboardVsLastMonth,
          )
        : null;
    // Lower liquid consumption is better; more distance per kWh is better.
    final efficiencyTrend = efficiency != null && average != null && average > 0
        ? _Trend(
            percent: (efficiency - average) / average * 100,
            up: efficiency > average,
            color: worse ? p.amber : p.live,
            context: l.vehiclesDashboardVsAvg,
          )
        : null;
    final lang = ref.watch(languageProvider).languageCode;

    // App UI design: the vehicle and its odometer lead the Garage.
    yield VehicleDropdown(
      hero: true,
      vehicles: _vehicles,
      selectedId: _selectedId,
      onSelect: (id, _) => _selectVehicle(id),
    );
    yield SizedBox(height: sp(3.5));

    if (_searchOpen) {
      yield SearchPanel(
        query: _query,
        onQuery: (q) => setState(() => _query = q),
        typeOptions: [
          (key: 'all', label: l.maintenanceReportsFilterAll(_items.length)),
          for (final kind in ActivityKind.values)
            (
              key: kind.name,
              label:
                  '${recordTypeLabel(l, kind)} (${_items.where((i) => i.kind == kind).length})',
            ),
        ],
        typeFilter: _typeFilter,
        onTypeFilter: (key) => setState(() => _typeFilter = key),
        range: _range,
        onRange: (r) => setState(() => _range = r),
        customStart: _customStart,
        onCustomStart: (v) => setState(() => _customStart = v),
        customEnd: _customEnd,
        onCustomEnd: (v) => setState(() => _customEnd = v),
        totalText: l.maintenanceReportsShowing(
          feed.length,
          typeFiltered.length,
        ),
      );
    } else {
      yield* _sections(
        context,
        l,
        p,
        counts: counts,
        spend: spend,
        spendTrend: spendTrend,
        efficiency: efficiency,
        electric: electric,
        hybrid: hybrid,
        plugInHybrid: plugInHybrid,
        unit: unit,
        efficiencyTrend: efficiencyTrend,
        pendingRuns: pendingRuns,
        activeRun: activeRun,
      );
    }

    if (!filtering) yield const InlineAdBanner();

    // Recent activity: records grouped by day.
    yield SizedBox(height: sp(6));
    yield _SectionHead(
      title: filtering
          ? l.vehiclesDashboardResults(feed.length)
          : l.vehiclesDashboardRecentActivity,
      action: _ViewAllLink(
        label: l.vehiclesDashboardViewAll,
        onTap: () => context.openLegacy('/history'),
      ),
    );
    if (feed.isEmpty) {
      yield _NoActivity(
        searching: _searchOpen,
        title: _searchOpen
            ? l.commonSearchNoMatches
            : l.vehiclesDashboardNoActivity,
        hint: _searchOpen
            ? l.maintenanceReportsTryDifferentSearch
            : l.maintenanceReportsLogFirstRecord,
      );
      return;
    }
    final canEdit = ref.watch(sessionProvider).can(UserAction.edit);
    var before = 0;
    for (final (index, group) in groups.indexed) {
      final adOffset = before;
      before += group.items.length;
      final offset = _daysFromToday(group.date);
      final label = offset == 0
          ? l.vehiclesDashboardToday
          : offset == -1
          ? l.vehiclesDashboardYesterday
          : _shortDay(group.date, lang);
      if (index > 0) yield SizedBox(height: sp(4));
      yield Padding(
        padding: EdgeInsets.only(bottom: sp(1)),
        child: Text(
          label,
          style: tw(TwSize.px11, TwWeight.semibold, p.foregroundMuted),
        ),
      );
      yield RecordTimeline(
        items: group.items,
        recapItems: _items,
        showMonthlyRecaps:
            !_searchOpen &&
            !filtering &&
            (index == 0 ||
                groups[index - 1].date.substring(0, 7) !=
                    group.date.substring(0, 7)),
        unit: unit,
        onEdit: (item) => context.openLegacy(item.editLocation),
        onDelete: _requestDelete,
        onView: (item) => context.openLegacy(item.viewLocation),
        onChecklistToggle: canEdit ? _toggleChecklistItem : null,
        adPlacement: (offset: adOffset, total: feed.length),
      );
    }
  }

  Iterable<Widget> _sections(
    BuildContext context,
    AppLocalizations l,
    AppPalette p, {
    required ({int overdue, int soon, int upcoming}) counts,
    required num spend,
    required _Trend? spendTrend,
    required num? efficiency,
    required bool electric,
    required bool hybrid,
    required bool plugInHybrid,
    required String? unit,
    required _Trend? efficiencyTrend,
    required List<ChecklistRun> pendingRuns,
    required ChecklistRun? activeRun,
  }) sync* {
    final f = ref.watch(appFormatProvider);
    // Reminders (App UI design): one status line in place of three
    // counters, most of which read 0.
    yield ReminderStatusLine(
      overdue: counts.overdue,
      soon: counts.soon,
      onTrack: counts.upcoming,
      action: _ViewAllLink(
        label: l.vehiclesDashboardViewAll,
        onTap: () => context.openLegacy('/maintenance/reminders'),
      ),
    );

    // This month: spend and efficiency with trends, plus the reports entry.
    yield SizedBox(height: sp(6));
    yield _SectionHead(
      title: l.maintenanceReportsThisMonth,
      action: _ReportsPill(
        label: l.commonTabsReports,
        onTap: () => context.openLegacy('/reports'),
      ),
    );
    yield _StatRow([
      _StatCard(
        label: l.vehiclesDashboardSpend,
        value: f.money(spend),
        valueColor: p.onAmberFill,
        note: l.vehiclesDashboardThisMonth,
        trend: spendTrend,
        fill: p.amberFill,
      ),
      _StatCard(
        label: hybrid
            ? l.vehiclesDashboardHybridFuel
            : l.vehiclesDashboardEfficiency,
        value: efficiency == null
            ? '—'
            : electric
            ? '${f.number(efficiency, maxFraction: 2)} ${unit == 'mi' ? 'mi' : 'km'}/kWh'
            : f.efficiency(efficiency),
        valueColor: p.teal,
        note: efficiency == null
            ? l.vehiclesDashboardEfficiencyMissing
            : plugInHybrid
            ? l.vehiclesDashboardIncludesElectric
            : l.vehiclesDashboardEfficiencyEstimate,
        trend: efficiencyTrend,
      ),
    ]);

    // Checklist: progress of the newest unfinished run.
    yield SizedBox(height: sp(6));
    yield _SectionHead(
      title: pendingRuns.isNotEmpty
          ? l.vehiclesDashboardChecklists(pendingRuns.length)
          : l.maintenanceChecklistsTitle,
      action: _ViewAllLink(
        label: l.vehiclesDashboardViewAll,
        onTap: () => context.openLegacy('/checklists'),
      ),
    );
    yield activeRun != null
        ? _ActiveChecklistCard(
            run: activeRun,
            onTap: () =>
                context.openLegacy('/checklist-run?runId=${activeRun.id}'),
          )
        : _StartChecklistCard(
            onTap: () => context.openLegacy('/checklist-form'),
          );
  }
}

/// Legacy `daysBetweenToday`: whole local days from today to [iso].
int? _daysFromToday(String iso) {
  final d = DateTime.tryParse('${iso}T00:00:00');
  if (d == null) return null;
  final t = DateTime.parse('${todayIso()}T00:00:00');
  return jsRound(d.difference(t).inMilliseconds / 86400000);
}

/// Legacy `shortDayLabel`: "Dec 3", "3 dic", ...; the raw date if invalid.
String _shortDay(String iso, String lang) {
  final d = DateTime.tryParse('${iso}T00:00:00');
  return d == null ? iso : DateFormat.MMMd(lang).format(d);
}

class _SectionHead extends StatelessWidget {
  const _SectionHead({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: sp(3)),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tw(TwSize.lg, TwWeight.semibold, context.palette.foreground),
          ),
        ),
        if (action != null) ...[SizedBox(width: sp(3)), action!],
      ],
    ),
  );
}

class _ViewAllLink extends StatelessWidget {
  const _ViewAllLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressed(
    semanticLabel: label,
    onTap: onTap,
    // Legacy hitSlop 8 widens only the touch target; layout stays tight.
    child: ExcludeSemantics(
      child: Text(
        label,
        style: tw(TwSize.sm, TwWeight.semibold, context.palette.brand),
      ),
    ),
  );
}

class _ReportsPill extends StatelessWidget {
  const _ReportsPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      semanticLabel: label,
      opacity: 0.8,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(2)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(999),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Ionicons.barChart, size: 14, color: p.foregroundMuted),
              SizedBox(width: sp(1.5)),
              Text(
                label,
                style: tw(TwSize.xs, TwWeight.semibold, p.foregroundMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Trend {
  const _Trend({
    required this.percent,
    required this.up,
    required this.color,
    required this.context,
  });

  final num percent;
  final bool up;
  final Color color;
  final String context;
}

/// Equal-height cards with a 12px gap (RN rows stretch their children).
class _StatRow extends StatelessWidget {
  const _StatRow(this.cards);

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(3),
      children: [for (final c in cards) Expanded(child: c)],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.note,
    this.trend,
    this.fill,
  });

  final String label;
  final String value;
  final Color valueColor;
  final String note;
  final _Trend? trend;

  /// A filled tile (the month's spend on the accent): its text takes
  /// [valueColor] throughout, since muted grey and trend colours would not
  /// read on the fill.
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final base = context.palette;
    final filled = fill != null;
    final t = trend;
    final muted = filled ? valueColor : base.foregroundMuted;
    final p = base;
    return Container(
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: fill ?? p.card,
        border: filled ? null : Border.all(color: p.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tw(TwSize.sm, TwWeight.medium, muted),
          ),
          SizedBox(height: sp(1.5)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tw(TwSize.x2l, TwWeight.semibold, valueColor, mono: true),
          ),
          SizedBox(height: sp(2)),
          if (t != null)
            Row(
              children: [
                Icon(
                  t.up ? Ionicons.arrowUp : Ionicons.arrowDown,
                  size: 12,
                  color: filled ? valueColor : t.color,
                ),
                SizedBox(width: sp(1)),
                Text(
                  '${jsRound(t.percent).abs()}%',
                  style: tw(
                    TwSize.xs,
                    TwWeight.semibold,
                    filled ? valueColor : t.color,
                  ),
                ),
                SizedBox(width: sp(1)),
                Expanded(
                  child: Text(
                    t.context,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.xs, TwWeight.regular, muted),
                  ),
                ),
              ],
            )
          else
            Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tw(TwSize.xs, TwWeight.regular, muted),
            ),
        ],
      ),
    );
  }
}

/// Legacy `Ring`: a bordered circle around its child (no SVG arc).
class _Ring extends StatelessWidget {
  const _Ring({
    required this.size,
    required this.stroke,
    required this.color,
    required this.child,
  });

  final double size;
  final double stroke;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: stroke),
    ),
    child: child,
  );
}

class _ActiveChecklistCard extends StatelessWidget {
  const _ActiveChecklistCard({required this.run, required this.onTap});

  final ChecklistRun run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final done = run.items.where((i) => i.checked).length;
    final total = run.items.length;
    final progress = total > 0 ? done / total : 0.0;
    return Pressed(
      opacity: 0.8,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(sp(4)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _Ring(
                  size: 40,
                  stroke: 4,
                  color: p.brand,
                  child: Icon(Ionicons.checkbox, size: 15, color: p.brand),
                ),
                SizedBox(width: sp(3)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: sp(0.5),
                    children: [
                      Text(
                        run.templateName ?? l.maintenanceTimelineChecklist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(TwSize.px15, TwWeight.semibold, p.foreground),
                      ),
                      Text(
                        l.maintenanceChecklistsRunProgress(done, total),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(
                          TwSize.xs,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: sp(3)),
                Text(
                  '${jsRound(progress * 100)}%',
                  style: tw(TwSize.sm, TwWeight.bold, p.brand),
                ),
              ],
            ),
            SizedBox(height: sp(3)),
            if (total <= 12)
              Row(
                spacing: sp(1.5),
                children: [
                  for (final item in run.items)
                    Expanded(
                      child: Container(
                        height: sp(1.5),
                        decoration: BoxDecoration(
                          color: item.checked ? p.brand : p.backgroundElevated,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                ],
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: sp(1.5),
                  color: p.backgroundElevated,
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: progress < 0.02 ? 0.02 : progress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.brand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StartChecklistCard extends StatelessWidget {
  const _StartChecklistCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Pressed(
      opacity: 0.8,
      onTap: onTap,
      child: CustomPaint(
        foregroundPainter: DashedBorderPainter(p.border),
        child: Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Row(
            children: [
              Container(
                width: sp(11),
                height: sp(11),
                decoration: BoxDecoration(
                  color: p.brand.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Ionicons.checkboxOutline, size: 20, color: p.brand),
              ),
              SizedBox(width: sp(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: sp(0.5),
                  children: [
                    Text(
                      l.vehiclesDashboardStartChecklist,
                      style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                    ),
                    Text(
                      l.vehiclesDashboardChecklistHint,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoActivity extends StatelessWidget {
  const _NoActivity({
    required this.title,
    required this.hint,
    this.searching = false,
  });

  final String title;
  final String hint;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(12)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Column(
        spacing: sp(2),
        children: [
          if (searching)
            const SearchNoMatchesArt()
          else
            Icon(Ionicons.receiptOutline, size: 36, color: p.foregroundMuted),
          Text(
            title,
            textAlign: TextAlign.center,
            style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
          ),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
          ),
        ],
      ),
    );
  }
}
