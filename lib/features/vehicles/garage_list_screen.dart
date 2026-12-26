// Port of legacy-rn/src/app/garage.tsx: the Garage list, where a vehicle is
// viewed, selected (optionally for the picker that opened it), edited or
// deleted.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/garage_selection.dart';
import '../../data/fleet/fleet.dart';
import '../../data/users/users.dart' show UserAction;
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/vehicle_dropdown.dart' show documentRootProvider;
import '../../shared/focus_task.dart';
import '../../shared/hooks/dynamic_type.dart';
import '../../shared/hooks/vehicle_deletion.dart';
import '../../shared/widgets/app_footer.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';
import '../fleet/fleet_screen.dart' show monthStartIso;

class GarageListScreen extends ConsumerStatefulWidget {
  const GarageListScreen({super.key, this.pickerId});

  /// Set when a vehicle picker opened the Garage to choose a vehicle.
  final String? pickerId;

  @override
  ConsumerState<GarageListScreen> createState() => _GarageListState();
}

class _GarageListState extends ConsumerState<GarageListScreen>
    with FocusTask<GarageListScreen> {
  var _vehicles = <Vehicle>[];
  FleetSummary? _summary;
  var _loading = true;
  var _loadFailed = false;
  var _selecting = false;
  late final _deletion = VehicleDeletion(
    db: ref.read(databaseProvider),
    documentRoot: () => ref.read(documentRootProvider).value,
    onDeleted: () async {
      final (list, next) = await _read();
      if (mounted) {
        setState(() {
          _vehicles = list;
          _summary = next;
        });
      }
    },
  );

  @override
  String get focusPath => '/garage';

  @override
  void dispose() {
    _deletion.dispose();
    super.dispose();
  }

  Future<(List<Vehicle>, FleetSummary)> _read() async {
    final db = ref.read(databaseProvider);
    final results = await Future.wait<Object>([
      VehicleRepository(db).all(),
      FleetRepository(db).summary(monthStartIso()),
    ]);
    return (results[0] as List<Vehicle>, results[1] as FleetSummary);
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final (list, next) = await _read();
      if (isCurrent()) {
        setState(() {
          _vehicles = list;
          _summary = next;
        });
      }
    } catch (error) {
      debugPrint('Garage data load failed: $error');
      if (isCurrent()) setState(() => _loadFailed = true);
    } finally {
      if (isCurrent()) setState(() => _loading = false);
    }
  }

  Future<void> _select(Vehicle vehicle) async {
    if (_selecting) return;
    _selecting = true;
    try {
      await ref.read(settingsRepositoryProvider).setLastVehicleId(vehicle.id);
      if (!mounted) return;
      if (resolveGarageSelection(widget.pickerId, vehicle)) {
        context.popOrHome();
      } else {
        context.go('/');
      }
    } finally {
      _selecting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final totals = _summary?.totals;
    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(4)),
                  child: ScreenHeader(
                    title: l.vehiclesDetailGarage,
                    subtitle: l.maintenanceFleetSubtitle,
                    backTo: '/settings',
                    actions: [
                      Pressed(
                        opacity: 0.8,
                        semanticLabel: l.maintenanceFleetReport,
                        onTap: () => context.openLegacy('/reports?tab=general'),
                        child: Padding(
                          // hitSlop 8
                          padding: const EdgeInsets.all(8),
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
                                style: tw(
                                  TwSize.sm,
                                  TwWeight.semibold,
                                  p.foreground,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loadFailed
                      ? _failed(p, l)
                      : _loading || totals == null
                      ? Center(child: CircularProgressIndicator(color: p.brand))
                      : _list(p, l, totals),
                ),
                const AppFooter(),
              ],
            ),
          ),
          VehicleDeletionDialog(deletion: _deletion),
        ],
      ),
    );
  }

  Widget _failed(AppPalette p, AppLocalizations l) => Padding(
    padding: EdgeInsets.symmetric(horizontal: sp(8)),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: sp(4),
      children: [
        Text(
          l.vehiclesGarageLoadFailed,
          textAlign: TextAlign.center,
          style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
        ),
        Pressed(
          onTap: refresh,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: sp(6), vertical: sp(3)),
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Text(
              l.commonRetry,
              style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _addButton(AppPalette p, AppLocalizations l, {required bool icon}) =>
      Pressed(
        opacity: 0.9,
        onTap: () => context.openLegacy('/vehicle-form'),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: icon ? 0 : sp(6),
            vertical: icon ? sp(4) : sp(3.5),
          ),
          decoration: BoxDecoration(
            color: p.brand,
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Row(
            mainAxisSize: icon ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: sp(2),
            children: [
              if (icon)
                const Icon(Ionicons.add, size: 20, color: Color(0xFF12161A)),
              Text(
                l.vehiclesAddCar,
                style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
              ),
            ],
          ),
        ),
      );

  Widget _list(AppPalette p, AppLocalizations l, FleetTotals totals) {
    final f = ref.watch(appFormatProvider);
    final income = totals.periodIncome == 0 ? 1000 : totals.periodIncome;
    final rows = _summary?.rows ?? const <FleetRow>[];
    return ListView(
      padding: EdgeInsets.fromLTRB(sp(4), sp(1), sp(4), sp(24)),
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(3),
            children: [
              KpiCard(
                icon: Ionicons.trendingUp,
                label: l.maintenanceFleetMonthNet,
                value: totals.net,
                target: 0,
                ranges: [
                  -income.abs() * 0.5,
                  0,
                  income.abs() * 2 > 1000 ? income.abs() * 2 : 1000,
                ],
                rangeLabels: [
                  l.maintenanceFleetRangesNetLoss,
                  l.maintenanceFleetRangesNetBreakEven,
                  l.maintenanceFleetRangesNetProfit,
                ],
                targetLabel: l.maintenanceFleetRangesNetBreakEven,
                formatValue: f.money,
              ),
              KpiCard(
                icon: Ionicons.notifications,
                label: l.maintenanceFleetOpenReminders,
                value: totals.openReminders,
                target: 0,
                ranges: const [0, 2, 10],
                rangeLabels: [
                  l.maintenanceFleetRangesRemindersClear,
                  l.maintenanceFleetRangesRemindersDueSoon,
                  l.maintenanceFleetRangesRemindersOverdue,
                ],
                targetLabel: l.maintenanceFleetRangesRemindersClear,
                lowerIsBetter: true,
              ),
            ],
          ),
        ),
        SizedBox(height: sp(4)),
        if (_vehicles.isEmpty)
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
                SizedBox(height: sp(4)),
                _addButton(p, l, icon: false),
              ],
            ),
          )
        else ...[
          for (final row in rows)
            if (_vehicles.where((v) => v.id == row.vehicleId).firstOrNull
                case final vehicle?)
              Padding(
                padding: EdgeInsets.only(bottom: sp(4)),
                child: _GarageVehicleRow(
                  vehicle: vehicle,
                  row: row,
                  onDelete: _deletion.requestDelete,
                  onSelect: (v) => _select(v),
                ),
              ),
          SizedBox(height: sp(4)),
          _addButton(p, l, icon: true),
        ],
      ],
    );
  }
}

