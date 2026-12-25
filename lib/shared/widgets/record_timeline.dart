// Port of legacy-rn/src/components/record-timeline.tsx: the expandable,
// rail-connected record list with per-kind details and monthly recaps.
// The inline ad slots come with the ads port.
import '../../core/platform/ads/ad_widgets.dart';
import '../../core/platform/ads/config.dart';

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/activity/activity.dart';
import '../../data/activity/monthly_recap.dart';
import '../../data/checklists/checklists.dart';
import '../../data/logs/fuel_logs.dart';
import '../../l10n/gen/app_localizations.dart';
import '../labels.dart';
import 'tw.dart';

typedef ChecklistToggle = Future<void> Function(
  int runId,
  int itemId,
  bool checked,
);

({IconData icon, Color color}) typeMeta(ActivityKind kind, AppPalette p) =>
    switch (kind) {
      ActivityKind.fuel => (icon: Ionicons.water, color: p.brand),
      ActivityKind.expense => (icon: Ionicons.receipt, color: p.teal),
      ActivityKind.service => (icon: Ionicons.construct, color: p.slate),
      ActivityKind.checklist => (icon: Ionicons.checkbox, color: p.teal),
      ActivityKind.reminder => (icon: Ionicons.notifications, color: p.amber),
      ActivityKind.reading => (icon: Ionicons.speedometer, color: p.live),
      ActivityKind.route => (icon: Ionicons.gitBranch, color: p.brand),
      ActivityKind.income => (icon: Ionicons.cash, color: p.live),
    };

String _key(TimelineItem item) => '${item.kind.name}-${item.id}';

String itemTitle(TimelineItem item, AppLocalizations l) => switch (item) {
  FuelItem(:final log) => _or(
    fuelTypeLabel(l, log.fuelType),
    _or(log.station ?? '', l.maintenanceTimelineFuelStop),
  ),
  ExpenseItemRow(:final expense) => _or(
    formatTypeName(l, [
      for (final i in expense.items) seedValueLabel(l, i.category),
    ]),
    seedValueLabel(l, expense.category),
  ),
  ServiceItem(:final service) => _or(
    formatTypeName(l, [
      for (final i in service.items) seedValueLabel(l, i.serviceType),
    ]),
    seedValueLabel(l, service.serviceType),
  ),
  ChecklistItem(:final run) =>
    run.templateName ?? l.maintenanceTimelineChecklist,
  ReminderItem(:final reminder) => reminder.title,
  ReadingItem() => l.maintenanceRecordTypesReading,
  RouteItem(:final route) => _or(
    seedValueLabel(l, route.reason ?? ''),
    _or(
      seedValueLabel(l, route.cargoType ?? ''),
      l.maintenanceRecordTypesRoute,
    ),
  ),
  IncomeItem(:final income) => _or(
    seedValueLabel(l, income.source),
    l.maintenanceRecordTypesIncome,
  ),
};

/// JS `a || b` for strings.
String _or(String a, String b) => a.isEmpty ? b : a;

num? itemOdometer(TimelineItem item) => switch (item) {
  FuelItem(:final log) => log.odometer,
  ExpenseItemRow(:final expense) => expense.odometer,
  ServiceItem(:final service) => service.odometer,
  ReadingItem(:final reading) => reading.odometer,
  RouteItem(:final route) => route.endOdometer ?? route.startOdometer,
  IncomeItem(:final income) => income.odometer,
  ChecklistItem() || ReminderItem() => null,
};

String itemTotal(
  TimelineItem item,
  AppLocalizations l,
  AppFormat f,
  String? unit,
) => switch (item) {
  FuelItem(:final log) => f.money(log.cost),
  ExpenseItemRow(:final expense) => f.money(expense.amount),
  ServiceItem(:final service) => f.money(service.totalCost),
  ReadingItem(:final reading) => f.km(reading.odometer, unit),
  RouteItem(:final route) => f.km(route.distance, unit),
  IncomeItem(:final income) => f.money(income.amount),
  ReminderItem(:final reminder) => activityStatusLabel(l, reminder.status),
  ChecklistItem(:final run) =>
    '${run.items.where((i) => i.checked).length}/${run.items.length}',
};

