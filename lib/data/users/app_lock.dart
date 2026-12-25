// Port of legacy-rn/src/db/app-lock.ts: only an active Owner can recover a
// PIN, after OS device-owner verification.
import '../../core/services/device_owner_auth.dart';
import '../db/database.dart';
import '../sql.dart';
import 'users.dart';

/// Legacy `PinResetResult`; the names double as the
/// `maintenance.lock.<result>` message keys.
enum PinResetResult {
  reset,
  invalidPin,
  pinMismatch,
  unavailable,
  cancelled,
  notOwner,
}

final _pinPattern = RegExp(r'^\d{4,12}$');

Future<PinResetResult> resetOwnerPin(
  AppDatabase db,
  int userId,
  String pin,
  String confirmation,
  String prompt,
  Future<DeviceOwnerAuthResult> Function(String prompt) verify,
) async {
  if (!_pinPattern.hasMatch(pin)) return PinResetResult.invalidPin;
  if (pin != confirmation) return PinResetResult.pinMismatch;
  final user = await UserRepository(db).byId(userId);
  if (user == null || !user.isActive || user.role != UserRole.owner) {
    return PinResetResult.notOwner;
  }
  switch (await verify(prompt)) {
    case DeviceOwnerAuthResult.unavailable:
      return PinResetResult.unavailable;
    case DeviceOwnerAuthResult.cancelled:
      return PinResetResult.cancelled;
    case DeviceOwnerAuthResult.verified:
      break;
  }
  // Recheck role and status in the write: the OS prompt can stay open while
  // the data changes.
  final changes = await db.customUpdate(
    "UPDATE users SET pin = ? WHERE id = ? AND role = 'owner' AND is_active = 1",
    variables: sqlArgs([pin, userId]),
  );
  return changes == 1 ? PinResetResult.reset : PinResetResult.notOwner;
}
