// Port of legacy-rn/src/app/(tabs)/maintenance/reminders.tsx: the Reminders
// tab, a workspace for one vehicle or the whole garage.
//
// Not yet here, tracked in docs/migration/TRACKER.md: the notification
// resync after load and role checks (everyone can create/edit/delete).
// `router.setParams` is kept in screen state rather than the URL.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart' show tabBarClearance;
import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/notification_sync.dart';
import '../../app/providers.dart';
import '../../data/users/users.dart';
import '../../app/session.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/attention/attention.dart';
import '../../data/drivers/drivers.dart';
import '../../data/reminders/reminders.dart';
import '../../data/schedules/schedule_reminders.dart';
import '../../data/schedules/schedules.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/brand_button.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/main_tabs_header.dart';
import '../../shared/widgets/reminder_detail_board.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_selector_header.dart';

enum _Filter { all, oneTime, repeating }

enum _SuggestionType { reminder, service }

typedef _Suggestion = ({
  String key,
  _SuggestionType type,
  String name,
  IconData icon,
});

const _suggestions = <_Suggestion>[
  (
    key: 'insurance',
    type: _SuggestionType.reminder,
    name: 'Insurance',
    icon: Ionicons.cardOutline,
  ),
  (
    key: 'oil_change',
    type: _SuggestionType.service,
    name: 'Oil Change',
    icon: Ionicons.constructOutline,
  ),
  (
    key: 'custom',
    type: _SuggestionType.service,
    name: 'Scheduled Maintenance',
    icon: Ionicons.calendarOutline,
  ),
  (
    key: 'tire_rotation',
    type: _SuggestionType.service,
    name: 'Tire Rotation',
    icon: Ionicons.syncOutline,
  ),
  (
    key: 'taxes',
    type: _SuggestionType.reminder,
    name: 'Taxes',
    icon: Ionicons.receiptOutline,
  ),
];

