// Port of legacy-rn/src/hooks/useVehicleDeletion.tsx: deleting a vehicle asks
// once, and a second time only when it has saved records.
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/photo.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/inline_modal.dart';
import '../widgets/tw.dart';

class VehicleDeletion extends ChangeNotifier {
  VehicleDeletion({
    required this.db,
    required this.onDeleted,
    this.documentRoot,
  });

  final AppDatabase db;

  /// Resolves the photo to delete when its stored path is stale (iOS).
  final Directory? Function()? documentRoot;
  final Future<void> Function() onDeleted;

  Vehicle? _vehicle;
  var _stage = 1;
  var _count = 0;
  var _busy = false;
  var _failed = false;
  var _active = true;

  Vehicle? get vehicle => _vehicle;
  int get stage => _stage;
  int get count => _count;
  bool get busy => _busy;
  bool get failed => _failed;

  void _notify() {
    if (_active) notifyListeners();
  }

  void requestDelete(Vehicle target) {
    if (_busy) return;
    _vehicle = target;
    _count = 0;
    _stage = 1;
    _failed = false;
    _notify();
  }

  void cancel() {
    if (_busy) return;
    _vehicle = null;
    _notify();
  }

  Future<void> confirm() async {
    final vehicle = _vehicle;
    if (vehicle == null || _busy) return;
    _busy = true;
    _failed = false;
    _notify();
    try {
      final repo = VehicleRepository(db);
      var deleted = false;
      await db.transaction(() async {
        final current = await repo.recordCount(vehicle.id);
        // Records added since the second prompt need a fresh confirmation.
        if (current > 0 && (_stage == 1 || current != _count)) {
          _count = current;
          _stage = 2;
          return;
        }
        await repo.delete(vehicle.id);
        deleted = true;
      });
      if (deleted) {
        removePhoto(vehicle.photoUri, documentRoot?.call());
        _vehicle = null;
        await onDeleted();
      }
    } catch (_) {
      _failed = true;
    } finally {
      _busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _active = false;
    super.dispose();
  }
}

class VehicleDeletionDialog extends StatelessWidget {
  const VehicleDeletionDialog({super.key, required this.deletion});
  final VehicleDeletion deletion;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: deletion,
    builder: (context, _) {
      final vehicle = deletion.vehicle;
      return InlineModal(
        visible: vehicle != null,
        onRequestClose: deletion.cancel,
        child: vehicle == null
            ? const SizedBox.shrink()
            : _body(context, vehicle),
      );
    },
  );

  Widget _body(BuildContext context, Vehicle vehicle) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final second = deletion.stage == 2;
    final busy = deletion.busy;
    Widget button(
      String text,
      Color bg,
      Color fg,
      VoidCallback onTap, {
      Color? border,
    }) => Semantics(
      button: true,
      enabled: !busy,
      child: Pressed(
        onTap: busy ? null : onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: sp(12)),
          alignment: Alignment.center,
          padding: EdgeInsets.all(sp(3)),
          decoration: BoxDecoration(
            color: bg,
            border: border != null ? Border.all(color: border) : null,
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          child: Text(
            text,
            // No size class: RN's default 14px, which is text-base.
            style: tw(TwSize.base, TwWeight.semibold, fg),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.all(sp(6)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 32 * twRem),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(sp(5)),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius3xl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(4),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    second
                        ? l.vehiclesDeleteConfirmAgain
                        : l.vehiclesDeleteVehicle,
                    style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                  ),
                ),
                Text(
                  second
                      ? l.vehiclesDeleteWithRecords(
                          vehicle.displayName,
                          deletion.count,
                        )
                      : l.vehiclesDeleteFirstPrompt(vehicle.displayName),
                  style: tw(TwSize.base, TwWeight.regular, p.foreground),
                ),
                if (second)
                  Text(
                    l.vehiclesDeleteIrreversible,
                    style: tw(TwSize.sm, TwWeight.semibold, p.danger),
                  ),
                if (deletion.failed)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l.vehiclesDeleteFailed,
                      style: tw(TwSize.sm, TwWeight.regular, p.danger),
                    ),
                  ),
                button(
                  l.commonCancel,
                  p.background,
                  p.foreground,
                  deletion.cancel,
                  border: p.border,
                ),
                button(
                  busy
                      ? l.commonSaving
                      : second
                      ? l.vehiclesDeleteAllRecords
                      : l.vehiclesDeleteVehicle,
                  p.danger,
                  Colors.white,
                  deletion.confirm,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
