// Port of legacy-rn/src/app/safety-checks.tsx: one vehicle's safety check
// plans, synced on every focus.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/safety/safety_checks.dart';
import '../../data/users/users.dart' show UserAction;
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/safety_checks_panel.dart';
import '../../shared/widgets/tw.dart';
import '../../shared/widgets/vehicle_dropdown.dart';
import '../../app/router.dart';

class SafetyChecksScreen extends ConsumerStatefulWidget {
  const SafetyChecksScreen({super.key, this.vehicleParam});
  final String? vehicleParam;

  @override
  ConsumerState<SafetyChecksScreen> createState() => _SafetyChecksState();
}

class _SafetyChecksState extends ConsumerState<SafetyChecksScreen>
    with FocusTask<SafetyChecksScreen> {
  /// Legacy `router.setParams({ vehicleId })`.
  late String? _vehicleParam = widget.vehicleParam;
  var _vehicles = <Vehicle>[];
  int? _selectedId;
  var _plans = <SafetyCheckPlan>[];
  var _syncFailed = false;

  @override
  String get focusPath => '/safety-checks';

  SafetyCheckRepository get _repo =>
      SafetyCheckRepository(ref.read(databaseProvider));

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    try {
      final list = await VehicleRepository(db).all();
      final saved = await ref.read(settingsRepositoryProvider).lastVehicleId();
      final param = _vehicleParam;
      final requested = param != null && param.isNotEmpty
          ? int.tryParse(param)
          : saved;
      final id =
          list.where((v) => v.id == requested).firstOrNull?.id ??
          list.firstOrNull?.id;
      final next = id == null ? <SafetyCheckPlan>[] : await _repo.sync(id);
      if (!isCurrent()) return;
      setState(() {
        _vehicles = list;
        _selectedId = id;
        _plans = next;
        _syncFailed = false;
      });
    } catch (_) {
      // Legacy shows its own message in the list, not the load error.
      if (isCurrent()) setState(() => _syncFailed = true);
    }
  }

  Future<void> _resync() async {
    final id = _selectedId;
    if (id == null) return;
    final next = await _repo.sync(id);
    if (mounted) setState(() => _plans = next);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final canCreate = ref.watch(
      sessionProvider.select((s) => s.can(UserAction.create)),
    );
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.all(sp(4)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.maintenanceSafetyTitle,
                        style: tw(
                          TwSize.x2l,
                          TwWeight.bold,
                          p.foreground,
                        ).copyWith(fontSize: 26),
                      ),
                    ),
                  ),
                  Pressed(
                    opacity: 0.7,
                    semanticLabel: l.commonClose,
                    onTap: () => context.popOrHome(),
                    child: Container(
                      width: sp(11),
                      height: sp(11),
                      decoration: BoxDecoration(
                        color: p.card,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Ionicons.close,
                        size: 24,
                        color: p.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (loading)
              Center(child: CircularProgressIndicator(color: p.brand))
            else
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  children: [
                    for (final (i, child) in [
                      VehicleDropdown(
                        vehicles: _vehicles,
                        selectedId: _selectedId,
                        onSelect: (id, _) {
                          _vehicleParam = '$id';
                          ref
                              .read(settingsRepositoryProvider)
                              .setLastVehicleId(id);
                          refresh();
                        },
                      ),
                      if (_syncFailed || failed)
                        Text(
                          l.commonLogValidationIssuesCheckFailed,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        )
                      else
                        SafetyChecksPanel(
                          plans: _plans,
                          canEdit: canCreate,
                          onChanged: _resync,
                          onLog: (id) async {
                            await _repo.complete(id);
                            await _resync();
                          },
                        ),
                      if (_vehicles.isEmpty)
                        Text(
                          l.maintenanceCreateVehicleFirst,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                    ].indexed)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 18),
                        child: child,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
