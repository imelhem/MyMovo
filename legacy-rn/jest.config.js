/**
 * Jest configuration.
 *
 * TOOLCHAIN CHOICE — `@react-native/jest-preset`, NOT `jest-expo`.
 *
 * `jest-expo@57` appends its own `setup.js`, which runs Expo's
 * `async-require/setupHMR.ts`. That file does:
 *
 *     if (typeof window !== 'undefined') { ... window.addEventListener(...) }
 *
 * The React Native environment defines a PARTIAL `window` global — truthy, but
 * without `addEventListener` — so every suite dies with
 * "window.addEventListener is not a function". It fails in a PRESET setupFile,
 * which Jest runs BEFORE any project-level setup file, so a polyfill in
 * `test/setup.ts` cannot run early enough.
 *
 * The RN preset gives us everything these suites actually need — the RN/Expo
 * Babel transform, the `@/` alias hook, TypeScript mapping, and an environment
 * with `window` already defined — without dragging in the web/HMR runtime.
 * Expo packages stay in `transformIgnorePatterns` below so they still compile.
 *
 * `node:sqlite` (test/support/sqlite-adapter.ts) is a plain Node module, so it
 * works under any environment. CI MUST pin Node 24.
 */
const transformNodeModules = [
  'react-native',
  '@react-native',
  '@react-native-community',
  '@react-native-async-storage',
  'expo(nent)?',
  '@expo(nent)?',
  '@expo-google-fonts',
  'expo-router',
  'expo-modules-core',
  'expo-sqlite',
  'expo-localization',
  'react-navigation',
  '@react-navigation',
  'nativewind',
  'react-native-css-interop',
  'react-native-reanimated',
  'react-native-worklets',
  'react-native-svg',
  // `@noble/*` (used by `src/backup/crypto.ts` for AES-GCM and PBKDF2) is pure
  // ESM. Metro consumes that natively; Jest needs Babel to down-level it.
  // Skipping this makes every backup suite die with "Cannot use import
  // statement outside a module" pointing at `@noble/ciphers/aes.js`.
  '@noble',
  // NOTE: `i18next` / `react-i18next` are deliberately NOT listed. They ship
  // CommonJS builds that must be consumed untransformed; transforming them
  // drags in `react-native-css-interop`'s web runtime, which touches
  // `document.styleSheets` at module scope and breaks the node-side suites.
].join('|');

module.exports = {
  preset: '@react-native/jest-preset',

  setupFilesAfterEnv: ['<rootDir>/test/setup.ts'],

  moduleNameMapper: {
    // Real SQLite over `expo-sqlite`. This is the single most important line
    // in this file: mocking SQL away would make the migration and CASCADE
    // tests assert nothing about actual SQLite behaviour.
    //
    // NOTE the target is the SHIM, not the adapter. Mapping straight to the
    // adapter would mean a test doing `jest.mock('expo-sqlite', ...)` mocks the
    // adapter itself, and a direct import resolves to the same module.
    '^expo-sqlite$': '<rootDir>/test/support/expo-sqlite-shim.ts',

    // The backup feature touches native-only modules that fail at IMPORT time.
    //
    //   expo-crypto    -> node webcrypto (real CSPRNG for salt/IV)
    //   expo-constants -> app.json (version follows the app config)
    //
    // `expo-file-system` is deliberately NOT mapped here. `test/setup.ts`
    // already registers a legacy-API `jest.mock('expo-file-system')` for every
    // suite, and `jest.mock` keys its registry by RESOLVED path. Mapping the
    // package name onto the shim would make that existing mock hijack the shim
    // itself, so every `File`/`Directory` in the backup suite would silently
    // resolve to an empty legacy stub. Instead the backup suite overrides the
    // mock locally with a factory that requires the shim by relative path --
    // see test/integration/backup/restore.test.ts.
    '^expo-crypto$': '<rootDir>/test/support/expo-crypto-mock.ts',
    '^expo-constants$': '<rootDir>/test/support/expo-constants-mock.ts',

    '^@/(.*)$': '<rootDir>/src/$1',
  },

  transformIgnorePatterns: [
    `node_modules/(?!(${transformNodeModules})/)`,
    'node_modules/@testing-library/',
  ],

  collectCoverageFrom: [
    'src/db/**/*.ts',
    'src/utils/**/*.ts',
    'src/i18n/**/*.ts',
    'src/context/**/*.tsx',
  ],
  coverageReporters: ['text-summary', 'lcov'],

  // Deliberately NOT set yet: Sprint 1 covers db + utils only, and a UI
  // threshold would be theatre on day one. Raise once coverage is real.
  // coverageThreshold: { global: { statements: 40, branches: 35, functions: 40, lines: 40 } },

  maxWorkers: '50%',
  clearMocks: true,
  restoreMocks: true,
  verbose: false,

  /**
   * Content-hashed file metadata.
   *
   * Jest's default haste map keys on mtime + size, which can miss an edit made
   * within the same filesystem timestamp tick and then execute a STALE
   * transform. `npx jest --clearCache` is the escape hatch if results ever look
   * impossible.
   */
  haste: { computeSha1: true },
};
