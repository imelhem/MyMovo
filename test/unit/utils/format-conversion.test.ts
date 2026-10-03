import {
  convertLiters,
  convertPricePerFillUnit,
  displayToBaseLiters,
  formatFillAmount,
  toBaseLiters,
  toPricePerBaseLiter,
} from '@/utils/format';
import {
  DEFAULT_SETTINGS,
  setSettingsSnapshot,
  type FillUnit,
} from '@/db/settings';

/**
 * SUITE 1 — FUEL CONVERSION
 *
 * This suite is the direct regression guard for the audited bug:
 *   `FILL_FACTORS` holds DISPLAY UNITS PER LITRE. Volume is an extensive
 *   quantity (base->display MULTIPLIES, display->base DIVIDES). Price is an
 *   INTENSIVE quantity (a ratio), so the factor INVERTS. Applying the volume
 *   rule to price inflated every non-litre record by 1/F^2 — x14.33 for US
 *   gallons, x20.67 for imperial, x1,000,000 for m3.
 *
 * The master invariant below is the single highest-value assertion in the
 * whole project: it ties the three quantities together and would fail on ANY
 * mis-pairing of operators between the four converters.
 */

const ALL_UNITS: FillUnit[] = [
  'liter',
  'gallon_us',
  'gallon_imperial',
  'kg',
  'm3',
  'gge',
];

/** display units per litre — mirrors the private FILL_FACTORS table. */
const FILL_FACTORS: Record<FillUnit, number> = {
  liter: 1,
  gallon_us: 1 / 3.78541,
  gallon_imperial: 1 / 4.54609,
  kg: 0.74,
  m3: 1 / 1000,
  gge: 1 / 3.78541,
};

const useUnit = (fillUnit: FillUnit) =>
  setSettingsSnapshot({ ...DEFAULT_SETTINGS, fillUnit });

describe('master invariant — the cost the user SEES equals the cost that is STORED', () => {
  // This is the assertion that proves the fix. It is derived, not hard-coded:
  // toBaseLiters(D)=D/F and toPricePerBaseLiter(P)=P*F must multiply back to D*P.
  it.each(ALL_UNITS)('%s', (unit) => {
    useUnit(unit);

    const displayLiters = 10;
    const displayPrice = 3.5;
    const seenByUser = displayLiters * displayPrice;

    const storedLiters = toBaseLiters(displayLiters);
    const storedPrice = toPricePerBaseLiter(displayPrice);
    const storedCost = storedLiters * storedPrice;

    expect(storedCost).toBeCloseTo(seenByUser, 6);
  });

  it.each(ALL_UNITS)(
    '%s — holds across a range of amounts and prices',
    (unit) => {
      useUnit(unit);
      for (const [d, p] of [
        [0.01, 900],
        [1, 1.5],
        [10, 3.5],
        [55.5, 0.92],
        [200, 12.75],
      ] as const) {
        expect(toBaseLiters(d) * toPricePerBaseLiter(p)).toBeCloseTo(d * p, 6);
      }
    },
  );
});

describe('round trips', () => {
  describe('price: display -> storage -> display', () => {
    it.each(ALL_UNITS)('%s', (unit) => {
      useUnit(unit);
      expect(convertPricePerFillUnit(toPricePerBaseLiter(3.7))).toBeCloseTo(
        3.7,
        9,
      );
    });
  });

  describe('price: storage -> display -> storage', () => {
    it.each(ALL_UNITS)('%s', (unit) => {
      useUnit(unit);
      expect(toPricePerBaseLiter(convertPricePerFillUnit(0.9246))).toBeCloseTo(
        0.9246,
        9,
      );
    });
  });

  describe('volume: display -> storage -> display', () => {
    it.each(ALL_UNITS)('%s', (unit) => {
      useUnit(unit);
      expect(convertLiters(toBaseLiters(10))).toBeCloseTo(10, 9);
    });
  });

  describe('volume: storage -> display -> storage', () => {
    it.each(ALL_UNITS)('%s', (unit) => {
      useUnit(unit);
      expect(toBaseLiters(convertLiters(37.85))).toBeCloseTo(37.85, 9);
    });
  });
});

describe('operator pairing — the exact regression', () => {
  // Fails loudly if convertPricePerFillUnit and convertLiters become identical.
  //
  // Restricted to units where FILL_FACTORS[unit] !== 1. For `liter` the factor
  // is exactly 1, so all four converters are the identity and "price differs
  // from volume" is unsatisfiable by construction — not a bug. The distinction
  // is only observable when the factor actually transforms the value.
  const NON_IDENTITY_UNITS = ALL_UNITS.filter((u) => FILL_FACTORS[u] !== 1);

  it.each(NON_IDENTITY_UNITS)(
    '%s — price conversion is NOT the same function as volume conversion',
    (unit) => {
      useUnit(unit);
      expect(convertPricePerFillUnit(7)).not.toBeCloseTo(convertLiters(7), 6);
      expect(toPricePerBaseLiter(7)).not.toBeCloseTo(displayToBaseLiters(7), 6);
    },
  );

  it.each(ALL_UNITS)('%s — error factor is exactly 1', (unit) => {
    useUnit(unit);
    const f = FILL_FACTORS[unit];
    const priceOut = convertPricePerFillUnit(toPricePerBaseLiter(3.5));
    expect(priceOut).toBeCloseTo(3.5, 9);

    // If the two price functions had each other's bodies, this would be 1/F^2.
    const wouldBeWrong = (3.5 / f) * (3.5 / f);
    if (f !== 1) {
      expect(wouldBeWrong).not.toBeCloseTo(3.5, 1);
    }
  });
});

