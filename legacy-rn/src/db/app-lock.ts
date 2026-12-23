import type { SQLiteDatabase } from 'expo-sqlite';
import { getUserById } from '@/db/users';
import { verifyDeviceOwner } from '@/services/device-owner-auth';

export type PinResetResult =
  | 'reset'
  | 'invalidPin'
  | 'pinMismatch'
  | 'unavailable'
  | 'cancelled'
  | 'notOwner';

/** Only an active Owner can recover a PIN, after OS device-owner verification. */
export async function resetOwnerPin(
  db: SQLiteDatabase,
  userId: number,
  pin: string,
  confirmation: string,
  prompt: string,
): Promise<PinResetResult> {
  if (!/^\d{4,12}$/.test(pin)) return 'invalidPin';
  if (pin !== confirmation) return 'pinMismatch';
  const user = await getUserById(db, userId);
  if (!user?.isActive || user.role !== 'owner') return 'notOwner';
  const verified = await verifyDeviceOwner(prompt);
  if (verified !== 'verified') return verified;
  // Recheck role/status in the write: the OS prompt can stay open while data changes.
  const result = await db.runAsync(
    "UPDATE users SET pin = ? WHERE id = ? AND role = 'owner' AND is_active = 1",
    pin,
    userId,
  );
  return result.changes === 1 ? 'reset' : 'notOwner';
}
