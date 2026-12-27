// Port of legacy-rn/src/components/safety-checks-panel.tsx: the safety
// check plans of one vehicle, with progress, "checked" and a configure
// dialog (log and day intervals, pause).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/mdi_icons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/js_number.dart';
import '../../data/safety/safety_checks.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

IconData _icon(String kind) => switch (kind) {
  'adblue' => MdiIcons.waterCheck,
  'tires' => MdiIcons.carTireAlert,
  'washer' => MdiIcons.carWindshield,
  _ => MdiIcons.carBrakeAlert,
};

/// `t('maintenance.safety.<kind>')`.
String safetyKindLabel(AppLocalizations l, String kind) => switch (kind) {
  'adblue' => l.maintenanceSafetyAdblue,
  'tires' => l.maintenanceSafetyTires,
  'washer' => l.maintenanceSafetyWasher,
  _ => l.maintenanceSafetyBrakes,
};

/// The check's glyph in a tinted `h-12 w-12 rounded-xl` tile, gently
/// pulsing (washer and tires also rock) unless motion is reduced.
class CheckIcon extends StatefulWidget {
  const CheckIcon({super.key, required this.kind, required this.color});
  final String kind;
  final Color color;

  @override
  State<CheckIcon> createState() => _CheckIconState();
}

class _CheckIconState extends State<CheckIcon>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress
        ..stop()
        ..value = 0;
    } else if (!_progress.isAnimating) {
      _progress.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final degrees = switch (widget.kind) {
      'washer' => 7.0,
      'tires' => 12.0,
      _ => 0.0,
    };
    final eased = CurvedAnimation(parent: _progress, curve: Curves.easeInOut);
    return Container(
      width: sp(12),
      height: sp(12),
      decoration: BoxDecoration(
        color: widget.color.withAlpha(0x20),
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      child: AnimatedBuilder(
        animation: eased,
        builder: (context, child) => Transform.rotate(
          angle:
              (-degrees + 2 * degrees * eased.value) * 3.141592653589793 / 180,
          child: Transform.scale(scale: 1 + 0.1 * eased.value, child: child),
        ),
        child: Icon(_icon(widget.kind), size: 29, color: widget.color),
      ),
    );
  }
}

class SafetyChecksPanel extends ConsumerWidget {
  const SafetyChecksPanel({
    super.key,
    required this.plans,
    required this.onChanged,
    required this.onLog,
    required this.canEdit,
  });

