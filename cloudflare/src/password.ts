import { base64Decode, base64Encode, randomBytes, timingSafeEqual } from './crypto';

export const PASSWORD_ALGORITHM = 'pbkdf2-sha256';
export const DEFAULT_ITERATIONS = 100_000;
const SALT_BYTES = 16;
const KEY_BYTES = 32;
const MAX_ITERATIONS = 2_000_000;

const encoder = new TextEncoder();

async function derive(password: string, salt: Uint8Array, iterations: number): Promise<Uint8Array> {
  const key = await crypto.subtle.importKey('raw', encoder.encode(password), 'PBKDF2', false, [
    'deriveBits',
  ]);
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations, hash: 'SHA-256' },
    key,
    KEY_BYTES * 8,
  );
  return new Uint8Array(bits);
}

/**
 * Returns `pbkdf2-sha256$<iterations>$<salt>$<hash>`. The iteration count
 * travels with the hash, so it can be raised later without invalidating the
 * passwords already stored.
 */
export async function hashPassword(
  password: string,
  iterations: number = DEFAULT_ITERATIONS,
): Promise<string> {
  const salt = randomBytes(SALT_BYTES);
  const hash = await derive(password, salt, iterations);
  return `${PASSWORD_ALGORITHM}$${iterations}$${base64Encode(salt)}$${base64Encode(hash)}`;
}

export async function verifyPassword(password: string, stored: string): Promise<boolean> {
  const parts = stored.split('$');
  if (parts.length !== 4 || parts[0] !== PASSWORD_ALGORITHM) return false;
  const iterations = Number.parseInt(parts[1] ?? '', 10);
  if (!Number.isInteger(iterations) || iterations < 1 || iterations > MAX_ITERATIONS) return false;
  let salt: Uint8Array;
  let expected: Uint8Array;
  try {
    salt = base64Decode(parts[2] ?? '');
    expected = base64Decode(parts[3] ?? '');
  } catch {
    return false;
  }
  const actual = await derive(password, salt, iterations);
  return timingSafeEqual(actual, expected);
}

/**
 * Burns roughly the same time as a real check. Login runs this when the email
 * is unknown, so a wrong email and a wrong password take the same time and
 * cannot be told apart from the outside.
 */
export async function burnPasswordTime(password: string, iterations: number): Promise<void> {
  await derive(password, new Uint8Array(SALT_BYTES), iterations);
}
