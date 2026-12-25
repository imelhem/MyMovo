// Port of legacy-rn/src/components/safety-check-popup.tsx: the once-per-app-
// session prompt for a due safety check, shown over the Garage.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/safety/safety_checks.dart';
import '../../data/users/users.dart';
import '../../l10n/gen/app_localizations.dart';
import 'safety_checks_panel.dart';
import 'tw.dart';

/// One prompt across dashboard visits and vehicle switches in this app
/// session, as legacy's module-level flag.
bool _promptedThisSession = false;

@visibleForTesting
void resetSafetyPromptSession() => _promptedThisSession = false;

/// Legacy's focus effect: when [enabled], the user may edit and nothing was
/// prompted yet this session, shows the first due, unsnoozed check for
/// [vehicleId]. Errors are swallowed, as legacy's `.catch(() => {})`.
Future<void> maybeShowSafetyCheckPrompt(
  BuildContext context,
  WidgetRef ref, {
  required int? vehicleId,
  bool enabled = true,
}) async {
  if (!enabled ||
      vehicleId == null ||
      _promptedThisSession ||
      !ref.read(sessionProvider).can(UserAction.edit)) {
    return;
  }
  final SafetyCheckPlan? plan;
  try {
    plan = await SafetyCheckRepository(ref.read(databaseProvider))
        .duePrompt(vehicleId);
  } catch (_) {
    return;
  }
  if (plan == null || _promptedThisSession || !context.mounted) return;
  _promptedThisSession = true;
  final reduced = MediaQuery.disableAnimationsOf(context);
  final openSettings = await showGeneralDialog<bool>(
    context: context,
    // RN Modal: an outside tap does nothing; Back means "later".
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    transitionDuration: reduced
        ? Duration.zero
        : const Duration(milliseconds: 300),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (_, _, _) => SafetyCheckPrompt(plan: plan!),
  );
  if (openSettings == true && context.mounted) {
    context.openLegacy('/safety-checks?vehicleId=${plan.vehicleId}');
  }
}

/// The dialog body. Pops `true` when the user chose Settings.
class SafetyCheckPrompt extends ConsumerStatefulWidget {
  const SafetyCheckPrompt({super.key, required this.plan});
  final SafetyCheckPlan plan;

  @override
  ConsumerState<SafetyCheckPrompt> createState() => _SafetyCheckPromptState();
}

enum _Action { checked, later, settings }

class _SafetyCheckPromptState extends ConsumerState<SafetyCheckPrompt> {
  var _busy = false;
  var _failed = false;

  Future<void> _act(_Action action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final repo = SafetyCheckRepository(ref.read(databaseProvider));
    final plan = widget.plan;
    try {
      if (action == _Action.checked && plan.reminderId != null) {
        await repo.complete(plan.reminderId!);
      } else {
        await repo.snoozePrompt(plan.id);
      }
      if (mounted) Navigator.of(context).pop(action == _Action.settings);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _prompt(AppLocalizations l) => switch (widget.plan.kind) {
    'adblue' => l.maintenanceSafetyPromptAdblue,
    'tires' => l.maintenanceSafetyPromptTires,
    'washer' => l.maintenanceSafetyPromptWasher,
    _ => l.maintenanceSafetyPromptBrakes,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final kind = widget.plan.kind;

    Widget secondary(String label, Color color, _Action action) => Expanded(
      child: Pressed(
        onTap: _busy ? null : () => _act(action),
        opacity: 1,
        child: Container(
          constraints: BoxConstraints(minHeight: sp(12)),
          padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.backgroundElevated,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: tw(TwSize.sm, TwWeight.medium, color),
          ),
        ),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _act(_Action.later);
      },
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(6)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Material(
              color: p.card,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: p.border),
                borderRadius: BorderRadius.circular(radius3xl),
              ),
              child: Padding(
                padding: EdgeInsets.all(sp(6)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: sp(5),
                  children: [
                    Center(
                      child: CheckIcon(kind: kind, color: p.brand),
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        safetyKindLabel(l, kind),
                        textAlign: TextAlign.center,
                        style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                      ),
                    ),
                    Text(
                      _prompt(l),
                      textAlign: TextAlign.center,
                      style: tw(
                        TwSize.base,
                        TwWeight.regular,
                        p.foregroundMuted,
                      ),
                    ),
                    if (_failed)
                      Text(
                        l.commonListSelectSaveFailed,
                        style: tw(TwSize.sm, TwWeight.regular, p.danger),
                      ),
                    Pressed(
                      onTap: _busy ? null : () => _act(_Action.checked),
                      opacity: 1,
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: sp(4)),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(radius2xl),
                        ),
                        child: Text(
                          l.maintenanceSafetyChecked,
                          style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                        ),
                      ),
                    ),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: sp(3),
                        children: [
                          secondary(l.settingsTitle, p.brand, _Action.settings),
                          secondary(
                            l.maintenanceSafetyLater,
                            p.foreground,
                            _Action.later,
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
