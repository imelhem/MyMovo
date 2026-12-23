/**
 * Backup crypto unit tests.
 *
 * These tests are the security contract for the `.mymovo` format. They pin the
 * parameters that make the format safe AND the failure modes that keep it safe:
 *
 *   - AES-256-GCM with a 32-byte key, 12-byte IV, 16-byte auth tag.
 *   - PBKDF2-HMAC-SHA256 at >= 600,000 iterations, 16-byte random salt.
 *   - A wrong password and a tampered ciphertext must BOTH fail as
 *     `decrypt_failed`. Collapsing them into distinguishable errors would leak
 *     information about the file to an attacker.
 *
 * Iteration count is the slow part (~2.6s per derivation at 600k), so the KDF
 * floor is asserted rather than bypassed: `encryptJson` REFUSES any count below
 * 600,000, which means these tests cannot use a cheap count for the seal/open
 * paths. They therefore run at the real default and consolidate every
 * tamper case onto a single ciphertext to keep the suite to a sane runtime.
 * `deriveKey` has no floor (it is the primitive `encryptJson` guards), so the
 * key-derivation tests below do use a fast count.
 */
import {
  decryptToJson,
  deriveKey,
  encryptJson,
  fromBase64,
  randomBytes,
  toBase64,
} from '@/backup/crypto';
import { BackupError, PBKDF2_ITERATIONS } from '@/backup/types';

// Every seal/open below performs a real 600k PBKDF2 derivation.
jest.setTimeout(300_000);

/** Low, fast count for `deriveKey` only, which enforces no floor. */
const FAST = 1_000;

const PAYLOAD = JSON.stringify({
  formatVersion: 1,
  tables: { vehicles: [{ id: 1, name: 'Vito' }] },
});

describe('base64 helpers', () => {
  it('round-trips arbitrary bytes, including zero and high bytes', () => {
    const bytes = new Uint8Array([0, 1, 127, 128, 255, 0, 42]);
    const encoded = toBase64(bytes);

    expect(encoded).toBe(Buffer.from(bytes).toString('base64'));
    expect(Array.from(fromBase64(encoded))).toEqual(Array.from(bytes));
  });

  it('round-trips an empty array', () => {
    expect(toBase64(new Uint8Array(0))).toBe('');
    expect(fromBase64('')).toHaveLength(0);
  });
});

describe('randomBytes', () => {
  it('returns the requested length from a secure source', () => {
    expect(randomBytes(16)).toHaveLength(16);
    expect(randomBytes(12)).toHaveLength(12);
  });

  it('never repeats itself across calls', () => {
    // A constant salt or IV would be a real vulnerability, so assert the
    // property directly rather than trusting the implementation.
    const seen = new Set<string>();
    for (let i = 0; i < 16; i += 1) {
      seen.add(toBase64(randomBytes(16)));
    }
    expect(seen.size).toBe(16);
  });
});

describe('deriveKey', () => {
  it('produces a 32-byte key (AES-256)', () => {
    expect(deriveKey('hunter2', randomBytes(16), FAST)).toHaveLength(32);
  });

  it('is deterministic for the same password and salt', () => {
    const salt = randomBytes(16);
    expect(toBase64(deriveKey('hunter2', salt, FAST))).toBe(
      toBase64(deriveKey('hunter2', salt, FAST)),
    );
  });

  it('differs for a different salt with the same password', () => {
    const a = toBase64(deriveKey('hunter2', randomBytes(16), FAST));
    const b = toBase64(deriveKey('hunter2', randomBytes(16), FAST));
    expect(a).not.toBe(b);
  });

  it('differs for a different password with the same salt', () => {
    const salt = randomBytes(16);
    expect(toBase64(deriveKey('right', salt, FAST))).not.toBe(
      toBase64(deriveKey('wrong', salt, FAST)),
    );
  });
});

