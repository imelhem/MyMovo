// Port of legacy-rn/src/app/fleet.tsx: every vehicle's month at a glance.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/fleet/fleet.dart';
import '../../data/vehicles/vehicles.dart' show OdometerUnit;
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/tw.dart';

String monthStartIso([DateTime? now]) {
  final d = now ?? DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-01';
}

class FleetScreen extends ConsumerStatefulWidget {
  const FleetScreen({super.key});

  @override
  ConsumerState<FleetScreen> createState() => _FleetState();
}

class _FleetState extends ConsumerState<FleetScreen>
    with FocusTask<FleetScreen> {
  FleetSummary? _summary;

  @override
  String get focusPath => '/fleet';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final next = await FleetRepository(ref.read(databaseProvider))
        .summary(monthStartIso());
    if (isCurrent()) setState(() => _summary = next);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final summary = _summary;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
              child: Row(
                spacing: sp(3),
                children: [
                  Pressed(
                    opacity: 0.7,
                    semanticLabel: l.commonBack,
                    onTap: () => context.canPop()
                        ? context.popOrHome()
                        : context.go('/settings'),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
                        size: 22,
                        color: p.foreground,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l.maintenanceFleetTitle,
                            style: tw(
                              TwSize.x2l,
                              TwWeight.bold,
                              p.foreground,
                            ).copyWith(fontSize: 28),
                          ),
                        ),
                        Text(
                          l.maintenanceFleetSubtitle,
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                      ],
                    ),
                  ),
                  Pressed(
                    opacity: 0.8,
                    semanticLabel: l.maintenanceFleetReport,
                    onTap: () => context.openLegacy('/reports?tab=general'),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(horizontal: sp(5)),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ExcludeSemantics(
                        child: Text(
                          l.maintenanceFleetReport,
                          style: tw(TwSize.base, TwWeight.semibold, p.brand),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: summary == null
                  ? Center(child: CircularProgressIndicator(color: p.brand))
                  : _body(p, l, summary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppPalette p, AppLocalizations l, FleetSummary summary) {
    final f = ref.watch(appFormatProvider);
    final totals = summary.totals;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    Widget card({required Widget child, EdgeInsets? padding}) => Container(
      clipBehavior: Clip.antiAlias,
      padding: padding ?? EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
    Widget heading(String text) => Padding(
      padding: EdgeInsets.only(top: sp(2), bottom: sp(3)),
      child: Semantics(
        header: true,
        child: Text(text, style: tw(TwSize.xl, TwWeight.bold, p.foreground)),
      ),
    );
    Widget hairline() => Container(height: 1, color: p.background);
    Widget tile(IconData icon) => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: p.brand),
    );
    Widget stat(String caption, String value, String hint) => Expanded(
      child: card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: sp(1),
          children: [
            Text(
              caption,
              style: tw(TwSize.base, TwWeight.medium, p.foreground),
            ),
            Text(
              value,
              style: tw(
                TwSize.x2l,
                TwWeight.semibold,
                p.foreground,
                mono: true,
              ),
            ),
            Text(hint, style: tw(TwSize.sm, TwWeight.regular, p.foreground)),
          ],
        ),
      ),
    );
    Widget bar(double fraction, Color color) => ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 10,
        color: p.backgroundElevated,
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: color),
        ),
      ),
    );
    final peak = [
      for (final r in summary.rows) ...[r.periodIncome, r.periodSpend],
    ].fold<num>(0, (a, b) => b > a ? b : a);
    Widget legend(Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: sp(2),
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Text(text, style: tw(TwSize.sm, TwWeight.regular, p.foreground)),
      ],
    );
    final ink = p.foreground;
    return ListView(
      padding: EdgeInsets.fromLTRB(sp(4), sp(1), sp(4), sp(16)),
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(3),
            children: [
              stat(
                l.maintenanceFleetMonthNet,
                f.money(totals.net),
                l.maintenanceFleetIncomeVsSpend,
              ),
              stat(
                l.maintenanceFleetOpenReminders,
                '${totals.openReminders}',
                l.maintenanceFleetVehicles(totals.vehicles),
              ),
            ],
          ),
        ),
        SizedBox(height: sp(4)),
        if (summary.rows.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(24)),
            child: Column(
              spacing: sp(2),
              children: [
                Icon(Ionicons.bus, size: 40, color: p.foregroundMuted),
                Text(
                  l.maintenanceFleetEmptyTitle,
                  style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                ),
                Text(
                  l.maintenanceFleetEmptyHint,
                  textAlign: TextAlign.center,
                  style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          )
        else ...[
          // App UI design: each vehicle's income and spend as bars.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.maintenanceFleetWhoEarned,
                  style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                ),
                for (final row in summary.rows)
                  MergeSemantics(
                    child: Padding(
                      padding: EdgeInsets.only(top: sp(4)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: sp(1.5),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  row.name ?? '${row.make} ${row.model}',
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.semibold,
                                    p.foreground,
                                  ),
                                ),
                              ),
                              Text(
                                f.money(row.periodIncome - row.periodSpend),
                                style: tw(
                                  TwSize.base,
                                  TwWeight.regular,
                                  p.foreground,
                                  mono: true,
                                ),
                              ),
                            ],
                          ),
                          Semantics(
                            label:
                                '${l.maintenanceFleetIncome} ${f.money(row.periodIncome)}, '
                                '${l.maintenanceFleetSpend} ${f.money(row.periodSpend)}',
                            child: ExcludeSemantics(
                              child: Column(
                                spacing: sp(1.5),
                                children: [
                                  bar(
                                    peak == 0 ? 0 : row.periodIncome / peak,
                                    p.brand,
                                  ),
                                  bar(
                                    peak == 0 ? 0 : row.periodSpend / peak,
                                    ink,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SizedBox(height: sp(4)),
                ExcludeSemantics(
                  child: Row(
                    spacing: sp(4),
                    children: [
                      legend(p.brand, l.maintenanceFleetIncome),
                      legend(ink, l.maintenanceFleetSpend),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: sp(4)),
          heading(l.maintenanceFleetPerVehicle),
          card(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (n, row) in summary.rows.indexed) ...[
                  if (n > 0) hairline(),
                  _vehicleRow(p, l, row, tile, rtl),
                ],
              ],
            ),
          ),
        ],
        if (summary.driverRollup.isNotEmpty) ...[
          SizedBox(height: sp(4)),
          heading(l.maintenanceDriversTitle),
          card(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (n, entry) in summary.driverRollup.indexed) ...[
                  if (n > 0) hairline(),
                  MergeSemantics(
                    child: Padding(
                      padding: EdgeInsets.all(sp(3)),
                      child: Row(
                        spacing: sp(3),
                        children: [
                          tile(Ionicons.personOutline),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.name,
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.semibold,
                                    p.foreground,
                                  ),
                                ),
                                Text(
                                  l.maintenanceFleetVehicles(entry.vehicles),
                                  style: tw(
                                    TwSize.sm,
                                    TwWeight.regular,
                                    p.foreground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                f.money(entry.periodIncome),
                                style: tw(
                                  TwSize.sm,
                                  TwWeight.regular,
                                  p.live,
                                  mono: true,
                                ),
                              ),
                              Text(
                                f.money(entry.periodSpend),
                                style: tw(
                                  TwSize.sm,
                                  TwWeight.regular,
                                  p.foreground,
                                  mono: true,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _vehicleRow(
    AppPalette p,
    AppLocalizations l,
    FleetRow row,
    Widget Function(IconData) tile,
    bool rtl,
  ) {
    final f = ref.watch(appFormatProvider);
    final icon = row.odometerUnit == OdometerUnit.hours
        ? Ionicons.timeOutline
        : row.vehicleType == 'Boat'
        ? Ionicons.boatOutline
        : row.vehicleType == 'Airplane'
        ? Ionicons.airplaneOutline
        : Ionicons.carSportOutline;
    final driver = row.driverNames.isNotEmpty
        ? row.driverNames.join(' · ')
        : row.driverName ?? l.maintenanceFleetUnassigned;
    final status = [
      if (row.openReminders > 0)
        l.maintenanceFleetRemindersDue(row.openReminders),
      if (row.lastServiceDate case final date?)
        l.maintenanceFleetLastService(date),
    ].join(' · ');
    return Pressed(
      opacity: 0.8,
      onTap: () => context.openLegacy('/vehicle/${row.vehicleId}'),
      child: Padding(
        padding: EdgeInsets.all(sp(3)),
        child: Row(
          spacing: sp(3),
          children: [
            tile(icon),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.name ?? '${row.make} ${row.model}',
                    style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                  ),
                  Text(
                    '$driver · ${f.km(row.odometer, row.odometerUnit.name)}',
                    style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                  ),
                  if (status.isNotEmpty)
                    Text(
                      status,
                      style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  row.costPerUnit > 0 ? f.money(row.costPerUnit) : '—',
                  style: tw(
                    TwSize.base,
                    TwWeight.semibold,
                    p.foreground,
                    mono: true,
                  ),
                ),
                Text(
                  l.maintenanceFleetCostPerUnit(
                    fleetUnitLabel(row.odometerUnit),
                  ),
                  style: tw(TwSize.xs, TwWeight.regular, p.foreground),
                ),
              ],
            ),
            Icon(
              rtl ? Ionicons.chevronBack : Ionicons.chevronForward,
              size: 18,
              color: p.foreground,
            ),
          ],
        ),
      ),
    );
  }
}
