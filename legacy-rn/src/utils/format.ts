import {
  currencySymbolFor,
  getSettingsSnapshot,
  type EfficiencyUnit,
  type FillUnit,
  type OdometerUnit,
} from '@/db/settings';
import i18n, { isI18nReady } from '@/i18n';
import { getActiveLocaleTag, LATIN_DIGITS } from '@/i18n/formatting';

const KM_TO_MI = 0.621371;

const FILL_FACTORS: Record<FillUnit, number> = {
  liter: 1,
  gallon_us: 1 / 3.78541,
  gallon_imperial: 1 / 4.54609,
  kg: 0.74,
  m3: 1 / 1000,
  gge: 1 / 3.78541,
};

/**
 * Guarded factor lookup.
 *
 * `fillUnit` is read straight out of the `app_settings` TEXT column with no
 * whitelist (src/db/settings.ts:148), so an unknown or corrupted value yields
 * `undefined` here; and `FILL_FACTORS['__proto__']` yields an object rather than
 * `undefined`, which is why the `typeof` check must come before `isFinite`.
 *
 * All four conversions below MUST go through this. If only the price functions
 * are guarded, an unknown unit produces `NaN` volume alongside a litres-assumed
 * price, and `NaN` is accepted by the `NOT NULL liters` column.
 */
function fillFactor(unit: FillUnit): number {
  const factor = FILL_FACTORS[unit];
  if (typeof factor !== 'number' || !Number.isFinite(factor) || factor <= 0) {
    // Degrade to litres rather than write a corrupt record.
    return 1;
  }
  return factor;
}

const EFFICIENCY_LABELS: Record<EfficiencyUnit, string> = {
  l100km: 'L/100km',
  kml: 'km/L',
  km_us_gal: 'km/US gal',
  km_imp_gal: 'km/Imp gal',
  mile_l: 'mile/L',
  mile_us_gal: 'mile/US gal',
  mile_imp_gal: 'mile/Imp gal',
  liter_100mi: 'L/100mi',
  gal_us_100mi: 'US gal/100mi',
  gal_imp_100mi: 'Imp gal/100mi',
};

function convertEfficiency(
  litersPer100km: number,
  unit: EfficiencyUnit,
): number {
  if (!Number.isFinite(litersPer100km) || litersPer100km <= 0) {
    return NaN;
  }
  const kmPerLiter = 100 / litersPer100km;
  switch (unit) {
    case 'l100km':
      return litersPer100km;
    case 'kml':
      return kmPerLiter;
    case 'km_us_gal':
      return kmPerLiter * 3.78541;
    case 'km_imp_gal':
      return kmPerLiter * 4.54609;
    case 'mile_l':
      return kmPerLiter * KM_TO_MI;
    case 'mile_us_gal':
      return kmPerLiter * KM_TO_MI * 3.78541;
    case 'mile_imp_gal':
      return kmPerLiter * KM_TO_MI * 4.54609;
    case 'liter_100mi':
      return litersPer100km * 1.60934;
    case 'gal_us_100mi':
      return (litersPer100km * 1.60934) / 3.78541;
    case 'gal_imp_100mi':
      return (litersPer100km * 1.60934) / 4.54609;
  }
}

export function formatMoney(value: number): string {
  const settings = getSettingsSnapshot();
  const decimals = settings.showDecimalDigits ? 2 : 0;
  const formatted = value.toLocaleString(getActiveLocaleTag(), {
    ...LATIN_DIGITS,
    minimumFractionDigits: decimals,
    maximumFractionDigits: decimals,
  });
  return `${currencySymbolFor(settings)}${formatted}`;
}

export function formatPrice(value: number): string {
  const settings = getSettingsSnapshot();
  const decimals = settings.showThreeDecimals ? 3 : 2;
  return `${currencySymbolFor(settings)}${value.toLocaleString(
    getActiveLocaleTag(),
    {
      ...LATIN_DIGITS,
      minimumFractionDigits: decimals,
      maximumFractionDigits: decimals,
    },
  )}`;
}

/**
 * Formats an odometer reading. Stored values are always in the vehicle's
 * own unit, so this never converts — it only attaches the unit suffix.
 * User input, validation floors, hints and displays therefore all agree.
 */
