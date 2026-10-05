/**
 * `expo-crypto` test shim.
 *
 * WHY THIS FILE EXISTS
 * --------------------
 * `expo-crypto@57` ships ESM that the Jest transform ignores, and even once
 * transformed it dispatches to a native module that does not exist under Node.
 * Both failures happen at IMPORT time, so a suite cannot `jest.mock` its way
 * out from inside the test body.
 *
 * `jest.config.js` maps `^expo-crypto$` here instead. That keeps the real
 * module on its own path (so `jest.mock('expo-crypto')` still works) while
 * letting `src/backup/crypto.ts` import normally.
 *
 * `getRandomBytes` MUST stay cryptographically secure: the backup format uses
 * it for the PBKDF2 salt and the AES-GCM IV. Node's `webcrypto` is the exact
 * same CSPRNG the native module wraps, so tests still exercise real entropy.
 */
import { webcrypto } from 'node:crypto';

export function getRandomBytes(byteCount: number): Uint8Array {
  return webcrypto.getRandomValues(new Uint8Array(byteCount));
}

/** Present for API parity; the backup code never calls the digest helpers. */
export async function digestStringAsync(
  _algorithm: string,
  _data: string,
): Promise<string> {
  throw new Error('digestStringAsync is not used by src/backup');
}

export async function getRandomBytesAsync(
  byteCount: number,
): Promise<Uint8Array> {
  return getRandomBytes(byteCount);
}
