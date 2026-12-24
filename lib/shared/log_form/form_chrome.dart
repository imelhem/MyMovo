// The frame every legacy form screen repeats: a title row with a round close
// button (`px-4 pb-2 pt-4`), a scrolling `gap-4 p-4` column with 32px of
// bottom padding, and full-screen overlays (dialogs) on top.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/tw.dart';

class FormScreen extends StatelessWidget {
  const FormScreen({
    super.key,
    required this.title,
    required this.children,
    this.overlays = const [],
    this.closeEnabled = true,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> overlays;
  final bool closeEnabled;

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
                          child: Text(
                            title,
                            style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                          ),
                        ),
                      ),
                      Pressed(
                        opacity: 0.7,
                        semanticLabel: l.commonClose,
                        onTap: closeEnabled ? () => context.pop() : null,
                        child: Container(
                          width: sp(10),
                          height: sp(10),
                          decoration: BoxDecoration(
                            color: p.backgroundElevated,
                            shape: BoxShape.circle,
                          ),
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

/// The legacy `rounded-2xl bg-brand py-4` save button.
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
        padding: EdgeInsets.symmetric(vertical: sp(4)),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Text(
          label,
          style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
        ),
      ),
    );
  }
}

/// A date field beside a time field (`flex-row gap-3`).
class DateTimeRow extends StatelessWidget {
  const DateTimeRow({super.key, required this.date, required this.time});
  final Widget date;
  final Widget time;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: sp(3),
    children: [
      Expanded(child: date),
      Expanded(child: time),
    ],
  );
}