/// Legacy `computeFuelEfficiency`: L/100km against the previous fill with
/// liters, rounded to 0.1. Ordered by date then id (not time; legacy).
Map<int, double?> computeFuelEfficiency(List<FuelLog> logs) {
  final sorted = [...logs]
    ..sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final map = <int, double?>{};
  FuelLog? prev;
  for (final log in sorted) {
    double? eff;
    if (log.liters > 0) {
      final odo = log.odometer;
      final prevOdo = prev?.odometer;
      if (odo != null && prevOdo != null && odo > prevOdo) {
        eff = jsRound(log.liters * 100 * 10 / (odo - prevOdo)) / 10;
      }
      prev = log;
    }
    map[log.id] = eff;
  }
  return map;
}

class RecordTimeline extends ConsumerStatefulWidget {
  const RecordTimeline({
    super.key,
    required this.items,
    this.recapItems,
    this.showMonthlyRecaps = false,
    this.unit,
    required this.onEdit,
    required this.onDelete,
    required this.onView,
    this.onChecklistToggle,
    this.adPlacement,
  });

  final List<TimelineItem> items;
  final List<TimelineItem>? recapItems;
  final bool showMonthlyRecaps;
  final String? unit;
  final ValueChanged<TimelineItem> onEdit;
  final ValueChanged<TimelineItem> onDelete;
  final ValueChanged<TimelineItem> onView;
  final ChecklistToggle? onChecklistToggle;

  /// Legacy `adPlacement`: this list's place in the whole feed. An in-feed
  /// banner follows every fifth record, never after the last.
  final ({int offset, int total})? adPlacement;

  @override
  ConsumerState<RecordTimeline> createState() => _RecordTimelineState();
}

class _RecordTimelineState extends ConsumerState<RecordTimeline> {
  String? _expanded;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final recaps = widget.showMonthlyRecaps
        ? monthlyRecaps(
            widget.recapItems ?? items,
            todayIso(),
            unit: widget.unit ?? 'km',
          )
        : const <String, MonthlyRecap>{};
    final efficiency = computeFuelEfficiency([
      for (final i in items)
        if (i is FuelItem) i.log,
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, item) in items.indexed) ...[
          if (widget.showMonthlyRecaps &&
              (index == 0 ||
                  items[index - 1].date.substring(0, 7) !=
                      item.date.substring(0, 7)))
            if (recaps[item.date.substring(0, 7)] case final recap?)
              _RecapCard(recap: recap, unit: widget.unit),
          _TimelineRow(
            key: ValueKey(_key(item)),
            item: item,
            expanded: _expanded == _key(item),
            connectNext: index < items.length - 1,
            nextExpanded:
                index < items.length - 1 && _expanded == _key(items[index + 1]),
            unit: widget.unit,
            efficiency: item is FuelItem ? efficiency[item.log.id] : null,
            onToggle: () => setState(
              () => _expanded = _expanded == _key(item) ? null : _key(item),
            ),
            onEdit: () => widget.onEdit(item),
            onDelete: () => widget.onDelete(item),
            onView: () => widget.onView(item),
            onChecklistToggle: widget.onChecklistToggle,
          ),
          if (widget.adPlacement case final ad?
              when (ad.offset + index + 1) % 5 == 0 &&
                  ad.offset + index + 1 < ad.total)
            const InlineAdBanner(unitId: logListBannerId),
        ],
      ],
    );
  }
}

class _RecapCard extends ConsumerWidget {
  const _RecapCard({required this.recap, this.unit});

