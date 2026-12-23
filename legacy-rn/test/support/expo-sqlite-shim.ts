/**
 * `expo-sqlite` test shim.
 *
 * WHY THIS FILE EXISTS
 * --------------------
 * `jest.config.js` maps `^expo-sqlite$` -> `test/support/sqlite-adapter.ts`.
 * That means a test which does `jest.mock('expo-sqlite', factory)` would mock
 * THE ADAPTER ITSELF, so a direct `import { openTestDatabase } from
 * '../support/sqlite-adapter'` would receive the mock and lose the function.
 *
 * Mapping to this shim instead keeps the adapter on its own module path, so a
 * test can import the real adapter AND mock the `expo-sqlite` surface freely.
 */
export * from './sqlite-adapter';
export {
  openTestDatabase,
  closeTestDatabase,
  pragma,
  bit,
} from './sqlite-adapter';
export type { TestDatabase } from './sqlite-adapter';
