import { sha256Hex } from './crypto';
import { ApiError, bearerToken, readJsonObject } from './http';
import {
  blockedUntil,
  clearFailures,
  clientIp,
  emailBucket,
  failureDelay,
  ipBucket,
  pruneOldFailures,
  readThrottleSettings,
  recordFailure,
  throttleError,
} from './login_throttle';
import {
  DEFAULT_ITERATIONS,
  burnPasswordTime,
  hashPassword,
  iterationsOf,
  verifyPassword,
} from './password';
import { newRefreshToken, signAccessToken, verifyAccessToken } from './tokens';
import type { Bindings, SessionRow, UserDto, UserRow } from './types';
import { asEmail, asPassword } from './validation';

export interface Config {
  authSecret: string;
  accessTtlSeconds: number;
  refreshTtlSeconds: number;
  iterations: number;
}

function numberFromEnv(raw: string | undefined, fallback: number, min: number, max: number): number {
  if (raw === undefined || raw.trim() === '') return fallback;
  const parsed = Number.parseInt(raw, 10);
  if (!Number.isFinite(parsed)) return fallback;
  return Math.min(Math.max(parsed, min), max);
}

export function readConfig(env: Bindings): Config {
  const authSecret = (env.AUTH_SECRET ?? '').trim();
  if (authSecret.length < 32) {
    throw new ApiError(
      500,
      'server_misconfigured',
      'AUTH_SECRET is missing or shorter than 32 characters. Set it with: wrangler secret put AUTH_SECRET',
    );
  }
  return {
    authSecret,
    accessTtlSeconds: numberFromEnv(env.ACCESS_TOKEN_TTL_SECONDS, 900, 60, 86_400),
    refreshTtlSeconds: numberFromEnv(env.REFRESH_TOKEN_TTL_SECONDS, 2_592_000, 3600, 7_776_000),
    iterations: numberFromEnv(env.PBKDF2_ITERATIONS, DEFAULT_ITERATIONS, 1_000, 2_000_000),
  };
}

export interface Tokens {
  accessToken: string;
  tokenType: 'Bearer';
  expiresIn: number;
  refreshToken: string;
  refreshTokenExpiresAt: string;
}

export interface AuthResult {
  user: UserDto;
  tokens: Tokens;
}

function toUserDto(row: UserRow): UserDto {
  return { id: row.id, email: row.email, createdAt: row.created_at };
}

async function issueTokens(db: D1Database, user: UserDto, config: Config): Promise<Tokens> {
  const now = Date.now();
  const issuedAt = Math.floor(now / 1000);
  const accessToken = await signAccessToken(
    {
      sub: user.id,
      iat: issuedAt,
      exp: issuedAt + config.accessTtlSeconds,
      jti: crypto.randomUUID(),
      typ: 'access',
    },
    config.authSecret,
  );

  const refreshToken = newRefreshToken();
  const refreshTokenExpiresAt = new Date(now + config.refreshTtlSeconds * 1000).toISOString();
  await db
    .prepare(
      'INSERT INTO sessions (id, user_id, token_hash, created_at, expires_at) VALUES (?, ?, ?, ?, ?)',
    )
    .bind(
      crypto.randomUUID(),
      user.id,
      await sha256Hex(refreshToken),
      new Date(now).toISOString(),
      refreshTokenExpiresAt,
    )
    .run();

  return {
    accessToken,
    tokenType: 'Bearer',
    expiresIn: config.accessTtlSeconds,
    refreshToken,
    refreshTokenExpiresAt,
  };
}

function isUniqueViolation(error: unknown): boolean {
  const message = error instanceof Error ? error.message : String(error);
  return message.includes('UNIQUE') || message.includes('unique constraint');
}

export async function register(env: Bindings, request: Request): Promise<AuthResult & { status: number }> {
  const config = readConfig(env);
  const body = await readJsonObject(request);
  const email = asEmail(body['email']);
  const password = asPassword(body['password']);

  const existing = await env.DB.prepare('SELECT id FROM users WHERE email = ?')
    .bind(email)
    .first<{ id: string }>();
  if (existing) {
    throw new ApiError(409, 'email_taken', 'An account with that email already exists.');
  }

  const now = new Date().toISOString();
  const row: UserRow = {
    id: `u_${crypto.randomUUID()}`,
    email,
    password_hash: await hashPassword(password, config.iterations),
    created_at: now,
    updated_at: now,
  };

  try {
    await env.DB.prepare(
      'INSERT INTO users (id, email, password_hash, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
    )
      .bind(row.id, row.email, row.password_hash, row.created_at, row.updated_at)
      .run();
  } catch (error) {
    if (isUniqueViolation(error)) {
      throw new ApiError(409, 'email_taken', 'An account with that email already exists.');
    }
    throw error;
  }

  const user = toUserDto(row);
  return { status: 201, user, tokens: await issueTokens(env.DB, user, config) };
}

