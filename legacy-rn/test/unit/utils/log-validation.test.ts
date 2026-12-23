import { it, expect } from '@jest/globals';
import { checkLog, median, type LogDraft } from '@/utils/log-validation';
const today = '2026-10-27';
const draft: LogDraft = {
  kind: 'fuel',
  vehicleId: 1,
  date: today,
  category: 'Gasoline',
  amount: 80,
  quantity: 40,
  unitPrice: 2,
  odometer: 200,
};
const history: LogDraft[] = Array.from({ length: 5 }, (_, i) => ({
  ...draft,
  id: i + 1,
  date: `2026-10-${10 + i}`,
  odometer: 100 + i,
}));
const codes = (d: LogDraft, h = history) =>
  checkLog(d, h, today).map((i) => i.code);
it('uses a robust median and ignores an outlier', () => {
  expect(median([2, 2, 2, 2, 500])).toBe(2);
  expect(
    codes(
      { ...draft, unitPrice: 2 },
      history.map((h, i) => ({ ...h, unitPrice: i === 0 ? 500 : 2 })),
    ),
  ).not.toContain('unusualValue');
});
it('flags high quantity and high/low unit prices independently', () => {
  expect(
    checkLog({ ...draft, quantity: 100, unitPrice: 0.5 }, history, today)
      .filter((i) => i.code === 'unusualValue')
      .map((i) => i.field),
  ).toEqual(['quantity', 'unitPrice']);
  expect(codes({ ...draft, unitPrice: 5 })).toContain('unusualValue');
});
it('requires five comparable earlier records and scopes by vehicle, type and category', () => {
  for (const rows of [
    history.slice(1),
    history.map((h) => ({ ...h, vehicleId: 2 })),
    history.map((h) => ({ ...h, category: 'Diesel' })),
    history.map((h) => ({ ...h, kind: 'income' as const })),
    history.map((h) => ({ ...h, date: '2027-01-01' })),
  ])
    expect(codes({ ...draft, unitPrice: 100 }, rows)).not.toContain(
      'unusualValue',
    );
});
it('uses only the latest ten matching records', () => {
  const old = Array.from({ length: 20 }, (_, id) => ({
    ...draft,
    id: id + 20,
    date: '2020-01-01',
    unitPrice: 100,
  }));
  expect(
    codes({ ...draft, unitPrice: 2 }, [...old, ...history, ...history]),
  ).not.toContain('unusualValue');
});
it.each([NaN, Infinity, -1])('blocks invalid numeric values %s', (value) => {
  expect(checkLog({ ...draft, amount: value }, [], today)).toContainEqual(
    expect.objectContaining({ code: 'invalidNumber', severity: 'error' }),
  );
});
it('warns for free safety service but blocks zero fuel quantity', () => {
  expect(
    codes(
      { ...draft, kind: 'service', amount: 0, quantity: null, unitPrice: null },
      [],
    ),
  ).toEqual(['zeroCost']);
  expect(codes({ ...draft, quantity: 0 }, [])).toContain('invalidNumber');
});
it('detects duplicate entries and excludes the record being edited', () => {
  const saved = { ...draft, id: 1 };
  expect(codes(draft, [saved])).toContain('duplicate');
  expect(codes(saved, [saved])).not.toContain('duplicate');
});
it('allows future reminder dates but flags future logs', () => {
  expect(codes({ ...draft, date: '2027-01-01' }, [])).toContain('futureDate');
  expect(
    codes({ kind: 'reminder', vehicleId: 1, date: '2027-01-01' }, []),
  ).not.toContain('futureDate');
});
it('flags battery capacity and inconsistent historical readings', () => {
  expect(codes({ ...draft, quantity: 100, capacity: 60 }, [])).toContain(
    'capacity',
  );
  expect(codes({ ...draft, date: '2026-10-11', odometer: 99 })).toContain(
    'odometerOrder',
  );
  expect(codes({ ...draft, date: '2026-10-11', odometer: 999 })).toContain(
    'odometerOrder',
  );
});
it('uses hour-meter limits and does not apply vehicle speed to equipment hours', () => {
  expect(codes({ ...draft, meterUnit: 'hours', odometer: 500 })).toContain(
    'largeMileage',
  );
  expect(
    codes(
      {
        ...draft,
        kind: 'route',
        meterUnit: 'hours',
        distance: 5000,
        time: '10:00',
        endDate: today,
        endTime: '11:00',
      },
      [],
    ),
  ).not.toContain('tripSpeed');
});
it('blocks reversed trip meters and warns about implausible speed', () => {
  expect(codes({ ...draft, kind: 'route', startOdometer: 201 }, [])).toContain(
    'endBeforeStart',
  );
  expect(
    codes(
      {
        ...draft,
        kind: 'route',
        distance: 500,
        time: '10:00',
        endDate: today,
        endTime: '11:00',
      },
      [],
    ),
  ).toContain('tripSpeed');
});

it('warns without blocking zero-cost services and expenses', () => {
  for (const kind of ['service', 'expense'] as const) {
    const issues = checkLog(
      { kind, vehicleId: 1, date: today, amount: 0 },
      [],
      today,
    );
    expect(issues).toContainEqual({
      code: 'zeroCost',
      field: 'amount',
      severity: 'warning',
    });
    expect(issues.some((issue) => issue.severity === 'error')).toBe(false);
    expect(
      checkLog({ kind, vehicleId: 1, date: today, amount: 1 }, [], today).some(
        (issue) => issue.code === 'zeroCost',
      ),
    ).toBe(false);
  }
});
