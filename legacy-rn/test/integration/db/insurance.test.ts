/**
 * Insurance & policy tracking tests.
 *
 * These run against real SQLite, so the schema, the FK cascade and the
 * `lastInsertRowId` round-trip are all genuinely exercised rather than mocked.
 *
 * The behaviour worth most protection is DERIVED STATUS: a policy whose
 * `endDate` has passed reads as `expired` even though its stored status is
 * still `active`. That is what lets the table need no scheduled job, and it is
 * also what stops an expired policy inflating the "active annual premium".
 */
import {
  cancelInsurancePolicy,
  createInsurancePolicy,
  daysUntilExpiry,
  deleteInsurancePolicy,
  effectiveStatus,
  getActiveInsurancePolicies,
  getInsurancePolicies,
  getInsurancePolicyById,
  summarizeInsurance,
  updateInsurancePolicy,
  type InsurancePolicyInput,
} from '@/db/insurance';
import {
  closeTestDatabase,
  type TestDatabase,
} from '../../support/expo-sqlite-shim';
import { migratedDatabase, seedVehicle } from '../../support/factory';

let db: TestDatabase;
let car: number;
let van: number;

const policy = (
  overrides: Partial<InsurancePolicyInput> = {},
): InsurancePolicyInput => ({
  vehicleId: car,
  provider: 'Acme Insurance',
  policyNumber: 'POL-1',
  policyType: 'Comprehensive',
  premium: 1200,
  startDate: '2026-01-01',
  endDate: '2026-12-31',
  ...overrides,
});

beforeEach(async () => {
  db = await migratedDatabase();
  car = await seedVehicle(db, { name: 'Car' });
  van = await seedVehicle(db, { name: 'Van' });
});

afterEach(async () => {
  await closeTestDatabase(db);
});

describe('schema', () => {
  it('creates the table with the expected columns', async () => {
    const cols = await db.getAllAsync<{ name: string }>(
      'PRAGMA table_info(insurance_policies)',
    );
    const names = cols.map((c) => c.name);
    for (const expected of [
      'id',
      'vehicle_id',
      'provider',
      'policy_number',
      'policy_type',
      'premium',
      'deductible',
      'coverage_amount',
      'start_date',
      'end_date',
      'status',
      'attachments',
    ]) {
      expect(names).toContain(expected);
    }
  });

  it('is not an expense: the table is its own, not a view over expenses', async () => {
    // The whole justification for a dedicated table. If someone later folds
    // insurance into expenses, this is the test that should fail loudly.
    const created = await createInsurancePolicy(db, policy());
    expect(created).not.toBeNull();
    expect(
      await db.getFirstAsync('SELECT COUNT(*) AS n FROM expenses'),
    ).toEqual({
      n: 0,
    });
  });
});