/**
 * Compact number notation for narrow KPI tiles: 41139675 -> "41.1M",
 * 123309 -> "123.3k", 8909.6 -> "8.9k".
 *
 * WHY THIS EXISTS
 * ---------------
 * A dashboard tile is 180pt wide. `formatMoney(41139675)` produces
 * "ILS 41,139,675", which either overflows or forces the tile to grow until the
 * layout breaks. Compacting the magnitude keeps the figure readable at a glance
 * and preserves the exact value for anyone who needs it (the tile's tap target
 * reveals the full number), which is the correct trade-off for a summary tile.
 *
 * Rules:
 *   - < 1,000                -> grouped, up to 1 decimal ("999", "890.9")
 *   - >= 1,000 < 1,000,000   -> one decimal + "k"   ("8,909.6" -> "8.9k")
 *   - >= 1,000,000           -> one decimal + "M"   ("41,139,675" -> "41.1M")
 *   - >= 1,000,000,000       -> one decimal + "B"
 * The trailing ".0" is dropped so "12.0k" never appears, and a negative value
 * keeps its sign outside the compact group ("-1.2M").
 */
export function formatCompact(value: number): string {
  if (!Number.isFinite(value)) {
    return '—';
  }
  const magnitude = Math.abs(value);
  const group = (scaled: number, suffix: string) => {
    const text = scaled.toFixed(1);
    return `${text.endsWith('.0') ? text.slice(0, -2) : text}${suffix}`;
  };
  const compact =
    magnitude >= 1_000_000_000
      ? group(value / 1_000_000_000, 'B')
      : magnitude >= 1_000_000
        ? group(value / 1_000_000, 'M')
        : magnitude >= 1_000
          ? group(value / 1_000, 'k')
          : value.toLocaleString(getActiveLocaleTag(), {
              ...LATIN_DIGITS,
              maximumFractionDigits: 1,
            });
  // Deliberately NOT wrapped in `ltrIsolate`, matching `formatMoney` and
  // `formatKm`. Isolating only the compact form would make a tile read
  // differently from the full value it reveals on tap.
  return compact;
}

/**
 * Compact form of a money amount, keeping the currency symbol outside the
 * compact group: "ILS 41.1M", not "41.1M ILS".
 */
export function formatMoneyCompact(value: number): string {
  if (!Number.isFinite(value)) {
    return '—';
  }
  return `${currencySymbolFor(getSettingsSnapshot())}${formatCompact(value)}`;
}

export function formatKm(value: number, unit?: OdometerUnit): string {
  const settings = getSettingsSnapshot();
  const odometerUnit = unit ?? settings.odometerUnit;
  if (odometerUnit === 'mi') {
    return `${value.toLocaleString(getActiveLocaleTag(), {
      ...LATIN_DIGITS,
      maximumFractionDigits: 1,
    })} mi`;
  }
  if (odometerUnit === 'hours') {
    return `${value.toLocaleString(getActiveLocaleTag(), LATIN_DIGITS)} hrs`;
  }
  return `${value.toLocaleString(getActiveLocaleTag(), LATIN_DIGITS)} km`;
}

export function odometerUnitSuffix(unit?: OdometerUnit): string {
  switch (unit ?? getSettingsSnapshot().odometerUnit) {
    case 'mi':
      return 'mi';
    case 'hours':
      return 'hrs';
    default:
      return 'km';
  }
}

/** "Hour meter" for equipment tracked in hours, otherwise "Odometer". */
export function usageMeterLabel(unit?: OdometerUnit): string {
  const key =
    (unit ?? getSettingsSnapshot().odometerUnit) === 'hours'
      ? 'common:meter.hourMeter'
      : 'common:meter.odometer';
  return isI18nReady()
    ? i18n.t(key)
    : key === 'common:meter.hourMeter'
      ? 'Hour meter'
      : 'Odometer';
}

export function usageMeterLabelWithUnit(unit?: OdometerUnit): string {
  const suffix = odometerUnitSuffix(unit);
  const resolved = unit ?? getSettingsSnapshot().odometerUnit;
  if (!isI18nReady()) {
    return `${usageMeterLabel(resolved)} (${suffix})`;
  }
  return i18n.t(
    resolved === 'hours'
      ? 'common:meter.labelWithUnitHours'
      : 'common:meter.labelWithUnit',
    { unit: suffix },
  );
}

export function formatDistance(value: number): string {
  return formatKm(value);
}

/**
 * Formats a display-unit amount for a text field WITHOUT losing precision.
 *
 * Two decimals are only safe for units whose display magnitude is O(1) or
 * larger. For m3 a 37.8541 L record displays as 0.0378541 m3, and a 2dp
 * round-trip collapses that to "0.04" -> 40 L, a 5.67% error on EVERY edit.
 * Imperial gallons need 3dp for the same reason.
 *
 * 12 significant digits sits well inside double precision (~15-17), so the
 * value survives base -> display -> base intact. Trailing zeros are trimmed, so
 * a whole-litre value still reads "37.8541" rather than "37.854100000000".
 *
 * Never use this for persistence — the DB stores REAL, not text.
 */
