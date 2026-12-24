// Port of legacy-rn/src/components/vehicle-fuel-type-field.tsx.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../labels.dart';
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
      spacing: sp(1.5),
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
          style: tw(TwSize.sm, TwWeight.medium, p.foreground),
        ),
        Semantics(
          label: l.vehiclesFormFuelType,
          container: true,
          child: Wrap(
            spacing: sp(2),
            runSpacing: sp(2),
            children: [
              for (final option in vehicleFuelTypes)
                _pill(p, fuelTypeLabel(l, option), option == value, () {
                  onChanged(option);
                }),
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

  Widget _pill(AppPalette p, String label, bool active, VoidCallback onTap) =>
      Semantics(
        inMutuallyExclusiveGroup: true,
        checked: active,
        child: Pressed(
          semanticLabel: label,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(1.5)),
            decoration: BoxDecoration(
              color: active ? p.brand : p.card,
              border: Border.all(
                color: active
                    ? p.brand
                    : error != null
                    ? p.danger
                    : p.border,
              ),
              borderRadius: BorderRadius.circular(9999),
            ),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: tw(
                  TwSize.sm,
                  active ? TwWeight.semibold : TwWeight.regular,
                  active ? p.onBrand : p.foreground,
                ),
              ),
            ),
          ),
        ),
      );
}
