// Port of legacy-rn/src/components/logs-scaffold.tsx: the frame shared by the
// fuel and expense lists.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import 'screen_header.dart';
import 'segment_control.dart';
import 'tw.dart';
import 'vehicle_selector.dart';

class LogsScaffold extends StatelessWidget {
  const LogsScaffold({
    super.key,
    required this.segment,
    required this.onSegmentChanged,
    required this.onAdd,
    required this.vehicles,
    required this.selectedVehicleId,
    required this.onVehicleSelect,
    required this.child,
  });

  final SegmentValue segment;
  final ValueChanged<SegmentValue> onSegmentChanged;
  final VoidCallback onAdd;
  final List<Vehicle> vehicles;
  final int? selectedVehicleId;
  final ValueChanged<int> onVehicleSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // App UI design: title and "+ Add" on top, the segment below.
                Padding(
                  padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(3)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            AppLocalizations.of(context).commonTabsLogs,
                            style: tw(
                              TwSize.base,
                              TwWeight.bold,
                              p.foreground,
                            ).copyWith(fontSize: 26, height: 30 / 26),
                          ),
                        ),
                      ),
                      HeaderAddButton(onTap: onAdd),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(2)),
                  child: SegmentControl(
                    value: segment,
                    onChanged: onSegmentChanged,
                  ),
                ),
                VehicleSelector(
                  vehicles: vehicles,
                  selectedId: selectedVehicleId,
                  onSelect: onVehicleSelect,
                ),
                Expanded(child: child),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
