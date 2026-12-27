// Port of legacy-rn/src/app/users.tsx: the App Lock switch, the owner's PIN
// card and PIN recovery. Legacy keeps the name, role and active fields in
// the dialog's draft but hides them (`display: none`), so only the PIN field
// shows; the draft still carries them through to the save, as legacy does.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/users/users.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/widgets/app_lock_pin_reset.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/inline_modal.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/tw.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _Draft {
  _Draft(this.user)
    : name = user.name,
      // A corrupt stored role has no privileges: fall back to the least
      // privileged role rather than to owner.
      role = user.role ?? UserRole.viewer,
      isActive = user.isActive;

  final AppUser user;
  final String name;
  final UserRole role;
  final bool isActive;
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  List<AppUser> _users = const [];
  _Draft? _draft;
  final _pin = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final users = await UserRepository(ref.read(databaseProvider)).list();
    if (mounted) setState(() => _users = users);
  }

  void _openEdit(AppUser user) {
    _pin.text = user.pin ?? '';
    setState(() => _draft = _Draft(user));
  }

  void _close() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _draft = null);
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null) return;
    final l = AppLocalizations.of(context);
    if (draft.name.trim().isEmpty) {
      await showAlert(
        context,
        l.commonValidationRequired,
        l.maintenanceUsersNameRequired,
      );
      return;
    }
    final pin = _pin.text.trim();
    await UserRepository(ref.read(databaseProvider)).update(
      draft.user.id,
      UserInput(
        name: draft.name.trim(),
        role: draft.role.name,
        pin: pin.isEmpty ? null : pin,
        isActive: draft.isActive,
      ),
    );
    if (!mounted) return;
    _close();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);

    if (!session.can(UserAction.manageUsers)) {
      return Scaffold(
        backgroundColor: p.background,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: Text(
              l.maintenanceUsersNoAccess,
              style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
            ),
          ),
        ),
      );
    }

    AppUser? owner = session.user;
    if (owner == null) {
      for (final u in _users) {
        if (u.isActive && u.role == UserRole.owner) {
          owner = u;
          break;
        }
      }
    }
    final hasPin = owner?.pin != null;

    return Scaffold(
      backgroundColor: p.background,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(4)),
                  child: ScreenHeader(
                    title: l.maintenanceUsersTitle,
                    backTo: '/settings',
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(2)),
                          child: _LockSwitch(
                            value: session.lockEnabled,
                            onChanged: (v) => ref
                                .read(sessionProvider.notifier)
                                .setLockEnabled(v),
                          ),
                        ),
                        // App UI design: a heading over the people, avatar rows.
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            sp(4),
                            sp(4),
                            sp(4),
                            sp(3),
                          ),
                          child: Semantics(
                            header: true,
                            child: Text(
                              l.maintenanceUsersSubtitle,
                              style: tw(
                                TwSize.lg,
                                TwWeight.bold,
                                p.foreground,
                              ).copyWith(fontSize: 20),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(4)),
                          child: Container(
                            padding: EdgeInsets.all(sp(4)),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: sp(3),
                              children: [
                                Row(
                                  spacing: sp(3),
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: p.brand,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        (owner?.name ?? l.maintenanceUsersOwner)
                                            .characters
                                            .first
                                            .toUpperCase(),
                                        style: tw(
                                          TwSize.base,
                                          TwWeight.bold,
                                          p.onBrand,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: sp(0.5),
                                        children: [
                                          Text(
                                            owner?.name ??
                                                l.maintenanceUsersOwner,
                                            style: tw(
                                              TwSize.base,
                                              TwWeight.bold,
                                              p.foreground,
                                            ).copyWith(fontSize: 17),
                                          ),
                                          Text(
                                            hasPin
                                                ? l.maintenanceUsersPinSet
                                                : l.maintenanceUsersNoPinSet,
                                            style: tw(
                                              TwSize.sm,
                                              TwWeight.regular,
                                              p.foreground,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                Pressed(
                                  opacity: 0.8,
                                  onTap: () {
                                    if (owner != null) _openEdit(owner);
                                  },
                                  child: Container(
                                    height: 48,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: p.brand,
                                        width: 1.5,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      hasPin
                                          ? l.maintenanceUsersChangePin
                                          : l.maintenanceUsersSetPin,
                                      style: tw(
                                        TwSize.base,
                                        TwWeight.semibold,
                                        p.brand,
                                      ),
                                    ),
                                  ),
                                ),
                                if (owner != null)
                                  AppLockPinReset(
                                    userId: owner.id,
                                    onReset: () => _refresh().catchError((_) {
                                      if (context.mounted) {
                                        showAlert(context, l.commonLoadFailed);
                                      }
                                    }),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        _RoleTable(),
                        if (session.lockEnabled)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              sp(4),
                              0,
                              sp(4),
                              sp(6),
                            ),
                            child: Pressed(
                              opacity: 0.8,
                              semanticLabel: l.maintenanceUsersSignOut,
                              onTap: () =>
                                  ref.read(sessionProvider.notifier).signOut(),
                              child: Container(
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: p.brand,
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: ExcludeSemantics(
                                  child: Text(
                                    l.maintenanceUsersSignOut,
                                    style: tw(
                                      TwSize.base,
                                      TwWeight.semibold,
                                      p.brand,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          InlineModal(
            visible: _draft != null,
            onRequestClose: _close,
            child: _PinDialog(pin: _pin, onCancel: _close, onSave: _save),
          ),
        ],
      ),
    );
  }
}

/// App UI design: what each role may do, read from the same permission
/// table the app enforces.
class _RoleTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final head = tw(TwSize.sm, TwWeight.semibold, p.foreground);
    Widget mark(bool yes) => Center(
      child: yes
          ? Icon(Ionicons.checkmark, size: 18, color: p.brand)
          : Text(
              '—',
              style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
            ),
    );
    final cols = [
      (l.commonAdd, UserAction.create),
      (l.commonEdit, UserAction.edit),
      (l.commonDelete, UserAction.delete),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3),
        children: [
          Semantics(
            header: true,
            child: Text(
              l.maintenanceUsersWhatRolesCan,
              style: tw(
                TwSize.lg,
                TwWeight.bold,
                p.foreground,
              ).copyWith(fontSize: 20),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(2)),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Table(
              columnWidths: const {0: FlexColumnWidth(1.6)},
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: sp(2.5)),
                      child: Text(l.maintenanceUsersRoleLabel, style: head),
                    ),
                    for (final (label, _) in cols)
                      Center(child: Text(label, style: head)),
                  ],
                ),
                for (final role in UserRole.values)
                  TableRow(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: p.background)),
                    ),
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: sp(3)),
                        child: Text(
                          userRoleLabel(l, role),
                          style: tw(TwSize.base, TwWeight.medium, p.foreground),
                        ),
                      ),
                      for (final (_, action) in cols) mark(can(role, action)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LockSwitch extends StatelessWidget {
  const _LockSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            margin: EdgeInsetsDirectional.only(end: sp(3)),
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Ionicons.lockClosedOutline, size: 20, color: p.brand),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(end: sp(3)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.maintenanceUsersLockApp,
                    style: tw(
                      TwSize.base,
                      TwWeight.bold,
                      p.foreground,
                    ).copyWith(fontSize: 17),
                  ),
                  Text(
                    l.maintenanceUsersLockHint,
                    style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                  ),
                ],
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: p.brand,
            inactiveTrackColor: p.border,
            thumbColor: WidgetStatePropertyAll(p.foreground),
            trackOutlineColor: const WidgetStatePropertyAll(Color(0x00000000)),
          ),
        ],
      ),
    );
  }
}

