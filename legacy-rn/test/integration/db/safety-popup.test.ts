import { beforeEach, afterEach, it, expect } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import {
  syncSafetyChecks,
  completeSafetyCheck,
  dueSafetyPrompt,
  snoozeSafetyPrompt,
} from '@/db/safetyChecks';
import {
  getActiveReminders,
  getReminders,
  createReminder,
} from '@/db/reminders';
import { loadActivity } from '@/db/activity';
import { todayISO } from '@/utils/date';
let db: TestDatabase;
let vehicle: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicle = await seedVehicle(db);
});
afterEach(async () => closeTestDatabase(db));
it('hides generated checks from reminder lists and history while preserving manual reminders', async () => {
  await syncSafetyChecks(db, vehicle);
  await createReminder(db, {
    vehicleId: vehicle,
    title: 'My tire appointment',
    dueDate: todayISO(),
  });
  expect(
    (await getActiveReminders(db, vehicle)).map((row) => row.title),
  ).toEqual(['My tire appointment']);
  expect((await getReminders(db, vehicle)).map((row) => row.title)).toEqual([
    'My tire appointment',
  ]);
  const activity = await loadActivity(db, vehicle);
  expect(activity.filter((item) => item.kind === 'reminder')).toHaveLength(1);
});
it('persists a 24-hour snooze and completion resets counters without adding a log', async () => {
  const plans = await syncSafetyChecks(db, vehicle);
  await db.runAsync(
    "UPDATE safety_check_plans SET last_checked_at='2020-01-01', enabled=0 WHERE vehicle_id=?",
    vehicle,
  );
  await db.runAsync(
    'UPDATE safety_check_plans SET enabled=1 WHERE id=?',
    plans[0].id,
  );
  const now = Date.now();
  const prompt = await dueSafetyPrompt(db, vehicle, now);
  expect(prompt?.id).toBe(plans[0].id);
  await snoozeSafetyPrompt(db, plans[0].id, now);
  expect(await dueSafetyPrompt(db, vehicle, now + 1000)).toBeNull();
  expect((await dueSafetyPrompt(db, vehicle, now + 86400001))?.id).toBe(
    plans[0].id,
  );
  await completeSafetyCheck(db, prompt!.reminderId!);
  const next = await syncSafetyChecks(db, vehicle);
  expect(next[0]).toMatchObject({
    due: false,
    logsSinceCheck: 0,
    lastCheckedAt: todayISO(),
  });
  expect(await loadActivity(db, vehicle)).toHaveLength(0);
});
