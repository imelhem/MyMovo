/**
 * One-off correction of arithmetic in the schedule test expectations.
 * Each replacement fixes a case where the TEST numbers did not produce the
 * situation its name claims; the engine behaviour was verified correct.
 */
const fs = require('fs');

const file = 'test/unit/db/maintenance-schedules.test.ts';
let src = fs.readFileSync(file, 'utf8');

const replacements = [
  // 1. "reports the SMALLER runway": 5000 km at ~3064 km/day is ~1.6 days, not
  //    more than the 5-day calendar runway. Use a realistic low daily average so
  //    the distance clock genuinely has MORE runway than the calendar clock.
  [
    `        nextDueDistance: 105000,
        nextDueDate: '2026-06-06',
        lastDistance: 95000,
        lastServiceDate: '2026-05-01',`,
    `        nextDueDistance: 105000,
        nextDueDate: '2026-06-06',
        lastDistance: 10000,
        lastServiceDate: '2026-02-20',`,
  ],

  // 2. 2026-02-20 -> 2026-06-01 is 101 days, not 100.
  [
    `    // 20,000 km over 100 days.
    expect(
      estimateKmPerDay({ lastDistance: 20000, lastServiceDate: '2026-02-20' }, TODAY),
    ).toBe(200);`,
    `    // 2026-02-20 -> 2026-06-01 is 101 days (Feb 2026 has 28 days).
    expect(
      estimateKmPerDay({ lastDistance: 20000, lastServiceDate: '2026-02-20' }, TODAY),
    ).toBeCloseTo(20000 / 101, 6);`,
  ],

  // 3. "derived status wins": a distance schedule anchored at 100,000 km with a
  //    10,000 km interval is genuinely NOT overdue in 2027. Use a date-driven
  //    schedule that really has lapsed.
  [
    `    const created = await createMaintenanceSchedule(db, schedule(), TODAY);
    expect(created.ok).toBe(true);
    if (!created.ok) return;

    // Force the stored column back to 'normal', as a stale write would.
    await db.runAsync(
      "UPDATE maintenance_schedules SET status = 'normal' WHERE id = ?",
      created.schedule.id,
    );

    const [evaluated] = await evaluateSchedules(db, null, '2027-01-01');
    expect(evaluated?.status).toBe('normal');
    expect(evaluated?.effectiveStatus).toBe('overdue');`,
    `    const created = await createMaintenanceSchedule(
      db,
      schedule({ distanceInterval: null, timeIntervalDays: 180, lastServiceDate: '2026-01-01' }),
      TODAY,
    );
    expect(created.ok).toBe(true);
    if (!created.ok) return;

    // Force the stored column back to 'normal', as a stale write would.
    await db.runAsync(
      "UPDATE maintenance_schedules SET status = 'normal' WHERE id = ?",
      created.schedule.id,
    );

    // A 180-day interval from 2026-01-01 lapses long before 2027-01-01.
    const [evaluated] = await evaluateSchedules(db, null, '2027-01-01');
    expect(evaluated?.status).toBe('normal');
    expect(evaluated?.effectiveStatus).toBe('overdue');`,
  ],

  // 4. Summary: lastDistance 0 is cleaned to null (so it rebases onto the
  //    vehicle odometer) and 10300 km of runway is outside the 515 km window.
  [
    `      schedule({ name: 'Overdue', distanceInterval: 90000, lastDistance: 0 }),
      TODAY,
    );
    // Due soon: target 100,300 with the vehicle at 100,000.
    await createMaintenanceSchedule(
      db,
      schedule({ name: 'Soon', distanceInterval: 10300, lastDistance: 100000 }),
      TODAY,
    );`,
    `      schedule({ name: 'Overdue', distanceInterval: 40000, lastDistance: 50000 }),
      TODAY,
    );
    // Due soon: 300 km of runway, inside the 515 km window.
    await createMaintenanceSchedule(
      db,
      schedule({ name: 'Soon', distanceInterval: 100300, lastDistance: 100000 }),
      TODAY,
    );`,
  ],
  [
    `      schedule({
        name: 'Later',
        distanceInterval: 100000,
        lastDistance: 100000,
      }),
      TODAY,
    );`,
    `      schedule({
        name: 'Later',
        distanceInterval: 100000,
        lastDistance: 100000,
        // Serviced this month, so it counts towards the widget.
        lastServiceDate: TODAY,
      }),
      TODAY,
    );`,
  ],
];

let applied = 0;
for (const [from, to] of replacements) {
  if (!src.includes(from)) {
    console.log('NO MATCH for block starting:', JSON.stringify(from.slice(0, 60)));
    continue;
  }
  src = src.replace(from, to);
  applied += 1;
}

// The notification tests all need a schedule that is genuinely DUE_SOON:
// 10,300 km of runway is far outside the 515 km window.
const before = src;
src = src.split('distanceInterval: 10300, lastDistance: 100000').join(
  'distanceInterval: 100300, lastDistance: 100000',
);
src = src
  .split(`        distanceInterval: 10300,\n        lastDistance: 100000,`)
  .join(`        distanceInterval: 100300,\n        lastDistance: 100000,`);
if (src !== before) {
  console.log('replaced notification-case intervals');
}

fs.writeFileSync(file, src, 'utf8');
console.log(`applied ${applied}/${replacements.length} block replacements`);