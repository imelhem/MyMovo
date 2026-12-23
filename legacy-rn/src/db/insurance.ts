/**
 * Insurance & policy tracking.
 *
 * A first-class vehicle entity, deliberately NOT modelled as an expense or a
 * reminder. Insurance has its own lifecycle (renewal history), its own documents
 * and its own cost semantics: a premium is an outflow, but folding it into
 * `expenses` would make every cost figure ambiguous and would lose the policy
 * record itself.
 *
 * Every function takes `db` first and every value crosses the boundary as a
 * plain type, matching the rest of `src/db`. That is what lets the whole module
 * be tested against a real SQLite database with no mocking.
 */
import type { SQLiteDatabase } from 'expo-sqlite';

/**
 * Lifecycle of a policy.
 *
 * `pending` is for a policy bought but not yet in force, which is how an annual
 * policy renewed early usually appears. `expired` is derived at read time from
 * `endDate` when the stored status is still `active`, so a policy does not need
 * a background job to become expired.
 */
export type PolicyStatus = 'active' | 'pending' | 'expired' | 'cancelled';

/** Coverage kinds. Free text rather than a list table: Phase 1 keeps it simple. */
export type PolicyType =
  'Comprehensive' | 'ThirdParty' | 'Liability' | 'Collision' | 'Other';

export const POLICY_TYPES: readonly PolicyType[] = [
  'Comprehensive',
  'ThirdParty',
  'Liability',
  'Collision',
  'Other',
];

export type InsurancePolicy = {
  id: number;
  vehicleId: number;
  provider: string;
  policyNumber: string | null;
  policyType: string;
  premium: number;
  currency: string | null;
  deductible: number | null;
  coverageAmount: number | null;
  /** ISO `YYYY-MM-DD`. */
  startDate: string;
  /** ISO `YYYY-MM-DD` or null for an open-ended policy. */
  endDate: string | null;
  /** Stored status; read helpers derive the effective one. */
  status: PolicyStatus;
  notes: string | null;
  attachments: string | null;
  createdAt: string;
  updatedAt: string;
};

export type InsurancePolicyInput = {
  vehicleId: number;
  provider: string;
  policyNumber?: string | null;
  policyType?: string | null;
  premium?: number | null;
  currency?: string | null;
  deductible?: number | null;
  coverageAmount?: number | null;
  startDate: string;
  endDate?: string | null;
  status?: PolicyStatus | null;
  notes?: string | null;
  attachments?: string | null;
};

type PolicyRow = {
  id: number;
  vehicle_id: number;
  provider: string;
  policy_number: string | null;
  policy_type: string | null;
  premium: number | null;
  currency: string | null;
  deductible: number | null;
  coverage_amount: number | null;
  start_date: string;
  end_date: string | null;
  status: string | null;
  notes: string | null;
  attachments: string | null;
  created_at: string;
  updated_at: string;
};

const SELECT = `SELECT * FROM insurance_policies`;

function toStatus(value: string | null): PolicyStatus {
  return value === 'pending' || value === 'cancelled' || value === 'expired'
    ? value
    : 'active';
}