describe('encryptJson / decryptToJson', () => {
  /** Asserts a BackupError with the given code. */
  const expectCode = (fn: () => unknown, code: string) => {
    try {
      fn();
      throw new Error(`expected ${code} but the call succeeded`);
    } catch (error) {
      expect(error).toBeInstanceOf(BackupError);
      expect((error as BackupError).code).toBe(code);
    }
  };

  it('round-trips the payload at the real production iteration count', () => {
    const sealed = encryptJson(PAYLOAD, 'correct horse');

    expect(sealed.iterations).toBe(PBKDF2_ITERATIONS);
    expect(decryptToJson(sealed, 'correct horse')).toBe(PAYLOAD);
  });

  it('generates a fresh 16-byte salt and 12-byte IV per call', () => {
    const first = encryptJson(PAYLOAD, 'pw');
    const second = encryptJson(PAYLOAD, 'pw');

    expect(fromBase64(first.salt)).toHaveLength(16);
    expect(fromBase64(first.iv)).toHaveLength(12);
    // Identical input must never produce identical ciphertext.
    expect(first.salt).not.toBe(second.salt);
    expect(first.iv).not.toBe(second.iv);
    expect(first.ciphertext).not.toBe(second.ciphertext);
  });

  it('refuses to seal with an iteration count below the floor', () => {
    for (const iterations of [0, -1, 1.0, 599_999]) {
      expectCode(
        () => encryptJson(PAYLOAD, 'pw', iterations),
        'weak_iterations',
      );
    }
  });

  it('refuses an empty password on both seal and open', () => {
    expectCode(() => encryptJson(PAYLOAD, ''), 'empty_password');
    expectCode(
      () =>
        decryptToJson(
          { salt: '', iv: '', iterations: 600_000, ciphertext: '' },
          '',
        ),
      'empty_password',
    );
  });

  it('fails as decrypt_failed on a wrong password', () => {
    const sealed = encryptJson(PAYLOAD, 'right');
    // Must NOT leak "wrong key" vs "wrong data".
    expectCode(() => decryptToJson(sealed, 'wrong'), 'decrypt_failed');
  });

  it('fails as decrypt_failed for every kind of tampering', () => {
    const sealed = encryptJson(PAYLOAD, 'pw');
    const bytes = fromBase64(sealed.ciphertext);

    // One flipped bit in the ciphertext body.
    const flipped = Uint8Array.from(bytes);
    flipped[0] ^= 0x01;
    expectCode(
      () => decryptToJson({ ...sealed, ciphertext: toBase64(flipped) }, 'pw'),
      'decrypt_failed',
    );

    // Stripped auth tag -- the classic "remove the GCM tag" downgrade.
    expectCode(
      () =>
        decryptToJson(
          {
            ...sealed,
            ciphertext: toBase64(bytes.subarray(0, bytes.length - 16)),
          },
          'pw',
        ),
      'decrypt_failed',
    );

    // Truncated body: too short to even hold a tag, so it is a malformed file
    // rather than an authentication failure. This distinction is safe -- it
    // reveals nothing about the password -- so it is asserted explicitly.
    expectCode(
      () =>
        decryptToJson(
          { ...sealed, ciphertext: toBase64(bytes.subarray(0, 4)) },
          'pw',
        ),
      'corrupt_file',
    );

    // Salt and IV of the wrong length are structural damage too.
    expectCode(
      () => decryptToJson({ ...sealed, salt: toBase64(randomBytes(8)) }, 'pw'),
      'corrupt_file',
    );
    expectCode(
      () => decryptToJson({ ...sealed, iv: toBase64(randomBytes(16)) }, 'pw'),
      'corrupt_file',
    );

    // Swapped IV: different nonce, same key.
    expectCode(
      () => decryptToJson({ ...sealed, iv: toBase64(randomBytes(12)) }, 'pw'),
      'decrypt_failed',
    );

    // Swapped salt: derives a different key, so it must fail rather than
    // silently "decrypt" to garbage.
    expectCode(
      () => decryptToJson({ ...sealed, salt: toBase64(randomBytes(16)) }, 'pw'),
      'decrypt_failed',
    );

    // Non-integer and below-floor counts are rejected before any KDF work.
    for (const iterations of [1.5, Number.NaN, 1_000]) {
      expectCode(
        () => decryptToJson({ ...sealed, iterations }, 'pw'),
        'weak_iterations',
      );
    }
  });
});