export function formatFillAmount(value: number): string {
  if (!Number.isFinite(value)) {
    return '';
  }
  return String(Number(value.toPrecision(12)));
}

export function convertLiters(value: number): number {
  return value * fillFactor(getSettingsSnapshot().fillUnit);
}

export function displayToBaseLiters(displayValue: number): number {
  return displayValue / fillFactor(getSettingsSnapshot().fillUnit);
}

export function baseLitersToDisplay(values: number[]): number[] {
  return values.map((v) => convertLiters(v));
}

export function fillUnitSuffix(): string {
  switch (getSettingsSnapshot().fillUnit) {
    case 'liter':
      return 'L';
    case 'gallon_us':
      return 'US gal';
    case 'gallon_imperial':
      return 'Imp gal';
    case 'kg':
      return 'kg';
    case 'm3':
      return 'm³';
    case 'gge':
      return 'GGE';
  }
}

/**
 * Stored price ($/litre) -> display price ($/fill unit). Price is an intensive
 * quantity (a ratio), so the factor INVERTS relative to volume: DIVIDE.
 */
export function convertPricePerFillUnit(pricePerLiter: number): number {
  return pricePerLiter / fillFactor(getSettingsSnapshot().fillUnit);
}

export function toBaseLiters(displayValue: number): number {
  return displayValue / fillFactor(getSettingsSnapshot().fillUnit);
}

/**
 * Display price ($/fill unit) -> stored price ($/litre). Price is an intensive
 * quantity (a ratio), so the factor INVERTS relative to volume: MULTIPLY.
 */
export function toPricePerBaseLiter(displayPrice: number): number {
  return displayPrice * fillFactor(getSettingsSnapshot().fillUnit);
}

export function formatEfficiency(litersPer100km: number): string {
  const settings = getSettingsSnapshot();
  const value = convertEfficiency(litersPer100km, settings.efficiencyUnit);
  if (!Number.isFinite(value)) {
    return '—';
  }
  return `${value.toLocaleString(getActiveLocaleTag(), { ...LATIN_DIGITS, maximumFractionDigits: 2 })} ${
    EFFICIENCY_LABELS[settings.efficiencyUnit]
  }`;
}

export function formatDateForDisplay(iso: string): string {
  const settings = getSettingsSnapshot();
  if (!iso) {
    return iso;
  }
  const clean = iso.split('T')[0];
  if (!/^\d{4}-\d{2}-\d{2}$/.test(clean)) {
    return iso;
  }
  const [y, m, d] = clean.split('-');
  switch (settings.dateFormat) {
    case 'DD-MM-YYYY':
      return `${d}-${m}-${y}`;
    case 'MM-DD-YYYY':
      return `${m}-${d}-${y}`;
    default:
      return clean;
  }
}

/**
 * Wraps left-to-right content in a Unicode isolate.
 *
 * A meta line that chains two or more LTR runs (a date, a number, a unit) with
 * a neutral separator renders in the wrong order inside an RTL paragraph,
 * because the separator takes the paragraph direction and the runs swap sides.
 * LRI…PDI keeps the whole string in its own left-to-right context, which works
 * the same on iOS, Android and web.
 */
export function ltrIsolate(text: string): string {
  return text === '' ? text : `\u2066${text}\u2069`;
}

/**
 * Translated display name for a stored fuel type, e.g. "Diesel" -> "دیزل".
 * Custom types added through the data lists have no translation and fall back
 * to their raw value.
 */
export function fuelTypeLabel(fuelType: string | null | undefined): string {
  const value = fuelType?.trim() ?? '';
  if (value === '') {
    return '';
  }
  if (isI18nReady()) {
    // `namespace:key` — i18next splits on the first `:`, so a dotted
    // `vehicles.fuelTypeOption.X` would be looked up in the default
    // namespace and never resolve.
    return i18n.t(`vehicles:fuelTypeOption.${value}`, { defaultValue: value });
  }
  return value;
}

/**
 * Record display name from its type list: the first type plus how many
 * others, e.g. "Car wash", "Car wash + 1 other", "Car wash + 2 others".
 * Uses i18next pluralization so Arabic/Russian forms are correct.
 * Type names themselves are user/backend data and stay untranslated.
 */
export function formatTypeName(types: string[]): string {
  const clean = types.map((t) => t.trim()).filter((t) => t !== '');
  if (clean.length === 0) {
    return '';
  }
  if (clean.length === 1) {
    return clean[0];
  }
  const rest = clean.length - 1;
  if (isI18nReady()) {
    return i18n.t('common:typeName.others', { name: clean[0], count: rest });
  }
  return `${clean[0]} + ${rest} other${rest === 1 ? '' : 's'}`;
}
