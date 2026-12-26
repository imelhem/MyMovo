// Port of legacy-rn/src/app/(tabs)/maintenance/drivers.tsx: the drivers
// table, this month's per-driver rollup, a detail view and the add / edit
// sheet.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/drivers/drivers.dart';
import '../../data/fleet/fleet.dart';
import '../../data/users/users.dart' show UserAction;
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';
import '../fleet/fleet_screen.dart' show monthStartIso;

class DriversScreen extends ConsumerStatefulWidget {
  const DriversScreen({super.key});

  @override
  ConsumerState<DriversScreen> createState() => _DriversState();
}

class _DriversState extends ConsumerState<DriversScreen>
    with FocusTask<DriversScreen> {
  var _drivers = <Driver>[];
  var _usage = <int, int>{};
  var _rollup = <FleetDriverEntry>[];

  @override
  String get focusPath => '/maintenance/drivers';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final repo = DriverRepository(db);
    final list = await repo.all();
    final counts = await repo.usageCounts();
    final fleet = await FleetRepository(db).summary(monthStartIso());
    if (!isCurrent()) return;
    setState(() {
      _drivers = list;
      _usage = counts;
      _rollup = fleet.driverRollup;
    });
  }

  Future<void> _openSheet([Driver? driver]) async {
    final saved = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0x00000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (_, _, _) => DriverSheet(driver: driver),
    );
    if (saved == true) await refresh();
  }

  Future<void> _openView(Driver driver) => showGeneralDialog<void>(
    context: context,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (context, animation, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
    pageBuilder: (dialog, _, _) => _DriverView(
      driver: driver,
      usage: _usage[driver.id] ?? 0,
      onEdit: () {
        Navigator.of(dialog).pop();
        _openSheet(driver);
      },
      onDelete: () => _requestDelete(driver, viewContext: dialog),
    ),
  );

  Future<void> _requestDelete(
    Driver driver, {
    BuildContext? viewContext,
  }) async {
    if (!ref.read(sessionProvider).can(UserAction.delete)) return;
    final l = AppLocalizations.of(context);
    final u = await DriverRepository(ref.read(databaseProvider))
        .usage(driver.id);
    final count =
        u.routes +
        u.expenses +
        u.services +
        u.readings +
        u.incomes +
        u.vehicles;
    if (!mounted) return;
    final buttons = [
      AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
      AlertButton(l.commonDelete, true, style: AlertButtonStyle.destructive),
    ];
    final first = await showAlertButtons(
      context,
      l.commonDialogDeleteEntryTitle,
      l.maintenanceDriversDeleteMessage(driver.name),
      buttons,
    );
    if (first != true || !mounted) return;
    if (count > 0) {
      final second = await showAlertButtons(
        context,
        l.maintenanceDriversLinkedWarningTitle,
        l.maintenanceDriversLinkedWarning(driver.name, count),
        buttons,
      );
      if (second != true || !mounted) return;
    }
    try {
      await DriverRepository(ref.read(databaseProvider)).delete(driver.id);
      if (viewContext != null && viewContext.mounted) {
        Navigator.of(viewContext).pop();
      }
      await refresh();
    } catch (_) {
      if (mounted) await showAlert(context, l.commonListSelectSaveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(
                title: l.maintenanceDriversTitle,
                subtitle: l.maintenanceDriversSubtitle,
                backTo: '/settings',
                actions: [
                  HeaderAddButton(
                    semanticLabel: l.maintenanceDriversAdd,
                    onTap: () => _openSheet(),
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
      ),
    );
  }

  Widget _list(AppPalette p, AppLocalizations l) {
    final today = todayIso();
    // App UI design: the drivers are rows of one card, the month's rollup
    // follows; "+ Add" is in the header.
    final rows = <Widget>[
      if (_drivers.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(24)),
          child: Column(
            spacing: sp(2),
            children: [
              Icon(Ionicons.people, size: 40, color: p.foregroundMuted),
              Text(
                l.maintenanceDriversEmptyTitle,
                style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
              ),
              Text(
                l.maintenanceDriversEmptyHint,
                textAlign: TextAlign.center,
                style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
              ),
            ],
          ),
        )
      else
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ColoredBox(
            color: p.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, driver) in _drivers.indexed) ...[
                  if (i > 0) Container(height: 1, color: p.background),
                  SwipeableRow(
                    key: ValueKey(driver.id),
                    onDelete: () => _requestDelete(driver),
                    child: ColoredBox(
                      color: p.card,
                      child: DriverRow(
                        driver: driver,
                        status: licenseStatus(driver.licenseExpiry, today),
                        usage: _usage[driver.id] ?? 0,
                        onTap: () => _openView(driver),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      if (_rollup.isNotEmpty) _rollupCard(p, l),
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => rows[i],
    );
  }

  Widget _rollupCard(AppPalette p, AppLocalizations l) {
    final f = ref.watch(appFormatProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            header: true,
            child: Text(
              l.vehiclesDashboardThisMonth,
              style: tw(
                TwSize.base,
                TwWeight.semibold,
                p.foreground,
              ).copyWith(fontSize: 19),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, entry) in _rollup.indexed) ...[
                if (i > 0) Container(height: 1, color: p.background),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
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
                              '${l.maintenanceFleetVehicles(entry.vehicles)} · '
                              '${l.maintenanceFleetIncome} '
                              '${f.money(entry.periodIncome)} · '
                              '${l.maintenanceFleetSpend} '
                              '${f.money(entry.periodSpend)}',
                              style: tw(
                                TwSize.sm,
                                TwWeight.regular,
                                p.foregroundMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Builder(
                        builder: (_) {
                          final net = entry.periodIncome - entry.periodSpend;
                          return Text(
                            '${net > 0 ? '+' : ''}${f.money(net)}',
                            style: tw(
                              TwSize.base,
                              TwWeight.medium,
                              net < 0 ? p.danger : p.live,
                              mono: true,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One driver in the list.
class DriverRow extends StatelessWidget {
  const DriverRow({
    super.key,
    required this.driver,
    required this.status,
    required this.usage,
    required this.onTap,
  });

  final Driver driver;
  final LicenseStatus status;
  final int usage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget badge(String text, Color bg, Color fg) => Container(
      padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(0.5)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: tw(TwSize.xs, TwWeight.regular, fg)),
    );
    final contact = [
      driver.phone,
      driver.licenseNumber,
    ].where((s) => (s ?? '').isNotEmpty).join(' · ');
    final expired = status == LicenseStatus.expired;
    return Semantics(
      button: true,
      child: Pressed(
        opacity: 0.8,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: sp(3),
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: driver.isActive ? p.brand : p.backgroundElevated,
                  shape: BoxShape.circle,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    driver.name.trim().isEmpty
                        ? '?'
                        : driver.name.trim().characters.first.toUpperCase(),
                    style: tw(
                      TwSize.base,
                      TwWeight.bold,
                      driver.isActive ? p.onBrand : p.foregroundMuted,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: sp(2),
                            runSpacing: sp(1),
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                driver.name,
                                style: tw(
                                  TwSize.base,
                                  TwWeight.semibold,
                                  driver.isActive
                                      ? p.foreground
                                      : p.foregroundMuted,
                                ).copyWith(fontSize: 17),
                              ),
                              if (!driver.isActive)
                                badge(
                                  l.maintenanceDriversInactive,
                                  p.backgroundElevated,
                                  p.foregroundMuted,
                                ),
                            ],
                          ),
                        ),
                        if (usage > 0)
                          Text(
                            l.maintenanceDriversUsageCount(usage),
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foregroundMuted,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      contact.isEmpty ? l.maintenanceDriversNoContact : contact,
                      style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                    ),
                    // App UI design: the licence as a coloured dot and a line.
                    if (expired ||
                        status == LicenseStatus.soon ||
                        (driver.licenseExpiry ?? '').isNotEmpty)
                      Row(
                        spacing: 8,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: expired
                                  ? p.danger
                                  : status == LicenseStatus.soon
                                  ? p.amberFill
                                  : p.live,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Flexible(
                            child: Wrap(
                              spacing: 6,
                              children: [
                                if (expired || status == LicenseStatus.soon)
                                  Text(
                                    expired
                                        ? l.maintenanceDriversLicenseExpired
                                        : l.maintenanceDriversLicenseSoon,
                                    style: tw(
                                      TwSize.sm,
                                      TwWeight.semibold,
                                      p.foreground,
                                    ),
                                  ),
                                if ((driver.licenseExpiry ?? '').isNotEmpty)
                                  Text(
                                    l.maintenanceDriversExpiryLabel(
                                      driver.licenseExpiry!,
                                    ),
                                    style: tw(
                                      TwSize.sm,
                                      expired || status == LicenseStatus.soon
                                          ? TwWeight.regular
                                          : TwWeight.semibold,
                                      p.foreground,
                                    ),
                                  ),
                              ],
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
      ),
    );
  }
}

/// The full-screen driver details, legacy's sliding `Modal`.
class _DriverView extends ConsumerWidget {
  const _DriverView({
    required this.driver,
    required this.usage,
    required this.onEdit,
    required this.onDelete,
  });

  final Driver driver;
  final int usage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final fields = [
      (l.maintenanceDriversName, driver.name),
      (l.maintenanceDriversPhone, driver.phone),
      (l.maintenanceDriversEmail, driver.email),
      (l.maintenanceDriversLicenseNumber, driver.licenseNumber),
      (l.maintenanceDriversLicenseClass, driver.licenseClass),
      (l.maintenanceDriversLicenseExpiry, driver.licenseExpiry),
      (
        l.maintenanceDriversActive,
        driver.isActive
            ? l.maintenanceDriversActive
            : l.maintenanceDriversInactive,
      ),
      (l.maintenanceDriversNotes, driver.notes),
    ];
    return Material(
      color: p.background,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(sp(4)),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    driver.name,
                    style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                  ),
                ),
                Pressed(
                  opacity: 0.7,
                  semanticLabel: l.commonClose,
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: sp(11),
                    height: sp(11),
                    decoration: BoxDecoration(
                      color: p.backgroundElevated,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Ionicons.close, size: 24, color: p.foreground),
                  ),
                ),
              ],
            ),
            SizedBox(height: sp(4)),
            Container(
              padding: EdgeInsets.all(sp(4)),
              decoration: BoxDecoration(
                color: p.card,
                border: Border.all(color: p.border),
                borderRadius: BorderRadius.circular(radius3xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: sp(4),
                children: [
                  Container(
                    width: sp(14),
                    height: sp(14),
                    decoration: BoxDecoration(
                      color: p.brand.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Ionicons.person, size: 28, color: p.brand),
                  ),
                  for (final (label, value) in fields)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(sp(3)),
                      decoration: BoxDecoration(
                        color: p.background,
                        borderRadius: BorderRadius.circular(radiusXl),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: sp(1),
                        children: [
                          Text(
                            label,
                            style: tw(
                              TwSize.xs,
                              TwWeight.regular,
                              p.foregroundMuted,
                            ),
                          ),
                          Text(
                            (value ?? '').isEmpty ? '—' : value!,
                            style: tw(
                              TwSize.base,
                              TwWeight.medium,
                              p.foreground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    l.maintenanceDriversUsageCount(usage),
                    style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                  ),
                ],
              ),
            ),
            if (session.can(UserAction.edit)) ...[
              SizedBox(height: sp(4)),
              _wideButton(
                p,
                l.commonEdit,
                onEdit,
                fill: p.brand,
                text: p.onBrand,
              ),
            ],
            if (session.can(UserAction.delete)) ...[
              SizedBox(height: sp(4)),
              _wideButton(
                p,
                l.commonDelete,
                onDelete,
                border: p.danger,
                text: p.danger,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _wideButton(
    AppPalette p,
    String label,
    VoidCallback onTap, {
    Color? fill,
    Color? border,
    required Color text,
  }) => Semantics(
    button: true,
    child: Pressed(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(vertical: sp(4)),
        decoration: BoxDecoration(
          color: fill,
          border: border == null ? null : Border.all(color: border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Text(label, style: tw(TwSize.base, TwWeight.semibold, text)),
      ),
    ),
  );
}

/// The add / edit sheet. Pops `true` once saved.
class DriverSheet extends ConsumerStatefulWidget {
  const DriverSheet({super.key, this.driver});
  final Driver? driver;

  @override
  ConsumerState<DriverSheet> createState() => _DriverSheetState();
}

class _DriverSheetState extends ConsumerState<DriverSheet> {
  late final _name = TextEditingController(text: widget.driver?.name ?? '');
  late final _phone = TextEditingController(text: widget.driver?.phone ?? '');
  late final _email = TextEditingController(text: widget.driver?.email ?? '');
  late final _number = TextEditingController(
    text: widget.driver?.licenseNumber ?? '',
  );
  late final _class = TextEditingController(
    text: widget.driver?.licenseClass ?? '',
  );
  late final _notes = TextEditingController(text: widget.driver?.notes ?? '');
  late var _expiry = widget.driver?.licenseExpiry ?? '';
  late var _active = widget.driver?.isActive ?? true;
  var _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _number, _class, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      await showAlert(
        context,
        l.commonValidationRequired,
        l.maintenanceDriversNameRequired,
      );
      return;
    }
    if (_expiry.trim().isNotEmpty && !isValidIsoDate(_expiry)) {
      await showAlert(
        context,
        l.commonValidationInvalidDate,
        l.maintenanceDriversExpiryInvalid,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final input = DriverInput(
        name: name,
        phone: _phone.text,
        email: _email.text,
        licenseNumber: _number.text,
        licenseClass: _class.text,
        licenseExpiry: _expiry,
        notes: _notes.text,
        isActive: _active,
      );
      final repo = DriverRepository(ref.read(databaseProvider));
      if (widget.driver case final d?) {
        await repo.update(d.id, input);
      } else {
        await repo.create(input);
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    Widget button(String label, VoidCallback? onTap, {required bool primary}) =>
        Expanded(
          child: Semantics(
            button: true,
            child: Pressed(
              opacity: primary ? 0.9 : 0.8,
              onTap: onTap,
              child: Container(
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(vertical: sp(3.5)),
                decoration: BoxDecoration(
                  color: primary ? p.brand : p.backgroundElevated,
                  border: primary ? null : Border.all(color: p.border),
                  borderRadius: BorderRadius.circular(radius2xl),
                ),
                child: Text(
                  label,
                  style: tw(
                    TwSize.sm,
                    TwWeight.semibold,
                    primary ? p.onBrand : p.foreground,
                  ),
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: const Color(0x00000000),
          child: Container(
            constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
            padding: EdgeInsets.fromLTRB(
              sp(4),
              sp(4),
              sp(4),
              sp(4) + media.padding.bottom,
            ),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(radius3xl),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: sp(3)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.driver != null
                            ? l.maintenanceDriversEdit
                            : l.maintenanceDriversAdd,
                        style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                      ),
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.commonClose,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: sp(9),
                          height: sp(9),
                          decoration: BoxDecoration(
                            color: p.backgroundElevated,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Ionicons.close,
                            size: 20,
                            color: p.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: sp(2)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 3,
                      children: [
                        AppFormField(
                          label: l.maintenanceDriversName,
                          controller: _name,
                          placeholder: l.maintenanceDriversNamePlaceholder,
                          textCapitalization: TextCapitalization.words,
                        ),
                        AppFormField(
                          label: l.maintenanceDriversPhone,
                          controller: _phone,
                          placeholder: '+1 555 0100',
                          keyboardType: TextInputType.phone,
                        ),
                        AppFormField(
                          label: l.maintenanceDriversEmail,
                          controller: _email,
                          placeholder: 'driver@example.com',
                          keyboardType: TextInputType.emailAddress,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: sp(3),
                          children: [
                            Expanded(
                              child: AppFormField(
                                label: l.maintenanceDriversLicenseNumber,
                                controller: _number,
                                placeholder: 'e.g. D1234567',
                                textCapitalization:
                                    TextCapitalization.characters,
                                mono: true,
                              ),
                            ),
                            Expanded(
                              child: AppFormField(
                                label: l.maintenanceDriversLicenseClass,
                                controller: _class,
                                placeholder: 'e.g. C',
                                textCapitalization:
                                    TextCapitalization.characters,
                                mono: true,
                              ),
                            ),
                          ],
                        ),
                        DateField(
                          label: l.maintenanceDriversLicenseExpiry,
                          value: _expiry,
                          onChanged: (v) => setState(() => _expiry = v),
                        ),
                        AppFormField(
                          label: l.maintenanceDriversNotes,
                          controller: _notes,
                          placeholder: l.maintenanceDriversNotesPlaceholder,
                          maxLines: 4,
                          minLines: 2,
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sp(4),
                            vertical: sp(3),
                          ),
                          decoration: BoxDecoration(
                            color: p.background,
                            border: Border.all(color: p.border),
                            borderRadius: BorderRadius.circular(radius2xl),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l.maintenanceDriversActive,
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.regular,
                                    p.foreground,
                                  ),
                                ),
                              ),
                              Switch(
                                value: _active,
                                onChanged: (v) => setState(() => _active = v),
                                activeTrackColor: p.brand,
                                inactiveTrackColor: p.border,
                                thumbColor: WidgetStatePropertyAll(
                                  p.foreground,
                                ),
                                trackOutlineColor: const WidgetStatePropertyAll(
                                  Color(0x00000000),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: sp(2)),
                  child: Row(
                    spacing: sp(2),
                    children: [
                      button(
                        l.commonCancel,
                        () => Navigator.of(context).pop(),
                        primary: false,
                      ),
                      button(
                        _saving ? l.commonSaving : l.commonSave,
                        _saving ? null : _save,
                        primary: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
