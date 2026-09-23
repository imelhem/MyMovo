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
  live: string;
  amber: string;
  slate: string;
  onBrand: string;
};

export const DARK: Palette = {
  background: '#0B0D0F',
  backgroundElevated: '#1A1F25',
  card: '#121519',
  border: '#27292B',
  foreground: '#F4F1EA',
  foregroundMuted: '#92918E',
  brand: '#FF5A1F',
  teal: '#55D0C2',
  danger: '#E5484D',
  live: '#3DDC84',
  amber: '#FFC247',
  slate: '#6B7580',
  onBrand: '#0B0D0F',
};

export const LIGHT: Palette = {
  background: '#F5F6F8',
  backgroundElevated: '#E9EDF0',
  card: '#FFFFFF',
  border: '#D8DEE4',
  foreground: '#15191D',
  foregroundMuted: '#6A7480',
  brand: '#FF5A1F',
  teal: '#0FA397',
  danger: '#E5484D',
  live: '#1FA35C',
  amber: '#B97A0A',
  slate: '#6B7580',
  onBrand: '#1A1D21',
};

export function paletteFor(scheme: ColorScheme): Palette {
  return scheme === 'light' ? LIGHT : DARK;
}

export type VehicleStatus =
  | 'moving'
  | 'online'
  | 'idle'
  | 'warning'
  | 'offline'
  | 'muted'
  | 'breach'
  | 'error';

/**
 * Single status-color mapping for the whole app (map pins, list rows,
 * notifications): live = moving/online, amber = idle/warning,
 * slate = offline/muted, alert = breach/error. Do not introduce new
 * status colors elsewhere — use this helper.
 */
export function vehicoStatusColor(status: VehicleStatus): string {
  switch (status) {
    case 'moving':
    case 'online':
      return DARK.live;
    case 'idle':
    case 'warning':
      return DARK.amber;
    case 'offline':
    case 'muted':
      return DARK.slate;
    case 'breach':
    case 'error':
      return DARK.danger;
  }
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
    '--color-live': toTriplet(p.live),
    '--color-amber': toTriplet(p.amber),
    '--color-slate': toTriplet(p.slate),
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
