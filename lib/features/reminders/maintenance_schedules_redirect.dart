// Port of legacy-rn/src/app/maintenance-schedules.tsx: old links now open
// the Reminders & Services workspace, keeping `vehicleId`.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class MaintenanceSchedulesRedirect extends StatefulWidget {
  const MaintenanceSchedulesRedirect({super.key, this.vehicleParam});
  final String? vehicleParam;

  /// Where the redirect goes.
  static String target(String? vehicleId) =>
      vehicleId != null && vehicleId.isNotEmpty
      ? '/maintenance/reminders?vehicleId=${Uri.encodeQueryComponent(vehicleId)}'
      : '/maintenance/reminders';

  @override
  State<MaintenanceSchedulesRedirect> createState() => _RedirectState();
}

class _RedirectState extends State<MaintenanceSchedulesRedirect> {
  @override
  void initState() {
    super.initState();
    // Legacy `<Redirect>` replaces this entry; the target is a tab, so
    // going there drops the pushed route as well.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go(MaintenanceSchedulesRedirect.target(widget.vehicleParam));
      }
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
