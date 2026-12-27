// Port of legacy-rn/src/components/app-lock-pin-reset.tsx: the "Reset PIN"
// link and its dialog, shared by /users and /lock. The reset itself is
// `SessionController.resetPin`, which asks the OS to verify the device owner.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/users/app_lock.dart';
import '../../l10n/gen/app_localizations.dart';
import '../alert.dart';
import 'brand_text.dart';
import 'tw.dart';

String pinResetMessage(AppLocalizations l, PinResetResult result) =>
    switch (result) {
      PinResetResult.invalidPin => l.maintenanceLockInvalidPin,
      PinResetResult.pinMismatch => l.maintenanceLockPinMismatch,
      PinResetResult.unavailable => l.maintenanceLockUnavailable,
      PinResetResult.cancelled => l.maintenanceLockCancelled,
      PinResetResult.notOwner => l.maintenanceLockNotOwner,
      PinResetResult.reset => l.maintenanceLockResetSuccess,
    };

class AppLockPinReset extends ConsumerWidget {
  const AppLockPinReset({
    super.key,
    required this.userId,
    this.onReset,
    this.color,
  });

  final int userId;
  final VoidCallback? onReset;

  /// The link colour; brand when null.
  final Color? color;

  Future<void> _open(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final reset = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (_, _, _) => _PinResetDialog(userId: userId),
    );
    if (reset != true || !context.mounted) return;
    onReset?.call();
    await showAlert(context, l.maintenanceLockResetSuccess);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(top: sp(4)),
      child: Pressed(
        onTap: () => _open(context),
        semanticLabel: l.maintenanceLockResetPin,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: sp(3)),
          child: Center(
            child: BrandText(
              l.maintenanceLockResetPin,
              style: tw(TwSize.base, TwWeight.medium, color ?? p.brand),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinResetDialog extends ConsumerStatefulWidget {
  const _PinResetDialog({required this.userId});

  final int userId;

  @override
  ConsumerState<_PinResetDialog> createState() => _PinResetDialogState();
}

class _PinResetDialogState extends ConsumerState<_PinResetDialog> {
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();
  final _confirmFocus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    _confirmation.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  /// Closing drops both secrets with the dialog state.
  void _close([bool reset = false]) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(reset);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(sessionProvider.notifier)
          .resetPin(
            widget.userId,
            _pin.text,
            _confirmation.text,
            l.maintenanceLockResetPrompt,
          );
      if (!mounted) return;
      if (result == PinResetResult.reset) {
        _close(true);
        return;
      }
      setState(() => _error = pinResetMessage(l, result));
    } catch (_) {
      if (mounted) setState(() => _error = l.maintenanceLockResetFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required bool next,
  }) {
    final p = context.palette;
    final style = tw(TwSize.lg, TwWeight.regular, p.foreground, mono: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1),
      children: [
        ExcludeSemantics(
          child: BrandText(
            label,
            style: tw(TwSize.sm, TwWeight.medium, p.foreground),
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Semantics(
            label: label,
            textField: true,
            child: TextField(
              controller: controller,
              focusNode: next ? null : _confirmFocus,
              readOnly: _busy,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [LengthLimitingTextInputFormatter(12)],
              textInputAction: next
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: (_) {
                if (next) _confirmFocus.requestFocus();
              },
              style: style,
              cursorColor: p.brand,
              decoration: InputDecoration.collapsed(
                hintText: '••••',
                hintStyle: style.copyWith(color: p.foregroundMuted),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    return PopScope(
      // The device Back action closes the dialog, unless a reset is running.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(
          top: media.padding.top + sp(4),
          bottom: media.viewInsets.bottom,
          left: sp(4),
          right: sp(4),
        ),
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              decoration: BoxDecoration(
                color: p.card,
                border: Border.all(color: p.border),
                borderRadius: BorderRadius.circular(radius3xl),
              ),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  media.padding.bottom > 20 ? media.padding.bottom : 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    Semantics(
                      header: true,
                      child: BrandText(
                        l.maintenanceUsersAppLock,
                        style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                      ),
                    ),
                    BrandText(
                      l.maintenanceLockResetHint,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                    ),
                    _field(l.maintenanceLockNewPin, _pin, next: true),
                    _field(
                      l.maintenanceLockConfirmPin,
                      _confirmation,
                      next: false,
                    ),
                    if (_error != null)
                      Semantics(
                        liveRegion: true,
                        child: BrandText(
                          _error!,
                          style: tw(TwSize.sm, TwWeight.regular, p.danger),
                        ),
                      ),
                    // RN's flex row stretches both buttons to the taller one.
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: sp(3),
                        children: [
                          Expanded(
                            child: Pressed(
                              onTap: _busy ? null : _close,
                              semanticLabel: l.commonCancel,
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: sp(3)),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border.all(color: p.border),
                                  borderRadius: BorderRadius.circular(radiusXl),
                                ),
                                child: BrandText(
                                  l.commonCancel,
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.medium,
                                    p.foreground,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Pressed(
                              onTap: _busy ? null : _submit,
                              semanticLabel: l.maintenanceLockResetPin,
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: sp(3)),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.brand,
                                  borderRadius: BorderRadius.circular(radiusXl),
                                ),
                                child: BrandText(
                                  _busy
                                      ? l.maintenanceLockVerifying
                                      : l.maintenanceLockResetPin,
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.semibold,
                                    p.onBrand,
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
