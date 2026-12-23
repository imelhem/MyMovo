import { afterEach, beforeEach, expect, it } from '@jest/globals';
import { migratedDatabase, seedVehicle } from '../../support/factory';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/sqlite-adapter';
import { createFuelLog } from '@/db/fuelLogs';
import { createExpense } from '@/db/expenses';
import { createMaintenance } from '@/db/maintenance';
import { createReading } from '@/db/readings';
import { loadValidationHistory } from '@/db/logValidation';
import { checkLog, type LogDraft } from '@/utils/log-validation';
let db: TestDatabase;
let vehicleId: number;
beforeEach(async () => {
  db = await migratedDatabase();
  vehicleId = await seedVehicle(db);
});
afterEach(async () => closeTestDatabase(db));
it.each(['fuel', 'expense', 'service'] as const)(
  'bounded %s context preserves warnings and excludes presentation data',
  async (kind) => {
    for (let i = 1; i <= 35; i++) {
      const date = `2026-10-${String((i % 28) + 1).padStart(2, '0')}`;
      if (kind === 'fuel')
        await createFuelLog(db, {
          vehicleId,
          date,
          odometer: i * 100,
          liters: 40,
          cost: 80,
          pricePerLiter: 2,
          fullTank: true,
          station: null,
          fuelType: 'Gasoline',
          notes: 'Not needed by validation',
          attachments: '["large-receipt"]',
        });
      if (kind === 'expense')
        await createExpense(db, {
          vehicleId,
          date,
          category: 'Parking',
          categories: ['Parking', 'Tax'],
          items: [
            { category: 'Parking', amount: 40 },
            { category: 'Tax', amount: 40 },
          ],
          amount: 80,
          odometer: i * 100,
          description: null,
        });
      if (kind === 'service')
        await createMaintenance(db, {
          vehicleId,
          date,
          serviceType: 'Oil',
          serviceTypes: ['Oil', 'Filter'],
          items: [
            { serviceType: 'Oil', amount: 40 },
            { serviceType: 'Filter', amount: 40 },
          ],
          cost: 80,
          totalCost: 80,
          odometer: i * 100,
          description: null,
        });
    }
    await createReading(db, { vehicleId, date: '2026-10-20', odometer: 5000 });
    const full = await loadValidationHistory(db, vehicleId);
    for (const date of ['2026-10-15', '2026-10-28', '2026-11-01']) {
      const draft: LogDraft = {
        kind,
        vehicleId,
        date,
        time: '09:00',
        category:
          kind === 'fuel'
            ? 'Gasoline'
            : kind === 'expense'
              ? 'parking|tax'
              : 'filter|oil',
        amount: 800,
        quantity: kind === 'fuel' ? 100 : undefined,
        unitPrice: kind === 'fuel' ? 8 : undefined,
        odometer: 100,
      };
      const bounded = await loadValidationHistory(db, vehicleId, draft);
      expect(bounded.length).toBeLessThanOrEqual(13);
      expect(checkLog(draft, bounded, '2026-11-02')).toEqual(
        checkLog(draft, full, '2026-11-02'),
      );
      expect(
        bounded.every((row) => !('notes' in row) && !('attachments' in row)),
      ).toBe(true);
    }
    const emptyTimeDraft: LogDraft = {
      kind,
      vehicleId,
      date: '2026-10-20',
      time: '',
      odometer: 100,
    };
    expect(
      checkLog(
        emptyTimeDraft,
        await loadValidationHistory(db, vehicleId, emptyTimeDraft),
        '2026-11-02',
      ),
    ).toEqual(checkLog(emptyTimeDraft, full, '2026-11-02'));
    // A duplicate at a different time still counts, even outside the recent ten.
    const sample = full.find((row) => row.kind === kind)!;
    const draft = { ...sample, time: '00:01' };
    expect(
      checkLog(
        draft,
        await loadValidationHistory(db, vehicleId, draft),
        '2026-11-02',
      ),
    ).toEqual(checkLog(draft, full, '2026-11-02'));
  },
);
