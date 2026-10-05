import { gcm } from '@noble/ciphers/aes.js';
import { pbkdf2 } from '@noble/hashes/pbkdf2.js';
import { sha256 } from '@noble/hashes/sha2.js';
import * as Crypto from 'expo-crypto';

import {
  BackupError,
  IV_BYTES,
  KEY_BYTES,
  PBKDF2_ITERATIONS,
  SALT_BYTES,
} from './types';

/**
 * AES-256-GCM with PBKDF2-HMAC-SHA256 key derivation.
 *
 * Why `@noble/*` rather than a native module: `expo-crypto` provides secure
 * random bytes and digests but no symmetric cipher and no PBKDF2, so it cannot
 * satisfy this spec alone. A native AES module would need a config plugin, a
 * prebuild and a rebuild for every platform. `@noble/ciphers` and
 * `@noble/hashes` are pure JS, audited, and therefore identical on Android and
 * web — which matters because a user must be able to write a backup on one
 * platform and restore it on the other.
 */

const encoder = new TextEncoder();
const decoder = new TextDecoder();

/** Base64 without relying on Node's Buffer or btoa, so web and native match. */
export function toBase64(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i += 1) {
    binary += String.fromCharCode(bytes[i]!);
  }
  if (typeof globalThis.btoa === 'function') {
    return globalThis.btoa(binary);
  }
  // React Native without a btoa polyfill.
  const base64chars =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  let output = '';
  for (let i = 0; i < bytes.length; i += 3) {
    const b0 = bytes[i]!;
    const b1 = bytes[i + 1];
    const b2 = bytes[i + 2];
    output += base64chars[b0 >> 2];
    output += base64chars[((b0 & 3) << 4) | ((b1 ?? 0) >> 4)];
    output +=
      b1 === undefined ? '=' : base64chars[((b1 & 15) << 2) | ((b2 ?? 0) >> 6)];
    output += b2 === undefined ? '=' : base64chars[b2 & 63];
  }
  return output;
}

export function fromBase64(value: string): Uint8Array {
  if (typeof globalThis.atob === 'function') {
    const binary = globalThis.atob(value);
    const out = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i += 1) {
      out[i] = binary.charCodeAt(i);
    }
    return out;
  }
  const base64chars =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  const clean = value.replace(/[^A-Za-z0-9+/]/g, '');
  const out = new Uint8Array(Math.floor((clean.length * 3) / 4));
  let outIndex = 0;
  for (let i = 0; i < clean.length; i += 4) {
    const n =
      (base64chars.indexOf(clean[i]!) << 18) |
      (base64chars.indexOf(clean[i + 1] ?? 'A') << 12) |
      ((base64chars.indexOf(clean[i + 2] ?? 'A') & 63) << 6) |
      (base64chars.indexOf(clean[i + 3] ?? 'A') & 63);
    if (outIndex < out.length) out[outIndex++] = (n >> 16) & 255;
    if (outIndex < out.length) out[outIndex++] = (n >> 8) & 255;
    if (outIndex < out.length) out[outIndex++] = n & 255;
  }
  return out;
}

/** CSPRNG. Never Math.random — a predictable salt or IV defeats the cipher. */
export function randomBytes(length: number): Uint8Array {
  const bytes = Crypto.getRandomBytes(length);
  if (bytes.length !== length) {
    throw new BackupError(
      'random_unavailable',
      `Secure random generator returned ${bytes.length} bytes, expected ${length}.`,
    );
  }
  return bytes;
}

/**
 * Derives a 256-bit key. Synchronous and intentionally not interruptible: the
 * 600k iterations are the point, and yielding mid-derivation would not reduce
 * the total work. Callers MUST show a busy state.
 */
export function deriveKey(
  password: string,
  salt: Uint8Array,
  iterations: number = PBKDF2_ITERATIONS,
): Uint8Array {
  return pbkdf2(sha256, password, salt, { c: iterations, dkLen: KEY_BYTES });
}

export type Ciphertext = {
  salt: string;
  iv: string;
  iterations: number;
  /** base64 of ciphertext with the 16-byte GCM tag appended. */
  ciphertext: string;
};

export function encryptJson(
  plaintext: string,
  password: string,
  iterations: number = PBKDF2_ITERATIONS,
): Ciphertext {
  if (typeof password !== 'string' || password.length === 0) {
    throw new BackupError(
      'empty_password',
      'A password is required to encrypt a backup.',
    );
  }
  if (iterations < PBKDF2_ITERATIONS) {
    // Refuse to weaken a file we ourselves produced.
    throw new BackupError(
      'weak_iterations',
      `Refusing to encrypt with ${iterations} iterations; minimum is ${PBKDF2_ITERATIONS}.`,
    );
  }
  const salt = randomBytes(SALT_BYTES);
  const iv = randomBytes(IV_BYTES);
  const key = deriveKey(password, salt, iterations);
  // @noble appends the 16-byte tag to the ciphertext, which is what we base64.
  const sealed = gcm(key, iv).encrypt(encoder.encode(plaintext));
  return {
    salt: toBase64(salt),
    iv: toBase64(iv),
    iterations,
    ciphertext: toBase64(sealed),
  };
}

/**
 * Decrypts and AUTHENTICATES. A wrong password and a tampered file are
 * indistinguishable by design — GCM verifies the tag before releasing any
 * plaintext — and both surface as `decrypt_failed` so the caller cannot be used
 * as an oracle.
 */
export function decryptToJson(
  sealed: { salt: string; iv: string; iterations: number; ciphertext: string },
  password: string,
): string {
  if (typeof password !== 'string' || password.length === 0) {
    throw new BackupError('empty_password', 'A password is required.');
  }
  if (
    !Number.isInteger(sealed.iterations) ||
    sealed.iterations < PBKDF2_ITERATIONS
  ) {
    throw new BackupError(
      'weak_iterations',
      `This file claims ${String(sealed.iterations)} KDF iterations, below the supported minimum of ${PBKDF2_ITERATIONS}. It was not produced by this app.`,
    );
  }
  let salt: Uint8Array;
  let iv: Uint8Array;
  let data: Uint8Array;
  try {
    salt = fromBase64(sealed.salt);
    iv = fromBase64(sealed.iv);
    data = fromBase64(sealed.ciphertext);
  } catch (cause) {
    throw new BackupError(
      'corrupt_file',
      'The backup file is not valid base64 and appears to be corrupt.',
      cause,
    );
  }
  if (salt.length !== SALT_BYTES || iv.length !== IV_BYTES) {
    throw new BackupError(
      'corrupt_file',
      'The backup file has a malformed salt or initialisation vector.',
    );
  }
  if (data.length < 16) {
    throw new BackupError(
      'corrupt_file',
      'The backup file is shorter than an authentication tag.',
    );
  }
  const key = deriveKey(password, salt, sealed.iterations);
  try {
    return decoder.decode(gcm(key, iv).decrypt(data));
  } catch (cause) {
    throw new BackupError(
      'decrypt_failed',
      'Incorrect password, or the file has been modified.',
      cause,
    );
  }
}
