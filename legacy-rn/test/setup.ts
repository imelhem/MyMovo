import { DEFAULT_SETTINGS, setSettingsSnapshot } from '@/db/settings';

/**
 * Global test setup.
 *
 * The single most important line here is the settings reset. `src/db/settings.ts`
 * keeps a MODULE-LEVEL MUTABLE SINGLETON (`setSettingsSnapshot` / `getSettingsSnapshot`)
 * because the React tree needs synchronous reads outside the async DB layer.
 *
 * That is a reasonable production trade-off and a terrible test hazard: without
 * resetting it, `getSettingsSnapshot()` leaks between tests and the *order* of
 * your test file silently changes the result. Every test that touches
 * `src/utils/format.ts` depends on this line.
 */
beforeEach(() => {
  setSettingsSnapshot({ ...DEFAULT_SETTINGS });
});

// Deterministic money formatting regardless of host ICU/locale.
process.env.TZ = 'UTC';

/**
 * nativewind's runtime (`react-native-css-interop`) is on the JSX path for every
 * `.tsx` file — `babel.config.js` sets `jsxImportSource: 'nativewind'`, so JSX
 * compiles to `nativewind/jsx-runtime` -> css-interop. It reads browser APIs at
 * MODULE SCOPE, so these stubs must exist before any test module is imported.
 *
 * Do NOT `jest.mock('react-native-css-interop')`: it is required for rendering,
 * and stubbing it breaks every `.tsx` suite. Give it a DOM instead.
 */
const g = globalThis as Record<string, unknown>;
const win = (g.window ?? {}) as Record<string, unknown>;

const styleSheetLike = {
  getPropertyValue: () => '',
  cssRules: [],
  insertRule: () => 0,
  deleteRule: () => undefined,
};

const styleLike = {
  getPropertyValue: () => '',
  setProperty: () => undefined,
  removeProperty: () => undefined,
};

const makeElement = () => ({
  style: styleLike,
  setAttribute: () => undefined,
  getAttribute: () => null,
  appendChild: () => undefined,
  removeChild: () => undefined,
  insertBefore: () => undefined,
});

/**
 * css-interop's web runtime walks a surprising amount of DOM at MODULE SCOPE:
 *   color-scheme.ts   -> document.styleSheets[0].getPropertyValue,
 *                        window.document.getElementsByTagName, ...
 *   stylesheet.ts     -> window.getComputedStyle(...).getPropertyValue
 * It runs before any test body, so it cannot be patched lazily from a test.
 *
 * IMPORTANT: `globalThis.document` and `globalThis.window.document` are NOT the
 * same object in the React Native test environment. Both must be populated or
 * the runtime reads whichever one is missing a method.
 */
const documentStub = {
  documentElement: { dir: 'ltr', lang: 'en', style: styleLike },
  head: makeElement(),
  body: makeElement(),
  styleSheets: [styleSheetLike],
  createElement: makeElement,
  createTextNode: () => ({}),
  getElementsByTagName: () => [],
  getElementsByClassName: () => [],
  querySelector: () => null,
  querySelectorAll: () => [],
  getElementById: () => null,
  addEventListener: () => undefined,
  removeEventListener: () => undefined,
};

g.document = documentStub;
win.document = documentStub;

// css-interop watches for the Expo StyleSheet being injected after startup.
class NoopObserver {
  observe(): void {}
  unobserve(): void {}
  disconnect(): void {}
  takeRecords(): unknown[] {
    return [];
  }
}
const observers = [
  'MutationObserver',
  'ResizeObserver',
  'IntersectionObserver',
] as const;
for (const name of observers) {
  g[name] ??= NoopObserver;
  win[name] ??= NoopObserver;
}

// color-scheme.ts does getElementsByTagName('head')[0]; return a real node.
(documentStub.getElementsByTagName as (tag: string) => unknown[]) = (tag) =>
  tag === 'head' ? [documentStub.head] : [];

win.getComputedStyle ??= () => styleLike;
win.addEventListener ??= () => undefined;
win.removeEventListener ??= () => undefined;
win.dispatchEvent ??= () => false;
win.matchMedia ??= () => ({
  matches: false,
  addListener: () => undefined,
  removeListener: () => undefined,
  addEventListener: () => undefined,
  removeEventListener: () => undefined,
  dispatchEvent: () => false,
});
win.requestAnimationFrame ??= (cb: (t: number) => void) =>
  setTimeout(() => cb(0), 0);
win.cancelAnimationFrame ??= (id: unknown) => clearTimeout(id as never);
g.window = win;

g.getComputedStyle ??= win.getComputedStyle;
g.addEventListener ??= win.addEventListener;
g.removeEventListener ??= win.removeEventListener;
g.matchMedia ??= win.matchMedia;
g.MutationObserver ??= NoopObserver;
g.requestAnimationFrame ??= win.requestAnimationFrame;
g.cancelAnimationFrame ??= win.cancelAnimationFrame;

// AsyncStorage ships an official jest mock. It is required because
// `src/utils/format.ts` -> `@/i18n` -> `@/i18n/languageService` imports it,
// so ANY test touching format.ts drags in the native module.
jest.mock('@react-native-async-storage/async-storage', () =>
  require('@react-native-async-storage/async-storage/jest/async-storage-mock'),
);

jest.mock('expo-localization', () => ({
  getLocales: () => [
    { languageTag: 'en-US', languageCode: 'en', regionCode: 'US' },
  ],
  getCalendars: () => [],
}));

jest.mock('expo-notifications', () => ({
  scheduleNotificationAsync: jest.fn(async () => 'test-notification-id'),
  cancelScheduledNotificationAsync: jest.fn(async () => undefined),
  requestPermissionsAsync: jest.fn(async () => ({ granted: true })),
  setNotificationHandler: jest.fn(),
  addNotificationReceivedListener: jest.fn(() => ({ remove: jest.fn() })),
  getPermissionsAsync: jest.fn(async () => ({ granted: true })),
}));

jest.mock('expo-device', () => ({
  isDevice: false,
  deviceName: 'jest',
  osName: 'jest',
}));

jest.mock('expo-file-system', () => ({
  Paths: { document: '/tmp', cache: '/tmp' },
  Directory: class {},
  File: class {},
  copy: jest.fn(async () => undefined),
  delete: jest.fn(async () => undefined),
  write: jest.fn(async () => undefined),
}));
