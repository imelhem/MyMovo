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
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l.maintenanceFleetTitle,
                            style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                          ),
                        ),
                        Text(
                          l.maintenanceFleetSubtitle,
                          style: tw(
                            TwSize.xs,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Pressed(
                    opacity: 0.7,
                    semanticLabel: l.commonBack,
                    onTap: () => context.canPop()
                        ? context.popOrHome()
                        : context.go('/settings'),
                    child: Padding(
                      // hitSlop 8
                      padding: const EdgeInsets.all(8),
                      child: Container(
                        width: sp(10),
                        height: sp(10),
                        decoration: BoxDecoration(
                          color: p.backgroundElevated,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
                          size: 22,
                          color: p.foreground,
                        ),
                      ),
                    ),
                  ),
                  Pressed(
                    opacity: 0.8,
                    semanticLabel: l.maintenanceFleetReport,
                    onTap: () => context.openLegacy('/reports?tab=general'),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(3),
                        vertical: sp(2),
                      ),
                      decoration: BoxDecoration(
                        color: p.backgroundElevated,
                        border: Border.all(color: p.border),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: ExcludeSemantics(
                        child: Text(
                          l.maintenanceFleetReport,
                          style: tw(TwSize.sm, TwWeight.semibold, p.foreground),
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
    Widget card({required Widget child, double radius = radius2xl}) =>
        Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: child,
        );
    Widget stat(String caption, String value, Color color, String hint) =>
        Expanded(
          child: card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caption.toUpperCase(),
                  style: tw(
                    TwSize.xs,
                    TwWeight.medium,
                    p.foregroundMuted,
                    wider: true,
                  ),
                ),
                SizedBox(height: sp(1)),
                Text(
                  value,
                  style: tw(TwSize.lg, TwWeight.semibold, color, mono: true),
                ),
                Text(
                  hint,
                  style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
        );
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
                totals.net >= 0 ? p.live : p.danger,
                l.maintenanceFleetIncomeVsSpend,
              ),
              stat(
                l.maintenanceFleetOpenReminders,
                '${totals.openReminders}',
                p.brand,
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
        else
          for (final row in summary.rows)
            Padding(
              padding: EdgeInsets.only(bottom: sp(4)),
              child: _vehicleCard(p, l, row),
            ),
        if (summary.driverRollup.isNotEmpty)
          card(
            radius: radius3xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(3),
              children: [
                Text(
                  l.maintenanceFleetDriverRollup,
                  style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                ),
                for (final entry in summary.driverRollup)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(3),
                      vertical: sp(2),
                    ),
                    decoration: BoxDecoration(
                      color: p.background,
                      borderRadius: BorderRadius.circular(radiusXl),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.name,
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foreground,
                            ),
                          ),
                        ),
                        Row(
                          spacing: sp(3),
                          children: [
                            Text(
                              l.maintenanceFleetVehicles(entry.vehicles),
                              style: tw(
                                TwSize.xs,
                                TwWeight.regular,
                                p.foregroundMuted,
                                mono: true,
                              ),
                            ),
                            Text(
                              f.money(entry.periodIncome),
                              style: tw(
                                TwSize.xs,
                                TwWeight.regular,
                                p.live,
                                mono: true,
                              ),
                            ),
                            Text(
                              f.money(entry.periodSpend),
                              style: tw(
                                TwSize.xs,
                                TwWeight.regular,
                                p.brand,
                                mono: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _vehicleCard(AppPalette p, AppLocalizations l, FleetRow row) {
    final f = ref.watch(appFormatProvider);
    final net = row.periodIncome - row.periodSpend;
    final icon = row.odometerUnit == OdometerUnit.hours
        ? Ionicons.time
        : row.vehicleType == 'Boat'
        ? Ionicons.boat
        : row.vehicleType == 'Airplane'
        ? Ionicons.airplane
        : Ionicons.carSport;
    final driver = row.driverNames.isNotEmpty
        ? row.driverNames.join(' · ')
        : row.driverName ?? l.maintenanceFleetUnassigned;
    Widget metric(String caption, String value, Color color) => Expanded(
      child: Container(
        padding: EdgeInsets.all(sp(2)),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              caption,
              style: tw(TwSize.px11, TwWeight.regular, p.foregroundMuted),
            ),
            Text(
              value,
              style: tw(TwSize.sm, TwWeight.regular, color, mono: true),
            ),
          ],
        ),
      ),
    );
    Widget pill(Widget child, Color color) => Container(
      padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(0.5)),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: child,
    );
    return Pressed(
      opacity: 0.8,
      onTap: () => context.openLegacy('/vehicle/${row.vehicleId}'),
      child: Container(
        padding: EdgeInsets.all(sp(4)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius3xl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(3),
          children: [
            Row(
              spacing: sp(3),
              children: [
                Container(
                  width: sp(10),
                  height: sp(10),
                  decoration: BoxDecoration(
                    color: p.brand.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: p.brand),
                ),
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
                        style: tw(
                          TwSize.xs,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  f.money(net),
                  style: tw(
                    TwSize.lg,
                    TwWeight.semibold,
                    net >= 0 ? p.live : p.danger,
                    mono: true,
                  ),
                ),
              ],
            ),
            Row(
              spacing: sp(3),
              children: [
                metric(
                  l.maintenanceFleetIncome,
                  f.money(row.periodIncome),
                  p.live,
                ),
                metric(
                  l.maintenanceFleetSpend,
                  f.money(row.periodSpend),
                  p.brand,
                ),
                metric(
                  l.maintenanceFleetCostPerUnit(
                    fleetUnitLabel(row.odometerUnit),
                  ),
                  row.costPerUnit > 0 ? f.money(row.costPerUnit) : '—',
                  p.foregroundMuted,
                ),
              ],
            ),
            if (row.openReminders > 0 || row.lastServiceDate != null)
              Wrap(
                spacing: sp(2),
                runSpacing: sp(2),
                children: [
                  if (row.openReminders > 0)
                    pill(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: sp(1),
                        children: [
                          Icon(
                            Ionicons.notifications,
                            size: 12,
                            color: p.brand,
                          ),
                          Text(
                            l.maintenanceFleetRemindersDue(row.openReminders),
                            style: tw(TwSize.xs, TwWeight.regular, p.brand),
                          ),
                        ],
                      ),
                      p.brand.withValues(alpha: 0.15),
                    ),
                  if (row.lastServiceDate case final date?)
                    pill(
                      Text(
                        l.maintenanceFleetLastService(date),
                        style: tw(
                          TwSize.xs,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                      p.backgroundElevated,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