describe('create / read / update / delete', () => {
  it('round-trips every field', async () => {
    const created = await createInsurancePolicy(
      db,
      policy({
        deductible: 500,
        coverageAmount: 250_000,
        currency: 'USD',
        notes: 'Comprehensive, garage kept',
      }),
    );
    expect(created).not.toBeNull();

    const read = await getInsurancePolicyById(db, created!.id);
    expect(read).toEqual(created);
    expect(read?.deductible).toBe(500);
    expect(read?.coverageAmount).toBe(250_000);
    expect(read?.currency).toBe('USD');
    expect(read?.notes).toBe('Comprehensive, garage kept');
  });

  it('defaults premium to 0 and status to active', async () => {
    const created = await createInsurancePolicy(
      db,
      policy({ premium: undefined, status: undefined }),
    );
    expect(created?.premium).toBe(0);
    expect(created?.status).toBe('active');
  });

  it('normalises blank optional strings to null', async () => {
    const created = await createInsurancePolicy(
      db,
      policy({ policyNumber: '   ', notes: '' }),
    );
    expect(created?.policyNumber).toBeNull();
    expect(created?.notes).toBeNull();
  });

  it('updates an existing policy and leaves other rows alone', async () => {
    const first = await createInsurancePolicy(db, policy({ provider: 'One' }));
    const second = await createInsurancePolicy(db, policy({ provider: 'Two' }));

    const updated = await updateTo(db, first!.id, { provider: 'Renamed' });

    expect(updated?.provider).toBe('Renamed');
    expect((await getInsurancePolicyById(db, second!.id))?.provider).toBe(
      'Two',
    );
  });

  it('returns null when updating or reading a missing row', async () => {
    expect(await getInsurancePolicyById(db, 9999)).toBeNull();
    expect(await updateTo(db, 9999, { provider: 'Nope' })).toBeNull();
  });

  it('deletes a policy, and reports whether it existed', async () => {
    const created = await createInsurancePolicy(db, policy());
    expect(await deleteInsurancePolicy(db, created!.id)).toBe(true);
    expect(await deleteInsurancePolicy(db, created!.id)).toBe(false);
    expect(await getInsurancePolicyById(db, created!.id)).toBeNull();
  });

  it('cascades when the vehicle is deleted', async () => {
    await createInsurancePolicy(db, policy());
    await db.runAsync('DELETE FROM vehicles WHERE id = ?', van);
    // The car's policy survives; the van has none. Proves the FK is real.
    expect(await getInsurancePolicies(db, car)).toHaveLength(1);

    await db.runAsync('DELETE FROM vehicles WHERE id = ?', car);
    expect(await getInsurancePolicies(db)).toHaveLength(0);
  });
});

describe('scoping', () => {
  it('filters by vehicle, and null means the whole fleet', async () => {
    await createInsurancePolicy(db, policy({ vehicleId: car }));
    await createInsurancePolicy(db, policy({ vehicleId: van }));

    expect(await getInsurancePolicies(db, car)).toHaveLength(1);
    expect(await getInsurancePolicies(db, van)).toHaveLength(1);
    expect(await getInsurancePolicies(db)).toHaveLength(2);
    expect(await getInsurancePolicies(db, null)).toHaveLength(2);
  });
});

describe('effectiveStatus', () => {
  it('keeps a stored status that has not lapsed', () => {
    expect(
      effectiveStatus(
        { status: 'active', endDate: '2026-12-31' },
        '2026-06-01',
      ),
    ).toBe('active');
    expect(
      effectiveStatus({ status: 'pending', endDate: null }, '2026-06-01'),
    ).toBe('pending');
    expect(
      effectiveStatus({ status: 'cancelled', endDate: null }, '2026-06-01'),
    ).toBe('cancelled');
  });

  it('derives expired from a past end date', () => {
    expect(
      effectiveStatus(
        { status: 'active', endDate: '2026-01-01' },
        '2026-06-01',
      ),
    ).toBe('expired');
  });

  it('treats an end date of today as still active, not expired', () => {
    // Off-by-one: a policy expiring today has not lapsed yet.
    expect(
      effectiveStatus(
        { status: 'active', endDate: '2026-06-01' },
        '2026-06-01',
      ),
    ).toBe('active');
  });

  it('never resurrects a cancelled policy', () => {
    expect(
      effectiveStatus(
        { status: 'cancelled', endDate: '2020-01-01' },
        '2026-06-01',
      ),
    ).toBe('cancelled');
  });
});

describe('daysUntilExpiry', () => {
  it('counts whole days, positive and negative', () => {
    expect(daysUntilExpiry({ endDate: '2026-06-11' }, '2026-06-01')).toBe(10);
    expect(daysUntilExpiry({ endDate: '2026-05-22' }, '2026-06-01')).toBe(-10);
    expect(daysUntilExpiry({ endDate: '2026-06-01' }, '2026-06-01')).toBe(0);
  });

  it('is null for an open-ended policy', () => {
    expect(daysUntilExpiry({ endDate: null }, '2026-06-01')).toBeNull();
  });
});

