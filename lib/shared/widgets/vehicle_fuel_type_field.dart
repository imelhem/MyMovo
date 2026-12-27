// Port of legacy-rn/src/components/vehicle-fuel-type-field.tsx.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../labels.dart';
import '../log_form/form_chrome.dart';
import 'tw.dart';

/// The required fuel type, as a wrap of single-choice pills.
class VehicleFuelTypeField extends StatelessWidget {
  const VehicleFuelTypeField({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: sp(2),
      children: [
        Text.rich(
          TextSpan(
            text: '${l.vehiclesFormFuelType} ',
            children: [
              TextSpan(
                text: '*',
                style: TextStyle(color: p.danger),
              ),
            ],
          ),
          style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted),
        ),
        Semantics(
          label: l.vehiclesFormFuelType,
          container: true,
          child: PillWrap(
            children: [
              for (final option in vehicleFuelTypes)
                ChoicePill(
                  label: fuelTypeLabel(l, option),
                  active: option == value,
                  onTap: () => onChanged(option),
                ),
            ],
          ),
        ),
        if (error != null && error!.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: tw(TwSize.xs, TwWeight.regular, p.danger),
            ),
          ),
      ],
    );
  }
}
