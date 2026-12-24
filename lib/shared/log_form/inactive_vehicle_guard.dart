// Port of legacy-rn/src/hooks/useInactiveVehicleGuard.tsx: checks the
// stored vehicle status on selection and again before creating any log.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../core/utils/read_timeout.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/sql.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/inline_modal.dart';
import '../widgets/tw.dart';

class InactiveVehicleGuard extends ChangeNotifier {
  /// [adding] is false when editing: historical logs stay editable for an
  /// inactive vehicle.
  InactiveVehicleGuard({required this.db, required this.adding});

  final AppDatabase db;
  final bool adding;

  int? _vehicleId;
  Vehicle? _inactive;
  var _busy = false;
  var _failed = false;
  var _missing = false;
  var _generation = 0;
  var _active = true;

  Vehicle? get inactive => _inactive;
  bool get busy => _busy;
  bool get failed => _failed;
  bool get missing => _missing;

  bool get visible =>
      adding &&
      (_missing ||
          _failed ||
          (_inactive != null && _inactive!.id == _vehicleId));

  void _notify() {
    if (_active) notifyListeners();
  }

  /// Call whenever the form's vehicle changes (legacy effect on vehicleId).
  void watchVehicle(int? vehicleId) {
    if (vehicleId == _vehicleId) return;
    _vehicleId = vehicleId;
    final request = ++_generation;
    _notify();
    if (!adding || vehicleId == null) return;
    readWithTimeout(VehicleRepository(db).byId(vehicleId)).then(
      (vehicle) {
        if (request != _generation) return;
        _inactive = vehicle != null && !vehicle.isActive ? vehicle : null;
        _missing = vehicle == null;
        _failed = false;
        _notify();
      },
      onError: (Object _) {
        if (request != _generation) return;
        _failed = true;
        _notify();
      },
    );
  }

  /// False (and the dialog shows) unless the vehicle exists and is active.
  Future<bool> ensureVehicleActive() async {
    if (!adding) return true;
    final id = _vehicleId;
    if (id == null) return false;
    try {
      final vehicle = await readWithTimeout(VehicleRepository(db).byId(id));
      _missing = vehicle == null;
      _failed = false;
      if (vehicle == null || !vehicle.isActive) {
        _inactive = vehicle;
        _notify();
        return false;
      }
      _notify();
      return true;
    } catch (_) {
      _failed = true;
      _notify();
      return false;
    }
  }

  Future<void> enable() async {
    final inactive = _inactive;
    if (inactive == null || inactive.id != _vehicleId || _busy) return;
    _busy = true;
    _failed = false;
    _notify();
    try {
      final changed = await db.customUpdate(
        'UPDATE vehicles SET is_active = 1 WHERE id = ?',
        variables: sqlArgs([inactive.id]),
      );
      if (changed != 1) throw StateError('Vehicle no longer exists');
      _inactive = null;
    } catch (_) {
      _failed = true;
    } finally {
      _busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    if (!_active) return;
    _active = false;
    super.dispose();
  }
}

class InactiveVehicleDialog extends StatelessWidget {
  const InactiveVehicleDialog({super.key, required this.guard, this.onClose});
  final InactiveVehicleGuard guard;

  /// Leaves the form (legacy `router.back()`).
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: guard,
    builder: (context, _) {
      final close = onClose ?? () => context.pop();
      return InlineModal(
        visible: guard.visible,
        barrier: const Color(0x80000000),
        onRequestClose: () {
          if (!guard.busy) close();
        },
        child: guard.visible ? _body(context, close) : const SizedBox.shrink(),
      );
    },
  );

  Widget _body(BuildContext context, VoidCallback close) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final inactive = guard.inactive;
    final failedNoVehicle = guard.missing || guard.failed;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sp(6)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(sp(6)),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius3xl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: sp(4),
              children: [
                Container(
                  width: sp(12),
                  height: sp(12),
                  decoration: BoxDecoration(
                    color: p.backgroundElevated,
                    borderRadius: BorderRadius.circular(radius2xl),
                  ),
                  child: Icon(
                    Ionicons.informationCircleOutline,
                    size: 30,
                    color: p.brand,
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    failedNoVehicle
                        ? l.commonError
                        : l.vehiclesInactiveLoggingTitle,
                    style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                  ),
                ),
                Text(
                  guard.missing
                      ? l.vehiclesInactiveLoggingMissing
                      : guard.failed && inactive == null
                      ? l.commonLoadFailed
                      : l.vehiclesInactiveLoggingMessage(
                          inactive?.displayName ?? '',
                        ),
                  style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
                ),
                if (guard.failed && inactive != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l.commonListSelectSaveFailed,
                      style: tw(TwSize.sm, TwWeight.regular, p.danger),
                    ),
                  ),
                Row(
                  spacing: sp(3),
                  children: [
                    Expanded(
                      child: Pressed(
                        onTap: guard.busy ? null : close,
                        child: Container(
                          constraints: BoxConstraints(minHeight: sp(12)),
                          alignment: Alignment.center,
                          padding: EdgeInsets.symmetric(vertical: sp(3)),
                          decoration: BoxDecoration(
                            border: Border.all(color: p.border),
                            borderRadius: BorderRadius.circular(radius2xl),
                          ),
                          child: Text(
                            l.commonClose,
                            style: tw(
                              TwSize.base,
                              TwWeight.semibold,
                              p.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (inactive != null)
                      Expanded(
                        child: Pressed(
                          onTap: guard.busy ? null : guard.enable,
                          child: Container(
                            constraints: BoxConstraints(minHeight: sp(12)),
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(
                              horizontal: sp(2),
                              vertical: sp(3),
                            ),
                            decoration: BoxDecoration(
                              color: p.brand,
                              borderRadius: BorderRadius.circular(radius2xl),
                            ),
                            child: Text(
                              l.vehiclesInactiveLoggingEnable,
                              textAlign: TextAlign.center,
                              style: tw(
                                TwSize.base,
                                TwWeight.semibold,
                                p.onBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