export async function login(env: Bindings, request: Request): Promise<AuthResult> {
  const config = readConfig(env);
  const settings = readThrottleSettings(env);
  const body = await readJsonObject(request);
  const email = asEmail(body['email']);
  const password = asPassword(body['password']);

  const ip = clientIp(request);
  const buckets = [emailBucket(email), ...(ip === null ? [] : [ipBucket(ip)])];
  const now = Date.now();

  // Checked before the password, and keyed on what was typed, so a blocked
  // address answers the same way whether or not the account exists.
  const blocked = await blockedUntil(env.DB, buckets, now);
  if (blocked !== null) throw throttleError(blocked, now);

  const row = await env.DB.prepare(
    'SELECT id, email, password_hash, created_at, updated_at FROM users WHERE email = ?',
  )
    .bind(email)
    .first<UserRow>();

  const refuse = async (): Promise<never> => {
    await recordFailure(env.DB, emailBucket(email), settings.maxFailuresPerEmail, settings, now);
    if (ip !== null) {
      await recordFailure(env.DB, ipBucket(ip), settings.maxFailuresPerIp, settings, now);
    }
    await failureDelay(settings);
    throw new ApiError(401, 'invalid_credentials', 'That email or password is not right.');
  };

  if (!row) {
    // Same work as a real check, so a wrong email is not faster than a wrong
    // password and cannot be used to find out who has an account.
    await burnPasswordTime(password, config.iterations);
    return refuse();
  }

  const ok = await verifyPassword(password, row.password_hash);
  if (!ok) return refuse();

  // A good sign-in clears this email's failures and its old rows.
  await clearFailures(env.DB, emailBucket(email));
  await pruneOldFailures(env.DB, now - 24 * 60 * 60 * 1000);

  // A hash carrying fewer iterations than we now use is upgraded here, while
  // the password is in hand. Existing accounts keep working either way.
  if (iterationsOf(row.password_hash) < config.iterations) {
    const upgraded = await hashPassword(password, config.iterations);
    await env.DB.prepare('UPDATE users SET password_hash = ?, updated_at = ? WHERE id = ?')
      .bind(upgraded, new Date(now).toISOString(), row.id)
      .run();
  }

  const user = toUserDto(row);
  return { user, tokens: await issueTokens(env.DB, user, config) };
}

export async function refresh(env: Bindings, request: Request): Promise<AuthResult> {
  const config = readConfig(env);
  const body = await readJsonObject(request);
  const token = body['refreshToken'];
  if (typeof token !== 'string' || token.trim() === '') {
    throw new ApiError(401, 'invalid_refresh_token', 'That session has ended. Sign in again.');
  }

  const now = new Date();
  const session = await env.DB.prepare('SELECT * FROM sessions WHERE token_hash = ?')
    .bind(await sha256Hex(token.trim()))
    .first<SessionRow>();

  if (
    !session ||
    session.revoked_at !== null ||
    Date.parse(session.expires_at) <= now.getTime()
  ) {
    throw new ApiError(401, 'invalid_refresh_token', 'That session has ended. Sign in again.');
  }

  const row = await env.DB.prepare(
    'SELECT id, email, password_hash, created_at, updated_at FROM users WHERE id = ?',
  )
    .bind(session.user_id)
    .first<UserRow>();
  if (!row) {
    throw new ApiError(401, 'invalid_refresh_token', 'That session has ended. Sign in again.');
  }

  // Rotate: the token just used is spent, whether or not this response lands.
  await env.DB.prepare('UPDATE sessions SET revoked_at = ?, last_used_at = ? WHERE id = ?')
    .bind(now.toISOString(), now.toISOString(), session.id)
    .run();

  const user = toUserDto(row);
  return { user, tokens: await issueTokens(env.DB, user, config) };
}

export async function logout(env: Bindings, request: Request): Promise<void> {
  const body = await readJsonObject(request);
  const token = body['refreshToken'];
  if (typeof token !== 'string' || token.trim() === '') return;
  await env.DB.prepare('UPDATE sessions SET revoked_at = ? WHERE token_hash = ? AND revoked_at IS NULL')
    .bind(new Date().toISOString(), await sha256Hex(token.trim()))
    .run();
}

export interface AuthenticatedUser {
  userId: string;
  claims: { sub: string; exp: number; iat: number; jti: string };
}

export async function authenticate(env: Bindings, request: Request): Promise<AuthenticatedUser> {
  const config = readConfig(env);
  const token = bearerToken(request);
  if (!token) {
    throw new ApiError(401, 'missing_token', 'Sign in first.');
  }
  const claims = await verifyAccessToken(token, config.authSecret);
  return { userId: claims.sub, claims };
}

export async function currentUser(env: Bindings, request: Request): Promise<UserDto> {
  const { userId } = await authenticate(env, request);
  const row = await env.DB.prepare(
    'SELECT id, email, password_hash, created_at, updated_at FROM users WHERE id = ?',
  )
    .bind(userId)
    .first<UserRow>();
  if (!row) throw new ApiError(401, 'invalid_token', 'That account no longer exists.');
  return toUserDto(row);
}