  final MonthlyRecap recap;
  final String? unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final lang = ref.watch(languageProvider).languageCode;
    final month = DateFormat.yMMMM(lang)
        .format(DateTime.parse('${recap.month}-01T12:00:00'));
    final change = recap.change;
    return Container(
      margin: EdgeInsetsDirectional.only(start: sp(12), bottom: sp(4)),
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(2),
        children: [
          Text(
            month.toUpperCase(),
            style: tw(
              TwSize.xs,
              TwWeight.semibold,
              p.foregroundMuted,
              wider: true,
            ),
          ),
          Text(
            [
              f.money(recap.spend),
              if (recap.distance != null) f.km(recap.distance!, unit),
              if (recap.efficiency != null) f.efficiency(recap.efficiency!),
            ].join(' · '),
            style: tw(TwSize.sm, TwWeight.medium, p.foreground, mono: true),
          ),
          Text(
            l.maintenanceMonthlyRecapSummary,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
          if (recap.income > 0)
            Text(
              l.maintenanceMonthlyRecapIncome(f.money(recap.income)),
              style: tw(TwSize.xs, TwWeight.regular, p.foreground, mono: true),
            ),
          if (change != null)
            Text(
              change.abs() < 0.05
                  ? l.maintenanceMonthlyRecapSame
                  : change < 0
                  ? l.maintenanceMonthlyRecapBetter(
                      change.abs().toStringAsFixed(1),
                    )
                  : l.maintenanceMonthlyRecapWorse(
                      change.abs().toStringAsFixed(1),
                    ),
              style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends ConsumerWidget {
  const _TimelineRow({
    super.key,
    required this.item,
    required this.expanded,
    required this.connectNext,
    required this.nextExpanded,
    required this.unit,
    required this.efficiency,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onView,
    required this.onChecklistToggle,
  });

  final TimelineItem item;
  final bool expanded;
  final bool connectNext;
  final bool nextExpanded;
  final String? unit;
  final double? efficiency;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onView;
  final ChecklistToggle? onChecklistToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final meta = typeMeta(item.kind, p);
    final odometer = itemOdometer(item);
    // h-10 w-10 open, h-9 w-9 closed; the rail's numbers are inline px.
    final bubble = expanded ? sp(10) : sp(9);

    return Stack(
      children: [
        if (connectNext)
          PositionedDirectional(
            start: 18,
            top: expanded ? 40 : 44,
            bottom: nextExpanded ? 0 : -8,
            width: 12,
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _RailPainter(
                  fill: p.backgroundElevated,
                  edge: p.foregroundMuted.withValues(alpha: 0.4),
                  dash: p.foregroundMuted,
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: sp(12),
              child: Padding(
                padding: EdgeInsets.only(top: expanded ? 0 : sp(2)),
                child: Center(
                  child: Container(
                    width: bubble,
                    height: bubble,
                    decoration: BoxDecoration(
                      color: meta.color.withAlpha(0x1F),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: expanded
                            ? meta.color
                            : meta.color.withAlpha(0x44),
                        width: expanded ? 2 : 1,
                      ),
                    ),
                    child: Icon(meta.icon, size: 16, color: meta.color),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: sp(3)),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: p.card,
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(radius2xl),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        expanded: expanded,
                        child: Pressed(
                          opacity: 0.8,
                          onTap: onToggle,
                          child: Padding(
                            padding: EdgeInsets.all(sp(4)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: sp(0.5),
                                    children: [
                                      Text(
                                        recordTypeLabel(
                                          l,
                                          item.kind,
                                        ).toUpperCase(),
                                        style: tw(
                                          TwSize.px10,
                                          TwWeight.semibold,
                                          meta.color,
                                          wider: true,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              itemTitle(item, l),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: tw(
                                                TwSize.base,
                                                TwWeight.semibold,
                                                p.foreground,
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: sp(2)),
                                          Text(
                                            itemTotal(item, l, f, unit),
                                            style: tw(
                                              TwSize.base,
                                              TwWeight.semibold,
                                              p.foreground,
                                              mono: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        ltrIsolate(
                                          '${item.date}${odometer != null ? ' · ${f.km(odometer, unit)}' : ''}',
                                        ),
                                        style: tw(
                                          TwSize.xs,
                                          TwWeight.regular,
                                          p.foregroundMuted,
                                          mono: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: sp(3)),
                                AnimatedRotation(
                                  turns: expanded ? (rtl ? -0.25 : 0.25) : 0,
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOutBack,
                                  child: Icon(
                                    rtl
                                        ? Ionicons.chevronBack
                                        : Ionicons.chevronForward,
                                    size: 20,
                                    color: p.foregroundMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                        child: expanded
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: p.border),
                                  ),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    sp(4),
                                    sp(1),
                                    sp(4),
                                    sp(4),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ..._details(context, l, f),
                                      _Actions(
                                        onView: onView,
                                        onEdit: onEdit,
                                        onDelete: onDelete,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _details(BuildContext context, AppLocalizations l, AppFormat f) {
    final p = context.palette;
    Widget row(String label, String value) =>
        DetailRow(label: label, value: value);
    Widget muted(String text) => Padding(
      padding: EdgeInsets.only(top: sp(1)),
      child: Text(
        text,
        style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
      ),
    );
    switch (item) {
      case FuelItem(:final log) when log.fuelType == 'Electric':
        return [
          row(l.maintenanceCardType, l.maintenanceCardElectricCharge),
          if (log.chargingType case final type?)
            row(l.maintenanceFuelFormChargingType, switch (type) {
              ChargingType.slow => l.maintenanceFuelFormChargingSlow,
              ChargingType.fast => l.maintenanceFuelFormChargingFast,
              ChargingType.rapid => l.maintenanceFuelFormChargingRapid,
              ChargingType.ultraRapid => l.maintenanceFuelFormChargingUltra,
            }),
          if (log.chargingLocation case final loc?)
            row(
              l.maintenanceFuelFormChargingLocation,
              loc == ChargingLocation.home
                  ? l.maintenanceLogViewLocationHome
                  : l.maintenanceLogViewLocationPublic,
            ),
          if (log.chargingKwh case final kwh?)
            row(l.maintenanceLogViewEnergy, '${kwh.toStringAsFixed(2)} kWh'),
          if (log.chargingSpeedKw case final kw?)
            row(l.maintenanceLogViewSpeed, '${kw.toStringAsFixed(1)} kW'),
          if (log.chargingDurationMin case final min?)
            row(l.maintenanceLogViewDuration, '${jsNumberString(min)} min'),
          if (log.chargingCostPerKwh case final c?)
            row(l.maintenanceLogViewCostPerKwh, f.money(c)),
          if ((log.chargingStation ?? '').isNotEmpty)
            row(l.maintenanceLogViewChargingStation, log.chargingStation!),
          if ((log.chargingNetwork ?? '').isNotEmpty)
            row(l.maintenanceFuelFormChargingNetwork, log.chargingNetwork!),
          if (log.batteryCapacityKwh case final b?)
            row(
              l.maintenanceLogViewBatteryCapacity,
              '${b.toStringAsFixed(1)} kWh',
            ),
          row(l.maintenanceLogViewChargingCost, f.money(log.cost)),
        ];
      case FuelItem(:final log):
        return [
          row(
            l.maintenanceCardLitersFilled,
            '${f.convertLiters(log.liters).toStringAsFixed(2)} ${f.fillUnitSuffix}',
          ),
          row(
            l.maintenanceCardPricePerUnit,
            log.pricePerLiter != null
                ? f.price(f.pricePerFillUnit(log.pricePerLiter!))
                : '—',
          ),
          row(l.maintenanceCardTotalCost, f.money(log.cost)),
          row(
            l.maintenanceCardEfficiency,
            efficiency != null ? f.efficiency(efficiency!) : '—',
          ),
        ];
      case ExpenseItemRow(:final expense):
        return [
          row(l.maintenanceCardCategory, seedValueLabel(l, expense.category)),
          row(l.maintenanceCardAmount, f.money(expense.amount)),
          row(
            l.maintenanceCardNote,
            expense.notes ?? expense.description ?? l.maintenanceCardNoNote,
          ),
        ];
      case ServiceItem(:final service):
        return [
          row(l.maintenanceCardCost, f.money(service.totalCost)),
          row(
            l.maintenanceCardOdometer,
            service.odometer != null ? f.km(service.odometer!, unit) : '—',
          ),
          if ((service.description ?? '').isNotEmpty)
            muted(service.description!),
        ];
      case ChecklistItem(:final run):
        return [
          ChecklistDetails(
            run: run,
            onToggle: onChecklistToggle == null
                ? null
                : (itemId, checked) =>
                      onChecklistToggle!(run.id, itemId, checked),
          ),
        ];
      case ReminderItem() || ReadingItem() || IncomeItem() || RouteItem():
        // Place names are not passed on the dashboard (legacy), so origin
        // and destination rows never show here.
        return extraActivityDetailRows(l, f, item, unit);
    }
  }
}

/// Legacy `ExtraActivityDetails`: the detail rows of a reminder, reading,
/// trip or income, with the trip's places and the driver when known.
List<Widget> extraActivityDetailRows(
  AppLocalizations l,
  AppFormat f,
  TimelineItem item,
  String? unit, {
  List<({int id, String name})> places = const [],
  String? driverName,
}) {
  Widget row(String label, String value) =>
      DetailRow(label: label, value: value);
  String? placeName(int? id) =>
      places.where((p) => p.id == id).firstOrNull?.name;
  final rows = switch (item) {
    ReminderItem(:final reminder) => [
      row(l.maintenanceActivityStatus, activityStatusLabel(l, reminder.status)),
      if ((reminder.dueDate ?? '').isNotEmpty)
        row(l.maintenanceActivityDueDate, reminder.dueDate!),
      if (reminder.dueOdometer != null)
        row(l.maintenanceCardOdometer, f.km(reminder.dueOdometer!, unit)),
      if ((reminder.description ?? '').isNotEmpty)
        row(l.maintenanceCardNote, reminder.description!),
    ],
    ReadingItem(:final reading) => [
      row(l.maintenanceCardOdometer, f.km(reading.odometer, unit)),
      if ((reading.notes ?? '').isNotEmpty)
        row(l.maintenanceCardNote, reading.notes!),
    ],
    IncomeItem(:final income) => () {
      final note = [
        income.description,
        income.notes,
      ].where((s) => (s ?? '').isNotEmpty).join(' / ');
      return [
        row(l.maintenanceIncomeSource, seedValueLabel(l, income.source)),
        row(l.maintenanceIncomeAmount, f.money(income.amount)),
        if ((income.paymentMethod ?? '').isNotEmpty)
          row(l.maintenanceIncomePaymentMethod, income.paymentMethod!),
        if (note.isNotEmpty) row(l.maintenanceCardNote, note),
      ];
    }(),
    RouteItem(:final route) => [
      row(l.maintenanceActivityDistance, f.km(route.distance, unit)),
      if ((route.startDate ?? '').isNotEmpty)
        row(
          l.maintenanceActivityStart,
          '${route.startDate} ${route.startTime ?? ''}',
        ),
      if ((route.endDate ?? '').isNotEmpty)
        row(
          l.maintenanceActivityEnd,
          '${route.endDate} ${route.endTime ?? ''}',
        ),
      if (placeName(route.originPlaceId) case final name?)
        row(l.maintenanceActivityOrigin, name),
      if (placeName(route.destPlaceId) case final name?)
        row(l.maintenanceActivityDestination, name),
      if ((route.reason ?? '').isNotEmpty)
        row(l.maintenanceRouteFormReason, seedValueLabel(l, route.reason!)),
      if ((route.notes ?? '').isNotEmpty)
        row(l.maintenanceCardNote, route.notes!),
    ],
    _ => <Widget>[],
  };
  return [
    ...rows,
    if ((driverName ?? '').isNotEmpty)
      row(l.maintenanceActivityDriver, driverName!),
  ];
}

/// `label … value`, value end-aligned in up to two lines.
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sp(1)),
      child: Row(
        children: [
          Text(
            label,
            style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
          ),
          SizedBox(width: sp(4)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tw(TwSize.sm, TwWeight.medium, p.foreground, mono: true),
            ),
          ),
        ],
      ),
    );
  }
}

/// The checklist items, tappable when [onToggle] is given; one write at a
/// time, with an inline error on failure.
class ChecklistDetails extends StatefulWidget {
  const ChecklistDetails({super.key, required this.run, this.onToggle});

  final ChecklistRun run;
  final Future<void> Function(int itemId, bool checked)? onToggle;

  @override
  State<ChecklistDetails> createState() => _ChecklistDetailsState();
}

class _ChecklistDetailsState extends State<ChecklistDetails> {
  var _busy = false;
  var _failed = false;

  Future<void> _toggle(int itemId, bool checked) async {
    if (widget.onToggle == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.onToggle!(itemId, checked);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final enabled = widget.onToggle != null && !_busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in widget.run.items)
          Semantics(
            checked: item.checked,
            enabled: enabled,
            label: item.label,
            excludeSemantics: true,
            child: Pressed(
              button: false,
              onTap: enabled ? () => _toggle(item.id, !item.checked) : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: sp(11)),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: sp(2)),
                  child: Row(
                    children: [
                      Icon(
                        item.checked
                            ? Ionicons.checkmarkCircle
                            : Ionicons.ellipseOutline,
                        size: 18,
                        color: item.checked ? p.teal : p.foregroundMuted,
                      ),
                      SizedBox(width: sp(2)),
                      Expanded(
                        child: Text(
                          item.label,
                          style: tw(
                            TwSize.sm,
                            TwWeight.regular,
                            item.checked ? p.foregroundMuted : p.foreground,
                            decoration: item.checked
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(
              l.commonListSelectSaveFailed,
              style: tw(TwSize.xs, TwWeight.regular, p.danger),
            ),
          ),
        if ((widget.run.notes ?? '').isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: sp(1)),
            child: Text(
              widget.run.notes!,
              style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
            ),
          ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget pill(
      String label,
      IconData icon,
      Color fg,
      Color bg,
      Color border,
      VoidCallback onTap,
    ) => Expanded(
      child: Pressed(
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: sp(2.5)),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(999),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: fg),
                SizedBox(width: sp(1.5)),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.sm, TwWeight.semibold, fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Container(
      margin: EdgeInsets.only(top: sp(3)),
      padding: EdgeInsets.only(top: sp(3)),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Row(
        spacing: sp(2),
        children: [
          pill(
            l.commonView,
            Ionicons.eyeOutline,
            p.brand,
            p.brand.withValues(alpha: 0.1),
            p.brand.withValues(alpha: 0.4),
            onView,
          ),
          pill(
            l.commonEdit,
            Ionicons.createOutline,
            p.foreground,
            p.backgroundElevated,
            p.border,
            onEdit,
          ),
          pill(
            l.commonDelete,
            Ionicons.trashOutline,
            p.danger,
            p.danger.withValues(alpha: 0.1),
            p.danger.withValues(alpha: 0.3),
            onDelete,
          ),
        ],
      ),
    );
  }
}

/// The dashed connector between record bubbles: an elevated 12px strip
/// with 40%-muted side edges and a 2px 6/5 dash down the middle.
class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.fill,
    required this.edge,
    required this.dash,
  });

  final Color fill;
  final Color edge;
  final Color dash;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fill);
    final edgePaint = Paint()
      ..color = edge
      ..strokeWidth = 1;
    canvas
      ..drawLine(const Offset(0.5, 0), Offset(0.5, size.height), edgePaint)
      ..drawLine(
        Offset(size.width - 0.5, 0),
        Offset(size.width - 0.5, size.height),
        edgePaint,
      );
    final dashPaint = Paint()
      ..color = dash
      ..strokeWidth = 2;
    // The SVG line sits at x=5 inside the 1px left border.
    final x = math.min(6.0, size.width / 2);
    for (var y = 0.0; y < size.height; y += 11) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, math.min(y + 6, size.height)),
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.fill != fill || old.edge != edge || old.dash != dash;
}
