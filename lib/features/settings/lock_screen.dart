// Port of legacy-rn/src/app/lock.tsx: pick a profile, enter its PIN, and
// resume where the router's lock redirect came from (a validated widget
// destination, else home).
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/widget_navigation.dart';
import '../../data/users/users.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/app_lock_pin_reset.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/tw.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, this.widgetReturnTo});

  final String? widgetReturnTo;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  List<AppUser> _users = const [];
  int? _selectedId;
  final _pin = TextEditingController();
  String? _error;
  int _loads = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final load = ++_loads;
    final list = await UserRepository(ref.read(databaseProvider)).list();
    if (!mounted || load != _loads) return;
    final usable = [
      for (final u in list)
        if (u.isActive) u,
    ];
    setState(() {
      _users = usable;
      _selectedId ??= usable.isEmpty ? null : usable.first.id;
    });
  }

  AppUser? get _selected {
    for (final u in _users) {
      if (u.id == _selectedId) return u;
    }
    return null;
  }

  Future<void> _unlock() async {
    final id = _selectedId;
    if (id == null) return;
    final l = AppLocalizations.of(context);
    final ok = await ref
        .read(sessionProvider.notifier)
        .signIn(id, _pin.text.trim());
    if (!mounted) return;
    _pin.clear();
    if (!ok) {
      setState(() => _error = l.maintenanceLockWrongPin);
      return;
    }
    setState(() => _error = null);
    context.go(validatedWidgetReturnPath(widget.widgetReturnTo) ?? '/');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    ref.listen(sessionProvider.select((s) => s.lockEnabled), (_, enabled) {
      if (!enabled) context.go('/');
    });
    if (!session.lockEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !ref.read(sessionProvider).lockEnabled) {
          context.go('/');
        }
      });
    }
    if (!session.locked) {
      return Scaffold(backgroundColor: p.background);
    }
    final selected = _selected;
    final needsPin = selected?.pin != null;

    final on = p.onBrand;
    // App UI design: the lock on the brand fill: wordmark, profiles in a
    // row, PIN dots over a keypad, a white Unlock.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: p.brand,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: sp(6), bottom: sp(5)),
                  child: Column(
                    spacing: sp(2),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/mymovo-icon.png',
                          width: 56,
                          height: 56,
                          fit: BoxFit.contain,
                        ),
                      ),
                      AppBrandTitle(
                        onFill: true,
                        textAlign: TextAlign.center,
                        style: tw(TwSize.x2l, TwWeight.bold, on),
                      ),
                      BrandText(
                        l.commonAppSlogan.toUpperCase(),
                        style: tw(
                          TwSize.xs,
                          TwWeight.regular,
                          on.withValues(alpha: 0.8),
                          mono: true,
                        ).copyWith(letterSpacing: TwSize.xs.size * 0.1),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: sp(2)),
                        child: BrandText(
                          l.maintenanceLockSubtitle,
                          textAlign: TextAlign.center,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            on,
                          ).copyWith(fontSize: 17),
                        ),
                      ),
                    ],
                  ),
                ),
                LayoutBuilder(
                  builder: (context, box) {
                    final perRow = _users.length.clamp(1, 3);
                    final width = (box.maxWidth - 12 * (perRow - 1)) / perRow;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final user in _users)
                          SizedBox(
                            width: width,
                            child: _UserRow(
                              user: user,
                              active: user.id == _selectedId,
                              onTap: () => setState(() {
                                _selectedId = user.id;
                                _pin.clear();
                                _error = null;
                              }),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (needsPin)
                  Padding(
                    padding: EdgeInsets.only(top: sp(8)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: sp(3),
                      children: [
                        _PinInput(
                          controller: _pin,
                          label: l.maintenanceLockPin,
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                          onSubmitted: (_) => _unlock(),
                        ),
                        if (_error != null)
                          Semantics(
                            liveRegion: true,
                            child: BrandText(
                              _error!,
                              textAlign: TextAlign.center,
                              style: tw(TwSize.sm, TwWeight.semibold, on),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.only(top: sp(3)),
                          child: _Keypad(
                            deleteLabel: l.commonDelete,
                            onDigit: (d) {
                              _pin.text = '${_pin.text}$d';
                              if (_error != null) setState(() => _error = null);
                            },
                            onDelete: () {
                              final t = _pin.text;
                              if (t.isNotEmpty) {
                                _pin.text = t.substring(0, t.length - 1);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.only(top: sp(8)),
                  child: Pressed(
                    opacity: 0.9,
                    onTap: _unlock,
                    semanticLabel: l.maintenanceLockUnlock,
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: sp(4) + 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: BrandText(
                        l.maintenanceLockUnlock,
                        style: tw(
                          TwSize.base,
                          TwWeight.bold,
                          p.brand,
                        ).copyWith(fontSize: 17),
                      ),
                    ),
                  ),
                ),
                if (selected?.role == UserRole.owner)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: AppLockPinReset(
                      key: ValueKey(selected!.id),
                      userId: selected.id,
                      color: on,
                      onReset: () {
                        _pin.clear();
                        setState(() => _error = null);
                        _load();
                      },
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

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.active,
    required this.onTap,
  });

  final AppUser user;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: active,
      child: Pressed(
        onTap: onTap,
        semanticLabel: user.name,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
          decoration: BoxDecoration(
            color: active ? p.card : Colors.black.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              BrandText(
                user.name,
                style: tw(
                  TwSize.base,
                  TwWeight.bold,
                  active ? p.foreground : p.onBrand,
                ).copyWith(fontSize: 17),
              ),
              BrandText(
                userRoleLabel(l, user.role),
                style: tw(
                  TwSize.sm,
                  TwWeight.medium,
                  active ? p.foreground : p.onBrand,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The lock's number pad: digits, and Delete beside the zero.
class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.deleteLabel,
    required this.onDigit,
    required this.onDelete,
  });

  final String deleteLabel;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget key(String digit) => Expanded(
      child: Pressed(
        opacity: 0.8,
        semanticLabel: digit,
        onTap: () => onDigit(digit),
        child: Container(
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            digit,
            style: tw(TwSize.x2l, TwWeight.semibold, p.foreground, mono: true),
          ),
        ),
      ),
    );
    Widget row(List<Widget> keys) => Row(spacing: 12, children: keys);
    return Directionality(
      // Digits keep phone-pad order in every language.
      textDirection: TextDirection.ltr,
      child: Column(
        spacing: 12,
        children: [
          row([key('1'), key('2'), key('3')]),
          row([key('4'), key('5'), key('6')]),
          row([key('7'), key('8'), key('9')]),
          row([
            const Expanded(child: SizedBox()),
            key('0'),
            Expanded(
              child: Pressed(
                opacity: 0.7,
                semanticLabel: deleteLabel,
                onTap: onDelete,
                child: SizedBox(
                  height: 64,
                  child: Center(
                    child: BrandText(
                      deleteLabel,
                      style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _PinInput extends StatelessWidget {
  const _PinInput({
    required this.controller,
    required this.label,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // The field stays for hardware keyboards and screen readers; the
    // keypad types into it, so the soft keyboard is off.
    return SizedBox(
      height: 28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: 0,
            child: Semantics(
              label: label,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                obscureText: true,
                keyboardType: TextInputType.none,
                showCursor: false,
                decoration: const InputDecoration.collapsed(hintText: ''),
              ),
            ),
          ),
          IgnorePointer(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final n = controller.text.length;
                final slots = n > 4 ? n : 4;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 22,
                  children: [
                    for (var i = 0; i < slots; i++)
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: i < n ? p.onBrand : null,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.onBrand, width: 2.5),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
