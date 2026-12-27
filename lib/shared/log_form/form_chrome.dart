// The frame every legacy form screen repeats: a title row with a round close
// button (`px-4 pb-2 pt-4`), a scrolling `gap-4 p-4` column with 32px of
// bottom padding, and full-screen overlays (dialogs) on top.
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/form_fields.dart' show FieldGroup;
import '../widgets/tw.dart';
import '../widgets/vehicle_dropdown.dart' show DashedBorderPainter;

class FormScreen extends StatelessWidget {
  const FormScreen({
    super.key,
    required this.title,
    required this.children,
    this.overlays = const [],
    this.closeEnabled = true,
    this.actions = const [],
  });

  final String title;
  final List<Widget> children;
  final List<Widget> overlays;
  final bool closeEnabled;

  /// Header buttons before Close.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Semantics(
                          header: true,
                          child: Text(title, style: formTitleStyle(p)),
                        ),
                      ),
                      ...actions.map(
                        (a) => Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: sp(2),
                            end: sp(2),
                          ),
                          child: a,
                        ),
                      ),
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.commonClose,
                        onTap: closeEnabled ? () => context.popOrHome() : null,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: formCloseDecoration(p),
                          child: Icon(
                            Ionicons.close,
                            size: 22,
                            color: p.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.manual,
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Padding(
                      padding: EdgeInsets.all(sp(4)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: sp(4),
                        children: children,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...overlays,
        ],
      ),
    );
  }
}

/// App UI design: a form's title, 26px bold.
TextStyle formTitleStyle(AppPalette p) => TextStyle(
  fontSize: 26,
  height: 30 / 26,
  fontWeight: FontWeight.w700,
  color: p.foreground,
);

/// App UI design: the 44px rounded-square close button on the tinted page.
BoxDecoration formCloseDecoration(AppPalette p) =>
    BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14));

/// The save button: 56px, rounded 18 (App UI design).
class FormPrimaryButton extends StatelessWidget {
  const FormPrimaryButton({super.key, required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      opacity: 0.9,
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.symmetric(vertical: sp(3), horizontal: 18),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: tw(
            TwSize.base,
            TwWeight.medium,
            p.onBrand,
          ).copyWith(fontSize: 17),
        ),
      ),
    );
  }
}

/// App UI design: the figure a form adds up to, on the accent fill.
class FormTotalCard extends StatelessWidget {
  const FormTotalCard({
    super.key,
    required this.label,
    required this.value,
    this.valueKey,
  });

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.amberFill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: tw(
                TwSize.base,
                TwWeight.regular,
                p.onAmberFill,
              ).copyWith(fontSize: 16),
            ),
          ),
          Text(
            value,
            key: valueKey,
            style: tw(
              TwSize.base,
              TwWeight.medium,
              p.onAmberFill,
              mono: true,
            ).copyWith(fontSize: 30, height: 36 / 30),
          ),
        ],
      ),
    );
  }
}

/// A date field beside a time field, sharing one card.
class DateTimeRow extends StatelessWidget {
  const DateTimeRow({super.key, required this.date, required this.time});
  final Widget date;
  final Widget time;

  // App UI design: one card, date beside time.
  @override
  Widget build(BuildContext context) => FieldGroup(
    rows: [
      [date, time],
    ],
  );
}

/// The dashed "add a vehicle" button a form shows when there is no vehicle
/// (`rounded-2xl border border-dashed bg-card px-4 py-3`).
class AddVehicleButton extends StatelessWidget {
  const AddVehicleButton({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      opacity: 0.8,
      semanticLabel: label,
      onTap: () => context.openLegacy('/vehicle-form'),
      child: CustomPaint(
        foregroundPainter: DashedBorderPainter(p.border),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: ExcludeSemantics(
            child: Row(
              spacing: sp(3),
              children: [
                Icon(Ionicons.add, size: 20, color: p.brand),
                Expanded(
                  child: Text(
                    label,
                    style: tw(TwSize.base, TwWeight.medium, p.brand),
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

/// A radio chip, brand-filled when [active] (App UI design: borderless,
/// 44 high).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: active,
      child: Pressed(
        opacity: 1,
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: active ? p.brand : p.card,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Center(
            widthFactor: 1,
            child: ExcludeSemantics(
              child: Text(
                label,
                style: tw(
                  TwSize.base,
                  active ? TwWeight.semibold : TwWeight.medium,
                  active ? p.onBrand : p.foreground,
                ).copyWith(fontSize: 15),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A caption above [child] (App UI design: small, muted).
class LabeledGroup extends StatelessWidget {
  const LabeledGroup({
    super.key,
    required this.label,
    required this.child,
    this.error,
  });
  final String label;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        Text(label, style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted)),
        child,
        if (error != null)
          Text(error!, style: tw(TwSize.xs, TwWeight.regular, p.danger)),
      ],
    );
  }
}

/// `flex-row flex-wrap gap-2`.
class PillWrap extends StatelessWidget {
  const PillWrap({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}