function mapPolicy(row: PolicyRow): InsurancePolicy {
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    provider: row.provider,
    policyNumber: row.policy_number,
    policyType: row.policy_type || 'Comprehensive',
    premium: row.premium ?? 0,
    currency: row.currency,
    deductible: row.deductible,
    coverageAmount: row.coverage_amount,
    startDate: row.start_date,
    endDate: row.end_date,
    status: toStatus(row.status),
    notes: row.notes,
    attachments: row.attachments,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

/** Today as `YYYY-MM-DD` in local time, matching the rest of the app. */
function todayISO(): string {
  const now = new Date();
  const month = String(now.getMonth() + 1).padStart(2, '0');
  const day = String(now.getDate()).padStart(2, '0');
  return `${now.getFullYear()}-${month}-${day}`;
}

/**
 * The status a policy actually has TODAY.
 *
 * A stored `active` policy whose `endDate` has passed reads as `expired`. This
 * is why the table needs no scheduled job: the answer is always derivable.
 * `cancelled` is left alone, because a cancelled policy stays cancelled.
 */
export function effectiveStatus(
  policy: Pick<InsurancePolicy, 'status' | 'endDate'>,
  today = todayISO(),
): PolicyStatus {
  if (policy.status === 'cancelled' || policy.status === 'pending') {
    return policy.status;
  }
  if (policy.endDate != null && policy.endDate < today) {
    return 'expired';
  }
  return 'active';
}

/** Whole days until expiry; negative when already past, null if open-ended. */
export function daysUntilExpiry(
  policy: Pick<InsurancePolicy, 'endDate'>,
  today = todayISO(),
): number | null {
  if (!policy.endDate) {
    return null;
  }
  const from = Date.parse(`${today.slice(0, 10)}T00:00:00Z`);
  const to = Date.parse(`${policy.endDate.slice(0, 10)}T00:00:00Z`);
  if (!Number.isFinite(from) || !Number.isFinite(to)) {
    return null;
  }
  return Math.round((to - from) / 86_400_000);
}

/** Policies for one vehicle, or the whole fleet when `vehicleId` is null. */
export async function getInsurancePolicies(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
): Promise<InsurancePolicy[]> {
  const rows = await db.getAllAsync<PolicyRow>(
    vehicleId == null
      ? `${SELECT} ORDER BY end_date IS NULL, end_date DESC, id DESC`
      : `${SELECT} WHERE vehicle_id = ? ORDER BY end_date IS NULL, end_date DESC, id DESC`,
    ...(vehicleId == null ? [] : [vehicleId]),
  );
  return rows.map(mapPolicy);
}

export async function getInsurancePolicyById(
  db: SQLiteDatabase,
  id: number,
): Promise<InsurancePolicy | null> {
  const row = await db.getFirstAsync<PolicyRow>(`${SELECT} WHERE id = ?`, id);
  return row ? mapPolicy(row) : null;
}

/** Only policies in force, i.e. not cancelled and not expired. */
export async function getActiveInsurancePolicies(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
): Promise<InsurancePolicy[]> {
  return (await getInsurancePolicies(db, vehicleId)).filter(
    (policy) => effectiveStatus(policy) === 'active',
  );
}

export async function createInsurancePolicy(
  db: SQLiteDatabase,
  input: InsurancePolicyInput,
): Promise<InsurancePolicy | null> {
  const result = await db.runAsync(
    `INSERT INTO insurance_policies
       (vehicle_id, provider, policy_number, policy_type, premium, currency,
        deductible, coverage_amount, start_date, end_date, status, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.provider.trim(),
    input.policyNumber?.trim() || null,
    input.policyType?.trim() || 'Comprehensive',
    input.premium ?? 0,
    input.currency ?? null,
    input.deductible ?? null,
    input.coverageAmount ?? null,
    input.startDate,
    input.endDate?.trim() || null,
    input.status ?? 'active',
    input.notes?.trim() || null,
    input.attachments ?? null,
  );
  return getInsurancePolicyById(db, result.lastInsertRowId);
}

export async function updateInsurancePolicy(
  db: SQLiteDatabase,
  id: number,
  input: InsurancePolicyInput,
): Promise<InsurancePolicy | null> {
  const result = await db.runAsync(
    `UPDATE insurance_policies SET
       vehicle_id = ?, provider = ?, policy_number = ?, policy_type = ?,
       premium = ?, currency = ?, deductible = ?, coverage_amount = ?,
       start_date = ?, end_date = ?, status = ?, notes = ?, attachments = ?,
       updated_at = datetime('now')
     WHERE id = ?`,
    input.vehicleId,
    input.provider.trim(),
    input.policyNumber?.trim() || null,
    input.policyType?.trim() || 'Comprehensive',
    input.premium ?? 0,
    input.currency ?? null,
    input.deductible ?? null,
    input.coverageAmount ?? null,
    input.startDate,
    input.endDate?.trim() || null,
    input.status ?? 'active',
    input.notes?.trim() || null,
    input.attachments ?? null,
    id,
  );
  if (result.changes === 0) {
    return null;
  }
  return getInsurancePolicyById(db, id);
}

/**
 * Deletes a policy.
 *
 * Unlike most records this does NOT cascade: renewal history is the point of
 * the module, so the UI is expected to set `status = 'cancelled'` rather than
 * delete. `deleteInsurancePolicy` exists for cleaning up a mis-entry.
 */
export async function deleteInsurancePolicy(
  db: SQLiteDatabase,
  id: number,
): Promise<boolean> {
  const result = await db.runAsync(
    'DELETE FROM insurance_policies WHERE id = ?',
    id,
  );
  return result.changes > 0;
}

/** Marks a policy cancelled, preserving its history. */
export async function cancelInsurancePolicy(
  db: SQLiteDatabase,
  id: number,
): Promise<InsurancePolicy | null> {
  const result = await db.runAsync(
    `UPDATE insurance_policies SET status = 'cancelled', updated_at = datetime('now')
     WHERE id = ?`,
    id,
  );
  if (result.changes === 0) {
    return null;
  }
  return getInsurancePolicyById(db, id);
}

export type InsuranceSummary = {
  /** Policies whose effective status is `active`. */
  activeCount: number;
  /** Active policies expiring within `soonDays`. */
  expiringSoonCount: number;
  /** Active policies already past their end date. */
  expiredCount: number;
  /** Sum of the current premium on every active policy. */
  activeAnnualPremium: number;
  /** Cheapest active premium, for a "cheapest cover" read. */
  cheapestActivePremium: number | null;
};

const DEFAULT_SOON_DAYS = 30;

/**
 * Fleet-wide insurance overview.
 *
 * Counts use the DERIVED status, so an expired policy is never reported as
 * active even though its stored status still says so.
 */
export async function summarizeInsurance(
  db: SQLiteDatabase,
  vehicleId: number | null = null,
  soonDays = DEFAULT_SOON_DAYS,
  today = todayISO(),
): Promise<InsuranceSummary> {
  return summarizeInsurancePolicies(
    await getInsurancePolicies(db, vehicleId),
    soonDays,
    today,
  );
}

export function summarizeInsurancePolicies(
  policies: InsurancePolicy[],
  soonDays = DEFAULT_SOON_DAYS,
  today = todayISO(),
): InsuranceSummary {
  let activeCount = 0;
  let expiringSoonCount = 0;
  let expiredCount = 0;
  let activeAnnualPremium = 0;
  let cheapestActivePremium: number | null = null;

  for (const policy of policies) {
    const status = effectiveStatus(policy, today);
    if (status === 'expired') {
      expiredCount += 1;
      continue;
    }
    if (status !== 'active') {
      continue;
    }
    activeCount += 1;
    activeAnnualPremium += policy.premium;
    if (
      cheapestActivePremium === null ||
      policy.premium < cheapestActivePremium
    ) {
      cheapestActivePremium = policy.premium;
    }
    const remaining = daysUntilExpiry(policy, today);
    if (remaining !== null && remaining >= 0 && remaining <= soonDays) {
      expiringSoonCount += 1;
    }
  }

  return {
    activeCount,
    expiringSoonCount,
    expiredCount,
    activeAnnualPremium,
    cheapestActivePremium,
  };
}
