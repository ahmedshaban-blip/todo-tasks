import { ApiError } from './http';
import type { Bindings } from './types';

/**
 * Brute-force protection that costs almost no CPU: a couple of small D1
 * statements and a wall-clock delay. Waiting on a timer does not count against
 * a Worker's CPU budget, so this fits the free plan where a long hash does not.
 */

export interface ThrottleSettings {
  maxFailuresPerEmail: number;
  maxFailuresPerIp: number;
  windowMs: number;
  blockMs: number;
  failureDelayMs: number;
}

function secondsFromEnv(raw: string | undefined, fallbackSeconds: number): number {
  if (raw === undefined || raw.trim() === '') return fallbackSeconds * 1000;
  const parsed = Number.parseInt(raw, 10);
  if (!Number.isFinite(parsed) || parsed < 0) return fallbackSeconds * 1000;
  return parsed * 1000;
}

/** The pause is configured in milliseconds, unlike the two windows. */
function millisFromEnv(raw: string | undefined, fallbackMs: number): number {
  if (raw === undefined || raw.trim() === '') return fallbackMs;
  const parsed = Number.parseInt(raw, 10);
  if (!Number.isFinite(parsed) || parsed < 0) return fallbackMs;
  return Math.min(parsed, 10_000);
}

export function readThrottleSettings(env: Bindings): ThrottleSettings {
  return {
    maxFailuresPerEmail: 5,
    maxFailuresPerIp: 30,
    windowMs: secondsFromEnv(env.LOGIN_WINDOW_SECONDS, 900),
    blockMs: secondsFromEnv(env.LOGIN_BLOCK_SECONDS, 900),
    failureDelayMs: millisFromEnv(env.LOGIN_FAILURE_DELAY_MS, 300),
  };
}

export function clientIp(request: Request): string | null {
  const direct = request.headers.get('cf-connecting-ip');
  if (direct && direct.trim() !== '') return direct.trim();
  const forwarded = request.headers.get('x-forwarded-for');
  const first = forwarded?.split(',')[0]?.trim();
  return first && first !== '' ? first : null;
}

export function emailBucket(email: string): string {
  return `email:${email}`;
}

export function ipBucket(ip: string): string {
  return `ip:${ip}`;
}

/** The latest still-active block across these buckets, or null. */
export async function blockedUntil(
  db: D1Database,
  buckets: string[],
  now: number,
): Promise<number | null> {
  if (buckets.length === 0) return null;
  const placeholders = buckets.map(() => '?').join(', ');
  const { results } = await db
    .prepare(`SELECT blocked_until FROM login_attempts WHERE bucket IN (${placeholders})`)
    .bind(...buckets)
    .all<{ blocked_until: string | null }>();

  let until: number | null = null;
  for (const row of results ?? []) {
    if (!row.blocked_until) continue;
    const at = Date.parse(row.blocked_until);
    if (!Number.isFinite(at) || at <= now) continue;
    if (until === null || at > until) until = at;
  }
  return until;
}

/**
 * Counts one failure for a bucket in a single statement. Attempts that are
 * older than the window start the count again, and the block is only ever a
 * timestamp in the near future, so nobody can be locked out for good.
 */
export async function recordFailure(
  db: D1Database,
  bucket: string,
  threshold: number,
  settings: ThrottleSettings,
  now: number,
): Promise<void> {
  const nowIso = new Date(now).toISOString();
  const windowStart = new Date(now - settings.windowMs).toISOString();
  const blockedUntilIso = new Date(now + settings.blockMs).toISOString();

  await db
    .prepare(
      `INSERT INTO login_attempts (bucket, failures, first_failure_at, last_failure_at, blocked_until)
       VALUES (?, 1, ?, ?, NULL)
       ON CONFLICT (bucket) DO UPDATE SET
         failures = CASE WHEN login_attempts.last_failure_at < ? THEN 1
                         ELSE login_attempts.failures + 1 END,
         first_failure_at = CASE WHEN login_attempts.last_failure_at < ? THEN ?
                                 ELSE login_attempts.first_failure_at END,
         last_failure_at = ?,
         blocked_until = CASE
           WHEN (CASE WHEN login_attempts.last_failure_at < ? THEN 1
                      ELSE login_attempts.failures + 1 END) >= ? THEN ?
           ELSE login_attempts.blocked_until END`,
    )
    .bind(
      bucket,
      nowIso,
      nowIso,
      windowStart,
      windowStart,
      nowIso,
      nowIso,
      windowStart,
      threshold,
      blockedUntilIso,
    )
    .run();
}

/** A good sign-in wipes this email's history, so a typo spree cannot keep it locked. */
export async function clearFailures(db: D1Database, bucket: string): Promise<void> {
  await db.prepare('DELETE FROM login_attempts WHERE bucket = ?').bind(bucket).run();
}

export async function pruneOldFailures(db: D1Database, olderThan: number): Promise<void> {
  await db
    .prepare('DELETE FROM login_attempts WHERE last_failure_at < ?')
    .bind(new Date(olderThan).toISOString())
    .run();
}

/** Wall-clock only: no CPU is spent while this waits. */
export async function failureDelay(settings: ThrottleSettings): Promise<void> {
  if (settings.failureDelayMs <= 0) return;
  await new Promise<void>((resolve) => setTimeout(resolve, settings.failureDelayMs));
}

export function throttleError(until: number, now: number): ApiError {
  const seconds = Math.max(1, Math.ceil((until - now) / 1000));
  const minutes = Math.ceil(seconds / 60);
  const when =
    seconds < 60
      ? `${seconds} second${seconds === 1 ? '' : 's'}`
      : `${minutes} minute${minutes === 1 ? '' : 's'}`;
  return new ApiError(
    429,
    'too_many_attempts',
    `Too many failed sign-ins. Try again in ${when}.`,
    { retryAfterSeconds: seconds },
    { 'retry-after': String(seconds) },
  );
}