class _PinDialog extends StatelessWidget {
  const _PinDialog({
    required this.pin,
    required this.onCancel,
    required this.onSave,
  });

  final TextEditingController pin;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: sp(6),
        right: sp(6),
      ),
      child: Center(
        child: Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: sp(3)),
                child: Text(
                  l.maintenanceUsersAppLock,
                  style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: AppFormField(
                  label: l.maintenanceUsersPin,
                  controller: pin,
                  placeholder: l.maintenanceUsersPinPlaceholder,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  mono: true,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: sp(3)),
                child: Row(
                  spacing: sp(2),
                  children: [
                    Expanded(
                      child: Pressed(
                        opacity: 0.8,
                        onTap: onCancel,
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: sp(3)),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.backgroundElevated,
                            border: Border.all(color: p.border),
                            borderRadius: BorderRadius.circular(radius2xl),
                          ),
                          child: Text(
                            l.commonCancel,
                            style: tw(
                              TwSize.sm,
                              TwWeight.semibold,
                              p.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Pressed(
                        opacity: 0.9,
                        onTap: onSave,
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: sp(3)),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.brand,
                            borderRadius: BorderRadius.circular(radius2xl),
                          ),
                          child: Text(
                            l.commonSave,
                            style: tw(TwSize.sm, TwWeight.semibold, p.onBrand),
                          ),
                        ),
                      ),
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
