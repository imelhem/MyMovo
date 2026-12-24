// Port of legacy-rn/src/components/segment-control.tsx: the Fuel / Expenses
// switch above the log lists.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

enum SegmentValue { fuel, expenses }

class SegmentControl extends StatelessWidget {
  const SegmentControl({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SegmentValue value;
  final ValueChanged<SegmentValue> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Container(
      padding: EdgeInsets.all(sp(1)),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      child: Row(
        spacing: sp(1),
        children: [
          for (final (option, label) in [
            (SegmentValue.fuel, l.maintenanceQuickLogFuel),
            (SegmentValue.expenses, l.maintenanceQuickLogExpense),
          ])
            Expanded(
              child: Semantics(
                selected: option == value,
                child: Pressed(
                  opacity: 1,
                  semanticLabel: label,
                  onTap: () => onChanged(option),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: sp(2)),
                    decoration: BoxDecoration(
                      color: option == value ? p.brand : null,
                      borderRadius: BorderRadius.circular(radiusLg),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: tw(
                          TwSize.sm,
                          option == value
                              ? TwWeight.semibold
                              : TwWeight.regular,
                          option == value ? p.onBrand : p.foregroundMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
