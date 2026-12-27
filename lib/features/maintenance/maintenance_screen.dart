// Port of legacy-rn/src/app/(tabs)/maintenance/index.tsx: one vehicle's
// service history, with swipe to delete and a button to the drivers.
//
// Legacy reset its tab stack when opened from Settings, so back would not
// land on a sibling screen left long ago. go_router keeps one stack, where
// back already returns to the screen the user came from.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../app/format.dart';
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
                      HeaderAddButton(onTap: _openForm),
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
    // App UI design: what the last 12 months of services cost, on top.
    final now = DateTime.now();
    final since = isoDate(DateTime(now.year - 1, now.month, now.day));
    final year = _records
        .where((r) => r.date.compareTo(since) > 0)
        .fold<num>(0, (sum, r) => sum + r.totalCost);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      itemCount: _records.length + 1,
      separatorBuilder: (_, i) =>
          i == 0 ? const SizedBox(height: 12) : const _TimelineGap(),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Text(
            l.maintenanceTotalYear(ref.read(appFormatProvider).money(year)),
            key: const Key('maintenance-year'),
            style: tw(
              TwSize.base,
              TwWeight.medium,
              p.foreground,
            ).copyWith(fontSize: 15),
          );
        }
        final record = _records[i - 1];
        // App UI design: the history as a timeline, corrective work amber.
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _TimelineRail(
                color: record.type == MaintenanceKind.corrective
                    ? p.amberFill
                    : p.brand,
                last: i == _records.length,
              ),
              Expanded(
                child: SwipeableRow(
                  key: ValueKey(record.id),
                  onDelete: () => _delete(record),
                  child: ServiceRecordCard(
                    record: record,
                    unit: _vehicle?.odometerUnit,
                    onTap: () => _openForm(record.id),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The ring and line beside one timeline entry.
class _TimelineRail extends StatelessWidget {
  const _TimelineRail({required this.color, required this.last});
  final Color color;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: 24,
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: p.card,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 5),
            ),
          ),
          if (!last)
            Expanded(
              child: Container(
                width: 3,
                margin: const EdgeInsets.only(top: 6),
                color: p.border,
              ),
            ),
        ],
      ),
    );
  }
}

/// The space between timeline entries, the line running through it.
class _TimelineGap extends StatelessWidget {
  const _TimelineGap();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      width: 3,
      height: 12,
      margin: const EdgeInsetsDirectional.only(start: 10.5),
      color: context.palette.border,
    ),
  );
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
    final muted = tw(TwSize.sm, TwWeight.regular, p.foreground);
    final kind = record.type == MaintenanceKind.other
        ? null
        : record.type == MaintenanceKind.preventive
        ? l.maintenanceServiceFormKindPreventive
        : l.maintenanceServiceFormKindCorrective;
    final when = [
      record.date,
      if (record.odometer != null) f.km(record.odometer!, unit?.name),
    ].join(' · ');
    // App UI design: what and its cost, then when, then the note and kind.
    return Semantics(
      button: true,
      child: Pressed(
        opacity: 0.8,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(
                    child: Text(
                      name.isEmpty ? record.serviceType : name,
                      style: tw(
                        TwSize.base,
                        TwWeight.bold,
                        p.foreground,
                      ).copyWith(fontSize: 17),
                    ),
                  ),
                  Text(
                    f.money(record.totalCost),
                    style: tw(
                      TwSize.base,
                      TwWeight.semibold,
                      p.foreground,
                      mono: true,
                    ).copyWith(fontSize: 17),
                  ),
                ],
              ),
              Text(ltrIsolate(when), style: muted),
              if ((record.description ?? '').isNotEmpty)
                Text(
                  record.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              if (kind != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    kind,
                    style: tw(TwSize.sm, TwWeight.bold, p.foreground),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
