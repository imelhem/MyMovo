// Port of legacy-rn/src/components/segment-control.tsx: the Fuel / Expenses
// switch above the log lists.
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'card_segments.dart';

enum SegmentValue { fuel, expenses }

class SegmentControl extends StatelessWidget {
  const SegmentControl({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SegmentValue value;
  final ValueChanged<SegmentValue> onChanged;

  // App UI design: the chosen option as a card.
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CardSegments<SegmentValue>(
      options: [
        (SegmentValue.fuel, l.maintenanceQuickLogFuel),
        (SegmentValue.expenses, l.maintenanceQuickLogExpense),
      ],
      selected: value,
      onSelect: onChanged,
    );
  }
}