class _GarageVehicleRow extends ConsumerWidget {
  const _GarageVehicleRow({
    required this.vehicle,
    required this.row,
    required this.onDelete,
    required this.onSelect,
  });

  final Vehicle vehicle;
  final FleetRow row;
  final void Function(Vehicle) onDelete;
  final void Function(Vehicle) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final session = ref.watch(sessionProvider);
    final net = row.periodIncome - row.periodSpend;
    final unit = fleetUnitLabel(row.odometerUnit);
    double scaled(double base, double max) =>
        scaledFontSize(context, base, max: max);
    final metricLabelSize = scaled(11, 13);
    final metricValueSize = scaled(13, 16);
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
              style: tw(
                TwSize.xs,
                TwWeight.regular,
                p.foregroundMuted,
              ).copyWith(fontSize: metricLabelSize),
            ),
            Text(
              value,
              style: tw(
                TwSize.sm,
                TwWeight.regular,
                color,
                mono: true,
              ).copyWith(fontSize: metricValueSize),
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
    final actions = [
      (
        key: 'view',
        icon: Ionicons.eyeOutline,
        label: l.vehiclesGarageActionsView,
        allowed: true,
        action: () => context.openLegacy('/vehicle/${vehicle.id}'),
      ),
      (
        key: 'select',
        icon: Ionicons.checkmarkCircleOutline,
        label: l.commonListSelectSelect,
        allowed: true,
        action: () => onSelect(vehicle),
      ),
      (
        key: 'edit',
        icon: Ionicons.createOutline,
        label: l.commonEdit,
        allowed: session.can(UserAction.edit),
        action: () => context.openLegacy('/vehicle-form?id=${vehicle.id}'),
      ),
      (
        key: 'delete',
        icon: Ionicons.trashOutline,
        label: l.commonDelete,
        allowed: session.can(UserAction.delete),
        action: () => onDelete(vehicle),
      ),
    ].where((a) => a.allowed);

    return Container(
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius3xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressed(
            opacity: 0.8,
            onTap: () => onSelect(vehicle),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: sp(3),
                  children: [
                    Expanded(
                      child: Row(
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
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.semibold,
                                    p.foreground,
                                  ).copyWith(fontSize: scaled(16, 20)),
                                ),
                                Text(
                                  '$driver · ${f.km(row.odometer, row.odometerUnit.name)}',
                                  style: tw(
                                    TwSize.xs,
                                    TwWeight.regular,
                                    p.foregroundMuted,
                                  ).copyWith(fontSize: scaled(11, 13)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Text(
                        f.money(net),
                        textAlign: TextAlign.right,
                        style: tw(
                          TwSize.lg,
                          TwWeight.semibold,
                          p.foreground,
                          mono: true,
                        ).copyWith(fontSize: scaled(18, 22)),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: sp(3)),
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
                      l.maintenanceFleetCostPerUnit(unit),
                      row.costPerUnit > 0 ? f.money(row.costPerUnit) : '—',
                      p.foregroundMuted,
                    ),
                  ],
                ),
                SizedBox(height: sp(3)),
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
                              style: tw(
                                TwSize.xs,
                                TwWeight.regular,
                                p.brand,
                              ).copyWith(fontSize: scaled(10, 12)),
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
                          ).copyWith(fontSize: scaled(10, 12)),
                        ),
                        p.backgroundElevated,
                      ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: sp(3)),
          Container(
            padding: EdgeInsets.only(top: sp(3)),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: Row(
              spacing: sp(2),
              children: [
                for (final a in actions)
                  Expanded(
                    child: Pressed(
                      semanticLabel: '${a.label}: ${row.name ?? vehicle.make}',
                      onTap: a.action,
                      child: Container(
                        constraints: BoxConstraints(minHeight: sp(12)),
                        padding: EdgeInsets.symmetric(vertical: sp(2)),
                        decoration: BoxDecoration(
                          color: p.backgroundElevated,
                          borderRadius: BorderRadius.circular(radiusXl),
                        ),
                        child: ExcludeSemantics(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: sp(1),
                            children: [
                              Icon(
                                a.icon,
                                size: 21,
                                color: a.key == 'delete' ? p.danger : p.brand,
                              ),
                              Text(
                                a.label,
                                style: tw(
                                  TwSize.xs,
                                  TwWeight.semibold,
                                  a.key == 'delete' ? p.danger : p.foreground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
