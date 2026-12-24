// Port of legacy-rn/src/components/vehicle-selector.tsx.
import 'package:material_ui/material_ui.dart';

import '../../data/vehicles/vehicles.dart';
import 'tw.dart';
import 'vehicle_dropdown.dart';

/// The vehicle dropdown with list padding; nothing when there are no
/// vehicles.
class VehicleSelector extends StatelessWidget {
  const VehicleSelector({
    super.key,
    required this.vehicles,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Vehicle> vehicles;
  final int? selectedId;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    if (vehicles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(3)),
      child: VehicleDropdown(
        vehicles: vehicles,
        selectedId: selectedId,
        onSelect: (id, _) => onSelect(id),
      ),
    );
  }
}
