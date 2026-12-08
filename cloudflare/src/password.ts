import { base64Decode, base64Encode, randomBytes, timingSafeEqual } from './crypto';

export const PASSWORD_ALGORITHM = 'pbkdf2-sha256';

/**
 * 25,000 iterations of PBKDF2-SHA256, chosen to fit the Cloudflare free plan:
 * a request there gets 10 ms of CPU, and 100,000 iterations measured about
 * 15 ms. Lower than current password-hashing guidance, which is why failed
 * sign-ins are throttled in src/login_throttle.ts. The count is stored inside
 * every hash, so raising it later leaves existing users working and upgrades
 * them one sign-in at a time.
 */
export const DEFAULT_ITERATIONS = 25_000;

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

/** How much work a stored hash carries. 0 when it is not one of ours. */
export function iterationsOf(stored: string): number {
  const parts = stored.split('$');
  if (parts.length !== 4 || parts[0] !== PASSWORD_ALGORITHM) return 0;
  const iterations = Number.parseInt(parts[1] ?? '', 10);
  return Number.isFinite(iterations) ? iterations : 0;
}

/**
 * Burns roughly the same time as a real check. Login runs this when the email
 * is unknown, so a wrong email and a wrong password take the same time and
 * cannot be told apart from the outside.
 */
export async function burnPasswordTime(password: string, iterations: number): Promise<void> {
  await derive(password, new Uint8Array(SALT_BYTES), iterations);
}
