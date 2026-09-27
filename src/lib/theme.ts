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
 *
 * `palette` must be passed in (from `useAppTheme()`) so light and dark both
 * resolve the correct variant; there is no implicit default.
 */
export function mymovoStatusColor(
  status: VehicleStatus,
  palette: Palette,
): string {
  switch (status) {
    case 'moving':
    case 'online':
      return palette.live;
    case 'idle':
    case 'warning':
      return palette.amber;
    case 'offline':
    case 'muted':
      return palette.slate;
    case 'breach':
    case 'error':
      return palette.danger;
  }
}

const DARK_CHART_COLORS = [
  '#F2A93B',
  '#55D0C2',
  '#E2574C',
  '#4C9AF2',
  '#A78BFA',
  '#5BC86B',
  '#8A939C',
];

const LIGHT_CHART_COLORS = [
  '#B97A0A',
  '#0B7A72',
  '#C0392B',
  '#2F6FB5',
  '#7A4FC0',
  '#127A42',
  '#5C6670',
];

/** Categorical chart colors, one per scheme, ordered for maximum adjacent contrast. */
export function chartColors(palette: Palette): string[] {
  return palette === DARK ? DARK_CHART_COLORS : LIGHT_CHART_COLORS;
}

export type ThemeVars = Record<string, string>;

function toTriplet(hex: string): string {
  const value = hex.replace('#', '');
  const r = parseInt(value.slice(0, 2), 16);
  const g = parseInt(value.slice(2, 4), 16);
  const b = parseInt(value.slice(4, 6), 16);
  return `${r} ${g} ${b}`;
}

/**
 * Same color at a different opacity, for accents that need a tint of a theme
 * color (dividers, spines, soft badges) without hardcoding a light-only value.
 */
export function hexWithAlpha(hex: string, alpha: number): string {
  const value = hex.replace('#', '');
  const r = parseInt(value.slice(0, 2), 16);
  const g = parseInt(value.slice(2, 4), 16);
  const b = parseInt(value.slice(4, 6), 16);
  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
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

const THEME_STYLE_ID = 'vehico-theme-vars';

/**
 * Publishes the palette as CSS custom properties on the document root (web).
 *
 * `SettingsProvider` sets the same variables inline on its own view, but a
 * React Native `Modal` renders in a portal outside that view, where a
 * `bg-card` / `text-foreground` utility would find no variable and resolve to
 * nothing — a transparent sheet. Mirroring the palette on `:root` keeps every
 * surface themed regardless of where it is mounted. No-op on native, where
 * `vars()` on the view is the mechanism.
 */
export function publishDocumentThemeVars(scheme: ColorScheme): void {
  if (typeof document === 'undefined' || !document.head) {
    return;
  }
  const declarations = Object.entries(themeVars(scheme))
    .map(([key, value]) => `${key}:${value}`)
    .join(';');
  let tag = document.getElementById(THEME_STYLE_ID) as HTMLStyleElement | null;
  if (!tag) {
    tag = document.createElement('style');
    tag.id = THEME_STYLE_ID;
    document.head.appendChild(tag);
  }
  const text = `:root{${declarations}}`;
  if (tag.textContent !== text) {
    tag.textContent = text;
  }
}