describe('summarizeInsurance', () => {
  it('counts actives, expiries and the annual premium', async () => {
    await createInsurancePolicy(
      db,
      policy({ premium: 1000, endDate: '2026-12-31' }),
    );
    await createInsurancePolicy(
      db,
      policy({ premium: 400, endDate: '2026-06-10' }),
    );
    await createInsurancePolicy(
      db,
      policy({ premium: 9999, endDate: '2025-01-01' }),
    );

    const summary = await summarizeInsurance(db, null, 30, '2026-06-01');

    expect(summary.activeCount).toBe(2);
    // The 9999 premium is an EXPIRED policy and must not inflate the figure.
    expect(summary.activeAnnualPremium).toBe(1400);
    expect(summary.cheapestActivePremium).toBe(400);
    expect(summary.expiringSoonCount).toBe(1);
    expect(summary.expiredCount).toBe(1);
  });

  it('ignores cancelled and pending policies in the premium', async () => {
    await createInsurancePolicy(db, policy({ premium: 100 }));
    await createInsurancePolicy(
      db,
      policy({ premium: 500, status: 'cancelled' }),
    );
    await createInsurancePolicy(
      db,
      policy({ premium: 700, status: 'pending' }),
    );

    const summary = await summarizeInsurance(db, null, 30, '2026-06-01');
    expect(summary.activeAnnualPremium).toBe(100);
    expect(summary.activeCount).toBe(1);
  });

  it('is all zeroes for an empty fleet, not nulls', async () => {
    const summary = await summarizeInsurance(db, null, 30, '2026-06-01');
    expect(summary).toEqual({
      activeCount: 0,
      expiringSoonCount: 0,
      expiredCount: 0,
      activeAnnualPremium: 0,
      cheapestActivePremium: null,
    });
  });

  it('scopes to a vehicle when asked', async () => {
    await createInsurancePolicy(db, policy({ vehicleId: car, premium: 10 }));
    await createInsurancePolicy(db, policy({ vehicleId: van, premium: 20 }));

    expect(
      (await summarizeInsurance(db, car, 30, '2026-06-01')).activeAnnualPremium,
    ).toBe(10);
    expect(
      (await summarizeInsurance(db, null, 30, '2026-06-01'))
        .activeAnnualPremium,
    ).toBe(30);
  });
});

describe('getActiveInsurancePolicies', () => {
  it('returns only non-expired, non-cancelled policies', async () => {
    await createInsurancePolicy(db, policy({ endDate: '2026-12-31' }));
    await createInsurancePolicy(db, policy({ endDate: '2020-01-01' }));
    await createInsurancePolicy(db, policy({ status: 'cancelled' }));

    const active = await getActiveInsurancePolicies(db);
    expect(active).toHaveLength(1);
    expect(active[0].endDate).toBe('2026-12-31');
  });
});

describe('cancelInsurancePolicy', () => {
  it('keeps the row and its history but stops it counting', async () => {
    const created = await createInsurancePolicy(db, policy());
    const cancelled = await cancelInsurancePolicy(db, created!.id);

    expect(cancelled?.status).toBe('cancelled');
    // History is preserved: the policy is still readable.
    expect(await getInsurancePolicyById(db, created!.id)).not.toBeNull();
    expect(await getActiveInsurancePolicies(db)).toHaveLength(0);
  });

  it('returns null for a missing row', async () => {
    expect(await cancelInsurancePolicy(db, 9999)).toBeNull();
  });
});

/** Small helper so the update tests stay readable. */
async function updateTo(
  database: TestDatabase,
  id: number,
  overrides: Partial<InsurancePolicyInput>,
) {
  const current = await getInsurancePolicyById(database, id);
  if (!current) {
    return null;
  }
  return updateInsurancePolicy(database, id, {
    vehicleId: current.vehicleId,
    provider: current.provider,
    policyNumber: current.policyNumber,
    policyType: current.policyType,
    premium: current.premium,
    currency: current.currency,
    deductible: current.deductible,
    coverageAmount: current.coverageAmount,
    startDate: current.startDate,
    endDate: current.endDate,
    status: current.status,
    notes: current.notes,
    attachments: current.attachments,
    ...overrides,
  });
}
