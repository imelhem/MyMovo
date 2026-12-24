// Port of legacy-rn/src/app/(tabs)/maintenance/index.tsx: one vehicle's
// service history, with swipe to delete and a button to the drivers.
//
// Legacy reset its tab stack when opened from Settings, so back would not
// land on a sibling screen left long ago. go_router keeps one stack, where
// back already returns to the screen the user came from.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/logs/maintenance.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/fab.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';

class MaintenanceScreen extends ConsumerStatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceState();
}

class _MaintenanceState extends ConsumerState<MaintenanceScreen>
    with FocusTask<MaintenanceScreen> {
  var _vehicles = <Vehicle>[];
  int? _selectedId;
  Vehicle? _vehicle;
  var _records = <MaintenanceRecord>[];

  @override
  String get focusPath => '/maintenance';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final repo = VehicleRepository(db);
    final list = await repo.all();
    final lastId = await ref.read(settingsRepositoryProvider).lastVehicleId();
    final id = list.any((v) => v.id == lastId)
        ? lastId
        : list.any((v) => v.id == _selectedId)
        ? _selectedId
        : list.firstOrNull?.id;
    final vehicle = id == null ? null : await repo.byId(id);
    final next = vehicle == null
        ? <MaintenanceRecord>[]
        : await MaintenanceRepository(db).list(vehicle.id);
    if (!isCurrent()) return;
    setState(() {
      _vehicles = list;
      _selectedId = id;
      _vehicle = vehicle;
      _records = next;
    });
  }

  Future<void> _selectVehicle(int id) async {
    try {
      await ref.read(settingsRepositoryProvider).setLastVehicleId(id);
      if (!mounted) return;
      // Legacy sets the id, and its load callback (keyed on the id) runs
      // again; reloading here does the same.
      setState(() => _selectedId = id);
      await refresh();
    } catch (_) {
      if (mounted) {
        await showAlert(context, AppLocalizations.of(context).commonLoadFailed);
      }
    }
  }

  void _openForm([int? id]) => context.openLegacy(
    id != null ? '/maintenance-form?id=$id' : '/maintenance-form',
  );

  Future<void> _delete(MaintenanceRecord record) async {
    await MaintenanceRepository(ref.read(databaseProvider)).delete(record.id);
    if (mounted) setState(() => _records.removeWhere((r) => r.id == record.id));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(4)),
                  child: ScreenHeader(
                    title: l.maintenanceTitle,
                    backTo: '/settings',
                    vehicles: _vehicles,
                    selectedId: _selectedId,
                    onSelectVehicle: _selectVehicle,
                    actions: [
                      HeaderIconButton(
                        icon: Ionicons.people,
                        size: 20,
                        label: l.maintenanceDriversTitle,
                        onTap: () => context.push('/maintenance/drivers'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: failed
                      ? LoadError(onRetry: retry)
                      : loading
                      ? Center(child: CircularProgressIndicator(color: p.brand))
                      : _list(p, l),
                ),
              ],
            ),
            Fab(onTap: _openForm),
          ],
        ),
      ),
    );
  }

  Widget _list(AppPalette p, AppLocalizations l) {
    if (_records.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(24)),
            child: Column(
              spacing: sp(2),
              children: [
                Icon(Ionicons.construct, size: 40, color: p.foregroundMuted),
                Text(
                  l.maintenanceEmptyMaintenanceTitle,
                  style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                ),
                Text(
                  _vehicle != null
                      ? l.maintenanceEmptyMaintenanceHint
                      : l.maintenanceAddVehicleFirst,
                  textAlign: TextAlign.center,
                  style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      itemCount: _records.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final record = _records[i];
        return SwipeableRow(
          key: ValueKey(record.id),
          onDelete: () => _delete(record),
          child: ServiceRecordCard(
            record: record,
            unit: _vehicle?.odometerUnit,
            onTap: () => _openForm(record.id),
          ),
        );
      },
    );
  }
}

/// One row of the service history.
class ServiceRecordCard extends ConsumerWidget {
  const ServiceRecordCard({
    super.key,
    required this.record,
    required this.unit,
    required this.onTap,
  });

  final MaintenanceRecord record;
  final OdometerUnit? unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final name = formatTypeName(l, record.serviceTypes);
    final muted = tw(
      TwSize.sm,
      TwWeight.regular,
      p.foregroundMuted,
      mono: true,
    );
    return Semantics(
      button: true,
      child: Pressed(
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      name.isEmpty ? record.serviceType : name,
                      style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                    ),
                  ),
                  Text(record.date, style: muted),
                ],
              ),
              if ((record.description ?? '').isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: sp(1)),
                  child: Text(
                    record.description!,
                    style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(top: sp(2)),
                child: Wrap(
                  spacing: sp(4),
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      f.money(record.totalCost),
                      style: tw(
                        TwSize.sm,
                        TwWeight.semibold,
                        p.brand,
                        mono: true,
                      ),
                    ),
                    if (record.type != MaintenanceKind.other)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sp(2),
                          vertical: sp(0.5),
                        ),
                        decoration: BoxDecoration(
                          color: p.backgroundElevated,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: sp(1),
                          children: [
                            Icon(
                              record.type == MaintenanceKind.preventive
                                  ? Ionicons.shieldCheckmarkOutline
                                  : Ionicons.buildOutline,
                              size: 12,
                              color: p.foregroundMuted,
                            ),
                            Text(
                              record.type == MaintenanceKind.preventive
                                  ? l.maintenanceServiceFormKindPreventive
                                  : l.maintenanceServiceFormKindCorrective,
                              style: tw(
                                TwSize.xs,
                                TwWeight.regular,
                                p.foregroundMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (record.odometer != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: sp(1),
                        children: [
                          Icon(
                            Ionicons.speedometer,
                            size: 14,
                            color: p.foregroundMuted,
                          ),
                          Text(
                            f.km(record.odometer!, unit?.name),
                            style: muted,
                          ),
                        ],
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