String _suggestionLabel(AppLocalizations l, String key) => switch (key) {
  'insurance' => l.maintenanceSuggestedInsurance,
  'oil_change' => l.maintenanceSuggestedOilChange,
  'custom' => l.maintenanceSuggestedCustom,
  'tire_rotation' => l.maintenanceSuggestedTireRotation,
  _ => l.maintenanceSuggestedTaxes,
};

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key, this.vehicleParam, this.reminderParam});

  /// `?vehicleId=`: a vehicle id, or `all` for the whole garage.
  final String? vehicleParam;

  /// `?reminderId=`: open this reminder's details once (notification taps).
  final String? reminderParam;

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen>
    with FocusTask<RemindersScreen> {
  late String? _vehicleParam = widget.vehicleParam;
  String? _openedReminder;
  List<Vehicle> _vehicles = const [];
  var _vehiclesLoaded = false;
  int? _selectedId;
  List<AttentionItem> _items = const [];
  List<LicenseReminder> _licenses = const [];
  var _completedMonth = 0;
  var _filter = _Filter.all;
  String? _logging;

  bool get _allVehicles => _vehicleParam == 'all';

  @override
  String get focusPath => '/maintenance/reminders';

  @override
  void didUpdateWidget(RemindersScreen old) {
    super.didUpdateWidget(old);
    if (old.vehicleParam != widget.vehicleParam ||
        old.reminderParam != widget.reminderParam) {
      _vehicleParam = widget.vehicleParam;
      unawaited(refresh());
    }
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final list = await VehicleRepository(db).all();
    final remembered = await ref
        .read(settingsRepositoryProvider)
        .lastVehicleId();
    final param = _vehicleParam;
    final wanted = param != null && param.isNotEmpty
        ? num.tryParse(param)
        : (_selectedId ?? remembered);
    final id = _allVehicles
        ? null
        : (list.where((v) => v.id == wanted).firstOrNull?.id ??
              list.firstOrNull?.id);
    final workspace = await loadAttentionWorkspace(db, id);
    final drivers = await DriverRepository(db).all();
    if (!isCurrent()) return;
    setState(() {
      _vehicles = list;
      _vehiclesLoaded = true;
      _selectedId = id;
      _items = workspace.items;
      _completedMonth = workspace.completedThisMonth;
      _licenses = licenseReminders(drivers, todayIso());
    });
    // Legacy: show newly due reminders and rebuild the date schedules.
    refreshReminderNotifications(ref);

    final reminderParam = widget.reminderParam;
    if (reminderParam != null && _openedReminder != reminderParam) {
      final reminder = await ReminderRepository(db)
          .byId(int.tryParse(reminderParam) ?? -1);
      if (!isCurrent() || reminder == null) return;
      final scheduleId = reminder.scheduleId;
      final matching = workspace.items.where(
        (i) => scheduleId != null
            ? i.schedule?.id == scheduleId
            : i.reminder?.id == reminder.id,
      );
      final owner = list.where((v) => v.id == reminder.vehicleId).firstOrNull;
      _openedReminder = reminderParam;
      final item =
          matching.firstOrNull ??
          AttentionItem(
            key: 'reminder:${reminder.id}',
            kind: AttentionKind.reminder,
            title: reminder.title,
            dueDate: reminder.dueDate,
            dueOdometer: reminder.dueOdometer,
            status: reminderAttentionStatus(
              dueDate: reminder.dueDate,
              dueOdometer: reminder.dueOdometer,
              status: reminder.status,
              odometer: owner?.odometer,
              unit: owner?.odometerUnit.name ?? 'km',
              today: todayIso(),
            ),
            reminder: reminder,
            vehicleId: reminder.vehicleId,
          );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_view(item));
      });
    }
  }

  Future<void> _alertFailed() async {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.maintenanceLogSaveFailed),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
          ),
        ],
      ),
    );
  }

  void _edit(AttentionItem item) {
    final schedule = item.schedule;
    final reminder = item.reminder;
    if (item.kind == AttentionKind.safety) {
      context.openLegacy('/safety-checks?vehicleId=${item.vehicleId}');
    } else if (schedule != null) {
      context.openLegacy('/maintenance-schedule-form?id=${schedule.id}');
    } else if (reminder != null) {
      context.openLegacy('/reminder-form?id=${reminder.id}');
    }
  }

  Future<void> _log(AttentionItem item) async {
    if (_logging != null) return;
    setState(() => _logging = item.key);
    try {
      final route = await attentionLogRoute(ref.read(databaseProvider), item);
      if (mounted) context.openLegacy(route);
    } catch (_) {
      await _alertFailed();
    } finally {
      if (mounted) setState(() => _logging = null);
    }
  }

  /// Deletes the item; true when the detail view should close.
  Future<bool> _delete(AttentionItem item) async {
    if (_logging != null) return false;
    setState(() => _logging = item.key);
    final db = ref.read(databaseProvider);
    try {
      final schedule = item.schedule;
      final reminder = item.reminder;
      if (schedule != null) {
        await ScheduleRepository(db).delete(schedule.id);
        await syncScheduleReminders(db, vehicleId: item.vehicleId);
      } else if (reminder != null) {
        await ReminderRepository(db).delete(reminder.id);
      }
      unawaited(refresh());
      return true;
    } catch (_) {
      await _alertFailed();
      return false;
    } finally {
      if (mounted) setState(() => _logging = null);
    }
  }

  Future<void> _view(AttentionItem item) async {
    final action = await Navigator.of(context, rootNavigator: true).push(
      _SlideUpRoute<_DetailAction>(
        builder: (_) => _ReminderDetailPage(
          item: item,
          vehicle: _vehicles.where((v) => v.id == item.vehicleId).firstOrNull,
          onDelete: () => _delete(item),
          busy: () => _logging != null,
          session: ref.read(sessionProvider),
        ),
      ),
    );
    switch (action) {
      case _DetailAction.edit:
        _edit(item);
      case _DetailAction.log:
        await _log(item);
      case null:
        break;
    }
  }

  void _setScope(VehicleScope scope) {
    setState(() {
      _vehicleParam = scope.isAll ? 'all' : '${scope.vehicleId}';
      if (!scope.isAll) _selectedId = scope.vehicleId;
    });
    if (!scope.isAll) {
      unawaited(
        ref.read(settingsRepositoryProvider).setLastVehicleId(scope.vehicleId),
      );
    }
    unawaited(refresh());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    if (!loading && !failed && _vehiclesLoaded && _vehicles.isEmpty) {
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MainTabsHeader(
          title: l.commonTabsReminders,
          vehicles: _vehicles,
          showVehicleSelector: false,
          selectedId: _selectedId,
          actions: [
            if (ref.watch(sessionProvider).can(UserAction.create) &&
                _vehicles.isNotEmpty)
              _AddButton(
                label: l.maintenanceUnifiedAdd,
                onTap: () => context.openLegacy(
                  _selectedId != null && !_allVehicles
                      ? '/reminder-form?vehicleId=$_selectedId'
                      : '/reminder-form',
                ),
              ),
          ],
        ),
        VehicleSelectorHeader(
          vehicles: _vehicles,
          scope: _allVehicles
              ? const VehicleScope.all()
              : VehicleScope.vehicle(
                  _selectedId ?? _vehicles.firstOrNull?.id ?? 0,
                ),
          onScope: _setScope,
        ),
        Expanded(
          child: loading
              ? Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox.square(
                      dimension: 36,
                      child: CircularProgressIndicator(color: p.brand),
                    ),
                  ),
                )
              : failed
              ? Align(
                  alignment: AlignmentDirectional.topStart,
                  child: Pressed(
                    onTap: retry,
                    child: Padding(
                      padding: EdgeInsets.all(sp(8)),
                      child: Text(
                        l.maintenanceUnifiedRetry,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                      ),
                    ),
                  ),
                )
              : _list(context, l, p),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, AppLocalizations l, AppPalette p) {
    final f = ref.watch(appFormatProvider);
    final vehicle = _vehicles.where((v) => v.id == _selectedId).firstOrNull;
    final counts = attentionCounts(_items);
    final visible = [
      for (final item in _items)
        if (_filter == _Filter.all ||
            (_filter == _Filter.repeating) == attentionRepeats(item))
          item,
    ];
    final showSuggestions =
        ref.watch(sessionProvider).can(UserAction.create) &&
        vehicle != null &&
        _filter == _Filter.all;
    // Inline style: padding 16, gap 12 (pixels); the bottom clears the tab
    // bar (legacy paddingBottom 120).
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, tabBarClearance(context)),
      children: [
        _header(context, l, p, counts),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          _Empty(
            text: vehicle != null
                ? l.maintenanceUnifiedEmpty
                : l.maintenanceAddVehicleFirst,
          )
        else
          for (final (i, item) in visible.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            _ItemCard(
              item: item,
              owner: _vehicles.where((v) => v.id == item.vehicleId).firstOrNull,
              format: f,
              onTap: () => _view(item),
            ),
          ],
        if (showSuggestions) ...[
          const SizedBox(height: 12),
          _suggestionsFooter(context, l, p, vehicle),
        ],
      ],
    );
  }

  Widget _header(
    BuildContext context,
    AppLocalizations l,
    AppPalette p,
    AttentionCounts counts,
  ) {
    final stats = [
      (l.maintenanceUnifiedSoon, counts.soon, p.amber),
      (l.maintenanceUnifiedOverdue, counts.overdue, p.danger),
      (l.maintenanceUnifiedCompletedMonth, _completedMonth, p.live),
      (l.reportsFiltersAllVehicles, _vehicles.length, p.foregroundMuted),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: sp(3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(4),
        children: [
          // width: '48%' with justify-between, gap-y-3.
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: box.maxWidth * 0.04,
              runSpacing: sp(3),
              children: [
                for (final (label, value, color) in stats)
                  SizedBox(
                    width: box.maxWidth * 0.48,
                    child: _StatTile(label: label, value: value, color: color),
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final type in _Filter.values)
                  _FilterChip(
                    label: switch (type) {
                      _Filter.all => l.maintenanceUnifiedAll,
                      _Filter.oneTime => l.maintenanceUnifiedOneTime,
                      _Filter.repeating => l.maintenanceUnifiedRepeating,
                    },
                    selected: _filter == type,
                    onTap: () => setState(() => _filter = type),
                  ),
              ],
            ),
          ),
          if (_licenses.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: sp(4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: sp(2),
                children: [
                  Row(
                    spacing: sp(2),
                    children: [
                      Icon(
                        Ionicons.cardOutline,
                        size: 16,
                        color: p.foregroundMuted,
                      ),
                      Text(
                        l.maintenanceDriversLicenseSection,
                        style: tw(TwSize.sm, TwWeight.semibold, p.foreground),
                      ),
                    ],
                  ),
                  for (final entry in _licenses)
                    _LicenseRow(
                      entry: entry,
                      onTap: () => context.openLegacy('/maintenance/drivers'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _suggestionsFooter(
    BuildContext context,
    AppLocalizations l,
    AppPalette p,
    Vehicle vehicle,
  ) {
    bool taken(_Suggestion s) => _items.any((item) {
      final names = [
        s.name.toLowerCase(),
        _suggestionLabel(l, s.key).toLowerCase(),
        if (s.key == 'oil_change') 'engine oil',
      ].where((n) => n.isNotEmpty);
      return names.contains(item.title.trim().toLowerCase()) ||
          (s.type == _SuggestionType.reminder &&
              item.reminder?.category?.toLowerCase() == s.name.toLowerCase());
    });
    return Padding(
      padding: EdgeInsets.only(top: sp(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3),
        children: [
          Text(
            l.maintenanceSuggestedTitle.toUpperCase(),
            style: tw(
              TwSize.sm,
              TwWeight.semibold,
              p.foregroundMuted,
              wider: true,
            ),
          ),
          Text(
            l.maintenanceSuggestedHint,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
          for (final s in _suggestions)
            if (!taken(s))
              _SuggestionRow(
                suggestion: s,
                label: _suggestionLabel(l, s.key),
                onSetup: () => context.openLegacy(
                  s.type == _SuggestionType.service
                      ? '/maintenance-schedule-form?vehicleId=${vehicle.id}&template=${s.key}'
                      : '/reminder-form?vehicleId=${vehicle.id}&suggestion=${s.key}',
                ),
              ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: sp(11)),
        padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: sp(2),
            children: [
              Icon(Ionicons.add, size: 20, color: p.onBrand),
              Text(label, style: tw(TwSize.base, TwWeight.semibold, p.onBrand)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded card whose one coloured edge follows the corner curve, as an
/// RN view with a wider `borderTop`/`borderLeft` does.
class _AccentCard extends StatelessWidget {
  const _AccentCard({
    required this.radius,
    required this.accent,
    required this.edge,
    required this.width,
    required this.child,
  });

  final double radius;
  final Color accent;
  final AxisDirection edge;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Stack(
          children: [
            Padding(
              padding: switch (edge) {
                AxisDirection.up => EdgeInsets.only(top: width - 1),
                _ => EdgeInsetsDirectional.only(start: width - 1),
              },
              child: child,
            ),
            if (edge == AxisDirection.up)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: width,
                child: ColoredBox(color: accent),
              )
            else
              PositionedDirectional(
                top: 0,
                bottom: 0,
                start: 0,
                width: width,
                child: ColoredBox(color: accent),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _AccentCard(
      radius: radius2xl,
      accent: color,
      edge: AxisDirection.up,
      width: 2,
      child: Padding(
        padding: EdgeInsets.all(sp(4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: sp(3),
          children: [
            Text(
              label.toUpperCase(),
              style: tw(TwSize.xs, TwWeight.semibold, p.foregroundMuted),
            ),
            Text(
              '$value',
              style: tw(TwSize.x3l, TwWeight.bold, color, mono: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      selected: selected,
      child: Pressed(
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(2)),
          decoration: BoxDecoration(
            color: selected ? p.brand : p.card,
            border: Border.all(color: selected ? p.brand : p.border),
            borderRadius: BorderRadius.circular(999),
          ),
          child: ExcludeSemantics(
            child: Text(
              label,
              style: tw(
                TwSize.base,
                TwWeight.semibold,
                selected ? p.onBrand : p.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LicenseRow extends StatelessWidget {
  const _LicenseRow({required this.entry, required this.onTap});

  final LicenseReminder entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final expired = entry.status == LicenseStatus.expired;
    final color = expired ? p.danger : p.amber;
    final driver = entry.driver;
    final detail = [
      driver.licenseNumber,
      driver.licenseClass,
      l.maintenanceDriversExpiryLabel(driver.licenseExpiry ?? ''),
    ].where((s) => s != null && s.isNotEmpty).join(' · ');
    return Pressed(
      opacity: 0.8,
      semanticLabel: driver.name,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(sp(4)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Row(
          spacing: sp(3),
          children: [
            Container(
              width: sp(10),
              height: sp(10),
              decoration: BoxDecoration(
                color: color.withAlpha(0x1F),
                shape: BoxShape.circle,
              ),
              child: Icon(
                expired ? Ionicons.alertCircle : Ionicons.time,
                size: 18,
                color: color,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: sp(0.5),
                children: [
                  Text(
                    driver.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                  ),
                  Text(
                    ltrIsolate(detail),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: sp(2),
                vertical: sp(0.5),
              ),
              decoration: BoxDecoration(
                color: color.withAlpha(0x1F),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                expired
                    ? l.maintenanceDriversLicenseExpired
                    : l.maintenanceDriversLicenseReminder(entry.daysLeft),
                style: tw(TwSize.px11, TwWeight.semibold, color, mono: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.owner,
    required this.format,
    required this.onTap,
  });

  final AttentionItem item;
  final Vehicle? owner;
  final AppFormat format;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final color = attentionColor(p, item.status);
    final repeats = attentionRepeats(item);
    final due = [
      if ((item.dueDate ?? '').isNotEmpty) item.dueDate!,
      if (item.dueOdometer != null)
        format.km(item.dueOdometer!, owner?.odometerUnit.name),
    ].join(' · ');
    return Pressed(
      opacity: 0.8,
      semanticLabel: item.title,
      onTap: onTap,
      child: _AccentCard(
        radius: radius3xl,
        accent: color,
        edge: AxisDirection.left,
        width: 4,
        child: Padding(
          padding: EdgeInsets.all(sp(4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(3),
            children: [
              Row(
                spacing: sp(3),
                children: [
                  Container(
                    width: sp(11),
                    height: sp(11),
                    decoration: BoxDecoration(
                      color: color.withAlpha(0x1F),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      repeats ? Ionicons.repeat : Ionicons.notificationsOutline,
                      size: 23,
                      color: color,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: sp(1),
                      children: [
                        Text(
                          item.title,
                          style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                        ),
                        Text(
                          '${owner?.displayName ?? ''} · ${repeats ? l.maintenanceUnifiedRepeating : l.maintenanceUnifiedOneTime}',
                          style: tw(
                            TwSize.xs,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Ionicons.chevronForward,
                    size: 18,
                    color: p.foregroundMuted,
                    textDirection: Directionality.of(context),
                  ),
                ],
              ),
              Text(
                attentionStatusLabel(l, item.status),
                style: tw(TwSize.sm, TwWeight.semibold, color),
              ),
              Text(
                due.isEmpty ? l.maintenanceUnifiedNoDate : due,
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
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sp(12)),
      child: Column(
        spacing: sp(3),
        children: [
          Icon(
            Ionicons.notificationsOutline,
            size: 36,
            color: p.foregroundMuted,
          ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
          ),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.label,
    required this.onSetup,
  });

  final _Suggestion suggestion;
  final String label;
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final service = suggestion.type == _SuggestionType.service;
    return Container(
      padding: EdgeInsets.all(sp(4)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Row(
        spacing: sp(3),
        children: [
          Container(
            width: sp(11),
            height: sp(11),
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(
              suggestion.icon,
              size: 23,
              color: service ? p.brand : p.amber,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: sp(1),
              children: [
                Text(
                  label,
                  style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                ),
                Text(
                  service
                      ? l.maintenanceSuggestedByMileage
                      : l.maintenanceSuggestedByDate,
                  style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
          Pressed(
            semanticLabel: l.maintenanceSuggestedSetupNamed(label),
            onTap: onSetup,
            child: Container(
              constraints: BoxConstraints(minHeight: sp(11)),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(2)),
              decoration: BoxDecoration(
                border: Border.all(color: p.brand),
                borderRadius: BorderRadius.circular(999),
              ),
              child: ExcludeSemantics(
                child: Text(
                  l.maintenanceSuggestedSetup,
                  style: tw(TwSize.base, TwWeight.semibold, p.brand),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _DetailAction { edit, log }

/// Legacy `<Modal animationType="slide">`: full screen, up from the bottom.
class _SlideUpRoute<T> extends PageRouteBuilder<T> {
  _SlideUpRoute({required WidgetBuilder builder})
    : super(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
}

class _ReminderDetailPage extends StatefulWidget {
  const _ReminderDetailPage({
    required this.item,
    required this.vehicle,
    required this.onDelete,
    required this.busy,
    required this.session,
  });

  /// Legacy `can()` gates on Edit, Delete and Log.
  final SessionState session;
  final AttentionItem item;
  final Vehicle? vehicle;
  final Future<bool> Function() onDelete;
  final bool Function() busy;

  @override
  State<_ReminderDetailPage> createState() => _ReminderDetailPageState();
}

class _ReminderDetailPageState extends State<_ReminderDetailPage> {
  var _confirming = false;
  var _working = false;

  bool get _locked => _working || widget.busy();

  Future<void> _confirmDelete() async {
    setState(() => _working = true);
    final close = await widget.onDelete();
    if (!mounted) return;
    if (close) {
      Navigator.of(context).pop();
    } else {
      setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final item = widget.item;
    final logsService =
        item.schedule != null || item.reminder?.kind != 'expense';
    return PopScope(
      canPop: !_locked,
      child: Scaffold(
        backgroundColor: p.background,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                spacing: sp(3),
                children: [
                  Expanded(
                    child: Text(
                      l.maintenanceUnifiedReminder,
                      style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                    ),
                  ),
                  Pressed(
                    semanticLabel: l.commonClose,
                    onTap: _locked ? null : () => Navigator.of(context).pop(),
                    child: Container(
                      width: sp(11),
                      height: sp(11),
                      decoration: BoxDecoration(
                        color: p.backgroundElevated,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Ionicons.close,
                        size: 24,
                        color: p.foreground,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ReminderDetailBoard(item: item, vehicle: widget.vehicle),
              const SizedBox(height: 16),
              if (_confirming)
                _confirmCard(l, p, item)
              else
                LayoutBuilder(
                  builder: (context, box) {
                    final half = box.maxWidth * 0.48;
                    return Wrap(
                      spacing: box.maxWidth * 0.04,
                      runSpacing: sp(3),
                      children: [
                        if (widget.session.can(UserAction.edit))
                          _ActionButton(
                            width: half,
                            label: l.commonEdit,
                            background: p.card,
                            border: p.border,
                            foreground: p.foreground,
                            onTap: () =>
                                Navigator.of(context).pop(_DetailAction.edit),
                          ),
                        if (widget.session.can(UserAction.delete))
                          _ActionButton(
                            width: half,
                            label: l.commonDelete,
                            border: p.danger,
                            foreground: p.danger,
                            onTap: () => setState(() => _confirming = true),
                          ),
                        Container(
                          width: box.maxWidth,
                          height: 1,
                          color: p.border,
                        ),
                        if (widget.session.can(UserAction.create))
                          _ActionButton(
                            width: box.maxWidth,
                            label: logsService
                                ? l.maintenanceUnifiedLogService
                                : l.maintenanceUnifiedLogExpense,
                            background: p.brand,
                            foreground: p.onBrand,
                            onTap: _locked
                                ? null
                                : () =>
                                      Navigator.of(context)
                                          .pop(_DetailAction.log),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _confirmCard(AppLocalizations l, AppPalette p, AttentionItem item) =>
      Container(
        padding: EdgeInsets.all(sp(4)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: sp(3),
          children: [
            Text(
              l.commonDialogDeleteReminderMessage(item.title),
              style: tw(TwSize.base, TwWeight.semibold, p.foreground),
            ),
            Pressed(
              onTap: _locked ? null : _confirmDelete,
              child: Container(
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(vertical: sp(3)),
                decoration: BoxDecoration(
                  color: p.brand,
                  borderRadius: BorderRadius.circular(radiusXl),
                ),
                child: Text(
                  l.commonDelete,
                  style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                ),
              ),
            ),
            Pressed(
              onTap: _locked ? null : () => setState(() => _confirming = false),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: sp(3)),
                child: Text(
                  l.commonCancel,
                  textAlign: TextAlign.center,
                  style: tw(TwSize.base, TwWeight.regular, p.foreground),
                ),
              ),
            ),
          ],
        ),
      );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.width,
    required this.label,
    required this.foreground,
    required this.onTap,
    this.background,
    this.border,
  });

  final double width;
  final String label;
  final Color foreground;
  final Color? background;
  final Color? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressed(
    onTap: onTap,
    child: Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 52),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(vertical: sp(4)),
      decoration: BoxDecoration(
        color: background,
        border: border == null ? null : Border.all(color: border!),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: tw(TwSize.base, TwWeight.semibold, foreground),
      ),
    ),
  );
}
