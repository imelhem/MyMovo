/** Values are normalized to the database units before checking. */
export type LogDraft = {
  kind:
    | 'fuel'
    | 'expense'
    | 'service'
    | 'reminder'
    | 'reading'
    | 'route'
    | 'checklist'
    | 'income';
  vehicleId: number;
  meterUnit?: string;
  numericValues?: Record<string, number | null>;
  id?: number | null;
  date: string;
  time?: string | null;
  category?: string;
  amount?: number | null;
  quantity?: number | null;
  unitPrice?: number | null;
  odometer?: number | null;
  startOdometer?: number | null;
  distance?: number | null;
  capacity?: number | null;
  endDate?: string | null;
  endTime?: string | null;
};
export type LogIssue = {
  code: string;
  field: string;
  severity: 'error' | 'warning';
  values?: Record<string, string | number>;
};
const normalized = (value?: string) => (value ?? '').trim().toLowerCase();
const same = (a?: number | null, b?: number | null) =>
  a == null ? b == null : b != null && Math.abs(a - b) < 0.001;
export function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const middle = Math.floor(sorted.length / 2);
  return sorted.length % 2
    ? sorted[middle]
    : (sorted[middle - 1] + sorted[middle]) / 2;
}
export function checkLog(
  draft: LogDraft,
  history: LogDraft[],
  today: string,
): LogIssue[] {
  const issues: LogIssue[] = [];
  const add = (
    code: string,
    field: string,
    severity: LogIssue['severity'] = 'warning',
    values?: LogIssue['values'],
  ) => issues.push({ code, field, severity, values });
  if (
    (draft.kind === 'service' || draft.kind === 'expense') &&
    draft.amount === 0
  ) {
    add('zeroCost', 'amount');
  }
  for (const field of [
    'amount',
    'quantity',
    'unitPrice',
    'odometer',
    'startOdometer',
    'distance',
    'capacity',
  ] as const) {
    const value = draft[field];
    if (
      value != null &&
      (!Number.isFinite(value) ||
        value < 0 ||
        (['quantity', 'unitPrice', 'capacity'].includes(field) && value === 0))
    ) {
      add('invalidNumber', field, 'error');
    }
  }
  for (const [field, value] of Object.entries(draft.numericValues ?? {})) {
    if (value != null && (!Number.isFinite(value) || value < 0))
      add('invalidNumber', field, 'error');
  }
  if (
    draft.kind === 'route' &&
    draft.startOdometer != null &&
    draft.odometer != null &&
    draft.odometer <= draft.startOdometer
  ) {
    add('endBeforeStart', 'odometer', 'error');
  }
  // Future dates are expected for reminders.
  if (
    draft.kind !== 'reminder' &&
    (draft.date > today || (draft.endDate ?? '') > today)
  )
    add('futureDate', 'date');
  const others = history.filter(
    (row) =>
      row.vehicleId === draft.vehicleId &&
      !(row.kind === draft.kind && draft.id != null && row.id === draft.id),
  );
  const comparable = others.filter(
    (row) =>
      row.kind === draft.kind &&
      normalized(row.category) === normalized(draft.category),
  );
  const timestamp = (row: LogDraft) =>
    `${row.endDate ?? row.date} ${row.endTime ?? row.time ?? '00:00'}`;
  const recent = comparable
    .filter((row) => timestamp(row) <= timestamp(draft))
    .sort((a, b) => timestamp(b).localeCompare(timestamp(a)))
    .slice(0, 10);
  for (const field of [
    'amount',
    'quantity',
    'unitPrice',
    'distance',
  ] as const) {
    const values = recent
      .map((row) => row[field])
      .filter(
        (value): value is number =>
          value != null && Number.isFinite(value) && value > 0,
      );
    const value = draft[field];
    if (value == null || value <= 0 || values.length < 5) continue;
    const usual = median(values);
    if (value > usual * 2 || value < usual / 2)
      add('unusualValue', field, 'warning', {
        value: value,
        usual: usual,
        count: values.length,
      });
  }
  if (
    comparable.some(
      (row) =>
        row.date === draft.date &&
        same(row.amount, draft.amount) &&
        same(row.quantity, draft.quantity) &&
        same(row.odometer, draft.odometer) &&
        same(row.distance, draft.distance),
    )
  )
    add('duplicate', 'record');
  if (
    draft.quantity != null &&
    draft.capacity != null &&
    draft.quantity > draft.capacity
  )
    add('capacity', 'quantity', 'warning', {
      value: draft.quantity,
      capacity: draft.capacity,
    });
  if (
    draft.odometer != null &&
    Number.isFinite(draft.odometer) &&
    draft.kind !== 'reminder'
  ) {
    const readings = others.filter(
      (row) => row.kind !== 'reminder' && row.odometer != null,
    );
    const previous = readings
      .filter((row) => timestamp(row) < timestamp(draft))
      .sort((a, b) => timestamp(b).localeCompare(timestamp(a)))[0];
    const next = readings
      .filter((row) => timestamp(row) > timestamp(draft))
      .sort((a, b) => timestamp(a).localeCompare(timestamp(b)))[0];
    if (
      (previous?.odometer != null && draft.odometer < previous.odometer) ||
      (next?.odometer != null && draft.odometer > next.odometer)
    )
      add('odometerOrder', 'odometer');
    if (previous?.odometer != null) {
      const days = Math.max(
        1,
        (Date.parse(`${draft.endDate ?? draft.date}T12:00:00Z`) -
          Date.parse(`${previous.endDate ?? previous.date}T12:00:00Z`)) /
          86400000,
      );
      // Broad warning only: unusual work patterns can be explicitly accepted.
      if (
        (draft.odometer - previous.odometer) / days >
        (draft.meterUnit === 'hours'
          ? 24
          : draft.meterUnit === 'mi'
            ? 950
            : 1500)
      )
        add('largeMileage', 'odometer', 'warning', {
          limit:
            draft.meterUnit === 'hours'
              ? 24
              : draft.meterUnit === 'mi'
                ? 950
                : 1500,
        });
    }
  }
  if (
    draft.kind === 'route' &&
    draft.distance != null &&
    draft.endDate &&
    draft.time &&
    draft.endTime
  ) {
    const hours =
      (Date.parse(`${draft.endDate}T${draft.endTime}`) -
        Date.parse(`${draft.date}T${draft.time}`)) /
      3600000;
    if (
      draft.meterUnit !== 'hours' &&
      hours > 0 &&
      draft.distance / hours > (draft.meterUnit === 'mi' ? 112 : 180)
    )
      add('tripSpeed', 'distance', 'warning', {
        limit: draft.meterUnit === 'mi' ? 112 : 180,
      });
  }
  return issues;
}
