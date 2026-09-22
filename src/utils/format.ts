import {
  currencySymbolFor,
  getSettingsSnapshot,
  type EfficiencyUnit,
  type FillUnit,
  type OdometerUnit,
} from '@/db/settings';

const KM_TO_MI = 0.621371;

const FILL_FACTORS: Record<FillUnit, number> = {
  liter: 1,
  gallon_us: 1 / 3.78541,
  gallon_imperial: 1 / 4.54609,
  kg: 0.74,
  m3: 1 / 1000,
  gge: 1 / 3.78541,
};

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

function convertEfficiency(litersPer100km: number, unit: EfficiencyUnit): number {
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

export function formatMoney(value: number): string {  const settings = getSettingsSnapshot();
  const decimals = settings.showDecimalDigits ? 2 : 0;
  const formatted = value.toLocaleString('en-US', {
    minimumFractionDigits: decimals,
    maximumFractionDigits: decimals,
  });
  return `${currencySymbolFor(settings)}${formatted}`;
}

export function formatPrice(value: number): string {
  const settings = getSettingsSnapshot();
  const decimals = settings.showThreeDecimals ? 3 : 2;
  return `${currencySymbolFor(settings)}${value.toLocaleString('en-US', {
    minimumFractionDigits: decimals,
    maximumFractionDigits: decimals,
  })}`;
}

export function formatKm(value: number, unit?: OdometerUnit): string {
  const settings = getSettingsSnapshot();
  const odometerUnit = unit ?? settings.odometerUnit;
  if (odometerUnit === 'mi') {
    return `${(value * KM_TO_MI).toLocaleString('en-US', {
      maximumFractionDigits: 1,
    })} mi`;
  }
  if (odometerUnit === 'hours') {
    return `${value.toLocaleString('en-US')} hrs`;
  }
  return `${value.toLocaleString('en-US')} km`;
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

export function formatDistance(value: number): string {
  return formatKm(value);
}

export function convertLiters(value: number): number {
  return value * FILL_FACTORS[getSettingsSnapshot().fillUnit];
}

export function displayToBaseLiters(displayValue: number): number {
  return displayValue / FILL_FACTORS[getSettingsSnapshot().fillUnit];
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

export function convertPricePerFillUnit(pricePerLiter: number): number {
  const settings = getSettingsSnapshot();
  return pricePerLiter * FILL_FACTORS[settings.fillUnit];
}

export function toBaseLiters(displayValue: number): number {
  return displayValue / FILL_FACTORS[getSettingsSnapshot().fillUnit];
}

export function toPricePerBaseLiter(displayPrice: number): number {
  return displayPrice / FILL_FACTORS[getSettingsSnapshot().fillUnit];
}

export function formatEfficiency(litersPer100km: number): string {
  const settings = getSettingsSnapshot();
  const value = convertEfficiency(litersPer100km, settings.efficiencyUnit);
  if (!Number.isFinite(value)) {
    return '—';
  }
  return `${value.toLocaleString('en-US', { maximumFractionDigits: 2 })} ${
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
 * Record display name from its type list: the first type plus how many
 * others, e.g. "Car wash", "Car wash + 1 other", "Car wash + 2 others".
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
  return `${clean[0]} + ${rest} other${rest === 1 ? '' : 's'}`;
}