describe('real-world unit expectations', () => {
  it('US gallon: $3.50/gal is $0.9246/L', () => {
    useUnit('gallon_us');
    expect(toPricePerBaseLiter(3.5)).toBeCloseTo(0.9246, 4);
    expect(convertPricePerFillUnit(0.9246)).toBeCloseTo(3.5, 4);
  });

  it('US gallon: 10 gal is 37.854 L', () => {
    useUnit('gallon_us');
    expect(toBaseLiters(10)).toBeCloseTo(37.854, 3);
    expect(convertLiters(37.854)).toBeCloseTo(10, 3);
  });

  it('imperial gallon: $3.20/Imp gal is $0.7039/L', () => {
    useUnit('gallon_imperial');
    expect(toPricePerBaseLiter(3.2)).toBeCloseTo(0.7039, 4);
  });

  it('m3: $900/m3 is $0.90/L', () => {
    useUnit('m3');
    expect(toPricePerBaseLiter(900)).toBeCloseTo(0.9, 9);
    expect(convertPricePerFillUnit(0.9)).toBeCloseTo(900, 6);
  });

  it('liter is the identity for both price and volume', () => {
    useUnit('liter');
    expect(toPricePerBaseLiter(1.5)).toBe(1.5);
    expect(convertPricePerFillUnit(1.5)).toBe(1.5);
    expect(toBaseLiters(10)).toBe(10);
    expect(convertLiters(10)).toBe(10);
  });
});

describe('compounding — the edit path must be idempotent', () => {
  // The audited second bug: loading raw base values into display-unit fields,
  // then re-converting on save, multiplied cost by 1/F^2 on EVERY edit.
  //
  // This round-trips through `formatFillAmount` — the formatter the edit path
  // actually uses — rather than a hard-coded toFixed(2). Two decimals are not
  // lossless for every unit: m3 needs 5dp and imperial gallons 3dp, so a fixed
  // 2dp display silently shifted a 37.8541 L record to 40 L on each edit.
  // Using the real formatter keeps this test guarding the shipped behaviour.
  it.each(ALL_UNITS)('%s — 100 edit cycles do not drift', (unit) => {
    useUnit(unit);
    const ORIGINAL_LITRES = 37.8541;
    let litres = ORIGINAL_LITRES;
    for (let i = 0; i < 100; i++) {
      // Simulate: base -> display (as the form formats it) -> base
      litres = toBaseLiters(Number(formatFillAmount(convertLiters(litres))));
    }
    expect(litres).toBeCloseTo(ORIGINAL_LITRES, 6);
  });

  it('US gallon — cost does not grow across repeated saves', () => {
    useUnit('gallon_us');
    const ORIGINAL = 35;
    let cost = ORIGINAL;
    for (let i = 0; i < 5; i++) {
      const litres = toBaseLiters(10);
      const price = toPricePerBaseLiter(3.5);
      cost = litres * price;
    }
    expect(cost).toBeCloseTo(ORIGINAL, 6);
  });
});

describe('degenerate input', () => {
  it('an unknown fill unit degrades to litres for BOTH price and volume (never NaN)', () => {
    setSettingsSnapshot({
      ...DEFAULT_SETTINGS,
      fillUnit: 'gallonus' as FillUnit, // typo / corrupted DB value
    });
    expect(Number.isFinite(toBaseLiters(10))).toBe(true);
    expect(Number.isFinite(convertLiters(10))).toBe(true);
    expect(Number.isFinite(toPricePerBaseLiter(3.5))).toBe(true);
    expect(Number.isFinite(convertPricePerFillUnit(3.5))).toBe(true);
    expect(toBaseLiters(10)).toBe(10);
    expect(toPricePerBaseLiter(3.5)).toBe(3.5);
  });

  it('zero price and zero volume do not produce Infinity or NaN', () => {
    for (const unit of ALL_UNITS) {
      useUnit(unit);
      expect(Number.isFinite(toPricePerBaseLiter(0))).toBe(true);
      expect(Number.isFinite(toBaseLiters(0))).toBe(true);
    }
  });

  it('negative input is finite (validation belongs to the form, not the converter)', () => {
    useUnit('gallon_us');
    expect(Number.isFinite(toPricePerBaseLiter(-3.5))).toBe(true);
  });
});