  final List<SafetyCheckPlan> plans;
  final Future<void> Function() onChanged;
  final ValueChanged<int> onLog;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (plans.isEmpty) return const SizedBox.shrink();
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(3),
      children: [
        // App UI design: the screen header carries the title; the subtitle,
        // the cards, then the guidance in a tinted note.
        Text(
          l.maintenanceSafetySubtitle,
          style: tw(TwSize.base, TwWeight.regular, p.foreground),
        ),
        for (final plan in plans) _planCard(context, ref, p, l, plan),
        Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.backgroundElevated,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(3),
            children: [
              Icon(Ionicons.documentTextOutline, size: 18, color: p.foreground),
              Expanded(
                child: Text(
                  l.maintenanceSafetyGuidance,
                  style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _planCard(
    BuildContext context,
    WidgetRef ref,
    AppPalette p,
    AppLocalizations l,
    SafetyCheckPlan plan,
  ) {
    final color = plan.due && plan.enabled
        ? p.amber
        : plan.kind == 'brakes'
        ? p.live
        : p.brand;
    final remaining = (plan.logInterval - plan.logsSinceCheck).clamp(
      0,
      1 << 31,
    );
    final name = safetyKindLabel(l, plan.kind);
    final fraction = (plan.logsSinceCheck / plan.logInterval).clamp(0.0, 1.0);
    final due = plan.due && plan.enabled;
    return Container(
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
              CheckIcon(kind: plan.kind, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      name,
                      style: tw(
                        TwSize.base,
                        TwWeight.bold,
                        p.foreground,
                      ).copyWith(fontSize: 17),
                    ),
                    Text(
                      l.maintenanceSafetyInterval(
                        plan.logInterval,
                        plan.dayInterval,
                      ),
                      style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                    ),
                  ],
                ),
              ),
              if (canEdit)
                Pressed(
                  opacity: 0.7,
                  semanticLabel: l.maintenanceSafetyConfigure(name),
                  onTap: () => _configure(context, ref, plan),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Ionicons.optionsOutline,
                      size: 20,
                      color: p.foregroundMuted,
                    ),
                  ),
                ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: p.backgroundElevated,
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: fraction,
                heightFactor: 1,
                child: ColoredBox(color: color),
              ),
            ),
          ),
          Row(
            spacing: sp(2),
            children: [
              Expanded(
                child: Text(
                  !plan.enabled
                      ? l.maintenanceSafetyPaused
                      : plan.due
                      ? l.maintenanceSafetyDue
                      : l.maintenanceSafetyRemaining(remaining, plan.dueDate),
                  style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                ),
              ),
              if (canEdit && plan.enabled && plan.reminderId != null)
                Pressed(
                  opacity: 0.7,
                  semanticLabel: '${l.maintenanceSafetyChecked}: $name',
                  onTap: () => onLog(plan.reminderId!),
                  // Filled when due, outlined otherwise.
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(horizontal: sp(5)),
                    decoration: BoxDecoration(
                      color: due ? p.brand : null,
                      border: due
                          ? null
                          : Border.all(color: p.brand, width: 1.5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        l.maintenanceSafetyChecked,
                        style: tw(
                          TwSize.base,
                          TwWeight.semibold,
                          due ? p.onBrand : p.brand,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _configure(
    BuildContext context,
    WidgetRef ref,
    SafetyCheckPlan plan,
  ) => showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (dialog, _, _) => _ConfigureDialog(
      plan: plan,
      repo: SafetyCheckRepository(ref.read(databaseProvider)),
      onChanged: onChanged,
    ),
  );
}

class _ConfigureDialog extends StatefulWidget {
  const _ConfigureDialog({
    required this.plan,
    required this.repo,
    required this.onChanged,
  });
  final SafetyCheckPlan plan;
  final SafetyCheckRepository repo;
  final Future<void> Function() onChanged;

  @override
  State<_ConfigureDialog> createState() => _ConfigureDialogState();
}

class _ConfigureDialogState extends State<_ConfigureDialog> {
  late final _logs = TextEditingController(text: '${widget.plan.logInterval}');
  late final _days = TextEditingController(text: '${widget.plan.dayInterval}');
  var _saving = false;
  var _error = false;

  @override
  void dispose() {
    _logs.dispose();
    _days.dispose();
    super.dispose();
  }

  /// JS `Number(text)` that must be an integer; anything else fails the
  /// repository's range check.
  int _int(String text) {
    final n = jsNumber(text);
    return n.isFinite && n == n.truncate() ? n.toInt() : -1;
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = false;
    });
    try {
      await work();
      await widget.onChanged();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final body = tw(TwSize.sm, TwWeight.regular, p.foreground);
    Widget input(String label, TextEditingController c) => Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        style: tw(TwSize.base, TwWeight.regular, p.foreground, mono: true),
        decoration: InputDecoration(
          isDense: true,
          constraints: BoxConstraints(minHeight: sp(12)),
          contentPadding: EdgeInsets.symmetric(
            horizontal: sp(4),
            vertical: sp(3.5),
          ),
          filled: true,
          fillColor: p.background,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusXl),
            borderSide: BorderSide(color: p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusXl),
            borderSide: BorderSide(color: p.border),
          ),
        ),
      ),
    );
    Widget button(String text, Color bg, Color fg, VoidCallback? onTap) =>
        Expanded(
          child: Pressed(
            opacity: 0.8,
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(minHeight: sp(12)),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(radiusXl),
              ),
              child: Text(text, style: tw(TwSize.base, TwWeight.semibold, fg)),
            ),
          ),
        );
    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(5)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: EdgeInsets.all(sp(5)),
                decoration: BoxDecoration(
                  color: p.card,
                  border: Border.all(color: p.border),
                  borderRadius: BorderRadius.circular(radius2xl),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    spacing: sp(4),
                    children: [
                      Text(
                        safetyKindLabel(l, widget.plan.kind),
                        style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                      ),
                      Text(
                        l.maintenanceSafetyFirst,
                        style: body.copyWith(color: p.foregroundMuted),
                      ),
                      Text(l.maintenanceSafetyLogsLabel, style: body),
                      input(l.maintenanceSafetyLogsLabel, _logs),
                      Text(l.maintenanceSafetyDaysLabel, style: body),
                      input(l.maintenanceSafetyDaysLabel, _days),
                      if (_error)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l.maintenanceSafetyInvalid,
                            style: body.copyWith(color: p.danger),
                          ),
                        ),
                      if (widget.plan.enabled)
                        Pressed(
                          opacity: 0.7,
                          onTap: _saving
                              ? null
                              : () => _run(
                                  () => widget.repo.pause(widget.plan.id),
                                ),
                          child: Container(
                            constraints: BoxConstraints(minHeight: sp(11)),
                            alignment: Alignment.center,
                            child: Text(
                              l.maintenanceSafetyPause,
                              style: body.copyWith(color: p.foregroundMuted),
                            ),
                          ),
                        ),
                      Row(
                        spacing: sp(3),
                        children: [
                          button(
                            l.commonCancel,
                            p.backgroundElevated,
                            p.foreground,
                            () => Navigator.of(context).pop(),
                          ),
                          button(
                            l.commonSave,
                            p.brand,
                            p.onBrand,
                            _saving
                                ? null
                                : () => _run(
                                    () => widget.repo.configure(
                                      widget.plan.id,
                                      _int(_logs.text),
                                      _int(_days.text),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
