export type ThemePreference = 'light' | 'dark' | 'auto';
export type ColorScheme = 'light' | 'dark';

export type Palette = {
  background: string;
  backgroundElevated: string;
  card: string;
  border: string;
  foreground: string;
  foregroundMuted: string;
  brand: string;
  teal: string;
  danger: string;
  onBrand: string;
};

export const DARK: Palette = {
  background: '#12161A',
  backgroundElevated: '#1B2127',
  card: '#232B32',
  border: '#2A323A',
  foreground: '#F2F4F6',
  foregroundMuted: '#8A939C',
  brand: '#F2A93B',
  teal: '#55D0C2',
  danger: '#E2574C',
  onBrand: '#12161A',
};

export const LIGHT: Palette = {
  background: '#F5F6F8',
  backgroundElevated: '#E9EDF0',
  card: '#FFFFFF',
  border: '#D8DEE4',
  foreground: '#15191D',
  foregroundMuted: '#6A7480',
  brand: '#DF8E1A',
  teal: '#0FA397',
  danger: '#D64540',
  onBrand: '#1A1D21',
};

export function paletteFor(scheme: ColorScheme): Palette {
  return scheme === 'light' ? LIGHT : DARK;
}

export type ThemeVars = Record<string, string>;

function toTriplet(hex: string): string {
  const value = hex.replace('#', '');
  const r = parseInt(value.slice(0, 2), 16);
  const g = parseInt(value.slice(2, 4), 16);
  const b = parseInt(value.slice(4, 6), 16);
  return `${r} ${g} ${b}`;
}

export function themeVars(scheme: ColorScheme): ThemeVars {
  const p = paletteFor(scheme);
  return {
    '--color-background': toTriplet(p.background),
    '--color-background-elevated': toTriplet(p.backgroundElevated),
    '--color-card': toTriplet(p.card),
    '--color-brand': toTriplet(p.brand),
    '--color-teal': toTriplet(p.teal),
    '--color-danger': toTriplet(p.danger),
    '--color-foreground': toTriplet(p.foreground),
    '--color-foreground-muted': toTriplet(p.foregroundMuted),
    '--color-border': toTriplet(p.border),
    '--color-on-brand': toTriplet(p.onBrand),
  };
}

export function resolveScheme(
  preference: ThemePreference,
  system: ColorScheme,
): ColorScheme {
  return preference === 'auto' ? system : preference;
}