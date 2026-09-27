import type { SQLiteDatabase } from 'expo-sqlite';

import { type ThemePreference } from '@/lib/theme';

export type DateFormat = 'YYYY-MM-DD' | 'DD-MM-YYYY' | 'MM-DD-YYYY';

export type FillUnit =
  'liter' | 'gallon_us' | 'gallon_imperial' | 'kg' | 'm3' | 'gge';

export type EfficiencyUnit =
  | 'l100km'
  | 'kml'
  | 'km_us_gal'
  | 'km_imp_gal'
  | 'mile_l'
  | 'mile_us_gal'
  | 'mile_imp_gal'
  | 'liter_100mi'
  | 'gal_us_100mi'
  | 'gal_imp_100mi';

export type OdometerUnit = 'km' | 'mi' | 'hours';

export type AppSettings = {
  theme: ThemePreference;
  language: string;
  dateFormat: DateFormat;
  currency: string;
  customCurrencyCode: string;
  customCurrencySymbol: string;
  showThreeDecimals: boolean;
  showDecimalDigits: boolean;
  odometerUnit: OdometerUnit;
  fillUnit: FillUnit;
  efficiencyUnit: EfficiencyUnit;
  reminderAdvanceKm: number;
  reminderTime: string;
  reminderRefueling: boolean;
  reminderTirePressure: boolean;
  reminderGasStation: boolean;
};

export const DEFAULT_SETTINGS: AppSettings = {
  theme: 'auto',
  language: 'en',
  dateFormat: 'YYYY-MM-DD',
  currency: 'USD',
  customCurrencyCode: '',
  customCurrencySymbol: '',
  showThreeDecimals: true,
  showDecimalDigits: true,
  odometerUnit: 'km',
  fillUnit: 'liter',
  efficiencyUnit: 'l100km',
  reminderAdvanceKm: 500,
  reminderTime: '09:00',
  reminderRefueling: true,
  reminderTirePressure: true,
  reminderGasStation: false,
};

export const CURRENCIES = [
  { code: 'USD', symbol: '$' },
  { code: 'EUR', symbol: '€' },
  { code: 'GBP', symbol: '£' },
  { code: 'JPY', symbol: '¥' },
  { code: 'CAD', symbol: 'C$' },
  { code: 'AUD', symbol: 'A$' },
  { code: 'CHF', symbol: 'CHF' },
  { code: 'CNY', symbol: '¥' },
] as const;

export function currencySymbol(code: string): string {
  return CURRENCIES.find((c) => c.code === code)?.symbol ?? '';
}

export function currencySymbolFor(settings: AppSettings): string {
  if (settings.currency === 'custom') {
    return settings.customCurrencySymbol || '$';
  }
  return currencySymbol(settings.currency) || '$';
}

export const DATE_FORMATS: DateFormat[] = [
  'YYYY-MM-DD',
  'DD-MM-YYYY',
  'MM-DD-YYYY',
];

export const FILL_UNITS: { key: FillUnit; label: string }[] = [
  { key: 'liter', label: 'Liter' },
  { key: 'gallon_us', label: 'Gallon US' },
  { key: 'gallon_imperial', label: 'Gallon Imperial' },
  { key: 'kg', label: 'Weight (kg)' },
  { key: 'm3', label: 'Cubic meter (m³)' },
  { key: 'gge', label: 'GGE' },
];

export const EFFICIENCY_UNITS: { key: EfficiencyUnit; label: string }[] = [
  { key: 'l100km', label: 'L/100km' },
  { key: 'kml', label: 'km/L' },
  { key: 'km_us_gal', label: 'km/US gal' },
  { key: 'km_imp_gal', label: 'km/Imperial gal' },
  { key: 'mile_l', label: 'mile/L' },
  { key: 'mile_us_gal', label: 'mile/US gal' },
  { key: 'mile_imp_gal', label: 'mile/Imperial gal' },
  { key: 'liter_100mi', label: 'Liter/100mi' },
  { key: 'gal_us_100mi', label: 'Gal US/100mi' },
  { key: 'gal_imp_100mi', label: 'Imperial Gal/100mi' },
];

let snapshot: AppSettings = { ...DEFAULT_SETTINGS };

type SettingsListener = () => void;
const listeners = new Set<SettingsListener>();

export function subscribeSettings(listener: SettingsListener): () => void {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

function notifySettings(): void {
  for (const listener of listeners) {
    listener();
  }
}

export function getSettingsSnapshot(): AppSettings {
  return snapshot;
}

export function setSettingsSnapshot(next: AppSettings): void {
  snapshot = next;
  notifySettings();
}

function parseValue(key: keyof AppSettings, value: string): unknown {
  switch (key) {
    case 'theme':
    case 'language':
    case 'dateFormat':
    case 'currency':
    case 'customCurrencyCode':
    case 'customCurrencySymbol':
    case 'odometerUnit':
    case 'fillUnit':
    case 'efficiencyUnit':
    case 'reminderTime':
      return value;
    case 'reminderAdvanceKm':
      return Number.isFinite(Number(value)) ? Number(value) : 0;
    case 'showThreeDecimals':
    case 'showDecimalDigits':
    case 'reminderRefueling':
    case 'reminderTirePressure':
    case 'reminderGasStation':
      return value === '1';
    default:
      return value;
  }
}

export async function loadSettings(db: SQLiteDatabase): Promise<AppSettings> {
  const rows = await db.getAllAsync<{ key: string; value: string }>(
    'SELECT key, value FROM app_settings',
  );
  const next: AppSettings = { ...DEFAULT_SETTINGS };
  for (const row of rows) {
    const key = row.key as keyof AppSettings;
    if (key in next) {
      (next as Record<string, unknown>)[key] = parseValue(key, row.value);
    }
  }
  setSettingsSnapshot(next);
  return next;
}

export async function saveSettings(
  db: SQLiteDatabase,
  patch: Partial<AppSettings>,
): Promise<AppSettings> {
  const next = { ...snapshot, ...patch };
  for (const [key, value] of Object.entries(patch)) {
    const stored =
      typeof value === 'boolean' ? (value ? '1' : '0') : String(value);
    await db.runAsync(
      `INSERT INTO app_settings (key, value, updated_at)
       VALUES (?, ?, datetime('now'))
       ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = datetime('now')`,
      key,
      stored,
    );
  }
  snapshot = next;
  // Subscribers (useSettingsSnapshot) format money/units/dates from this
  // snapshot, so every write has to notify them.
  notifySettings();
  return next;
}

const LAST_VEHICLE_KEY = 'lastVehicleId';

export async function getLastVehicleId(
  db: SQLiteDatabase,
): Promise<number | null> {
  const row = await db.getFirstAsync<{ value: string }>(
    'SELECT value FROM app_settings WHERE key = ?',
    LAST_VEHICLE_KEY,
  );
  if (!row) {
    return null;
  }
  const id = Number(row.value);
  return Number.isFinite(id) && id > 0 ? id : null;
}

export async function setLastVehicleId(
  db: SQLiteDatabase,
  id: number | null,
): Promise<void> {
  if (id == null) {
    await db.runAsync(
      'DELETE FROM app_settings WHERE key = ?',
      LAST_VEHICLE_KEY,
    );
    return;
  }
  await db.runAsync(
    `INSERT INTO app_settings (key, value, updated_at)
     VALUES (?, ?, datetime('now'))
     ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = datetime('now')`,
    LAST_VEHICLE_KEY,
    String(id),
  );
}
