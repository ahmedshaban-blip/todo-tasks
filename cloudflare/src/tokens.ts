import { base64UrlDecode, base64UrlEncode, hmacSha256, randomBytes, timingSafeEqual } from './crypto';
import { ApiError } from './http';

const encoder = new TextEncoder();
const decoder = new TextDecoder();
const HEADER = base64UrlEncode(encoder.encode(JSON.stringify({ alg: 'HS256', typ: 'JWT' })));

export interface AccessTokenClaims {
  sub: string;
  iat: number;
  exp: number;
  jti: string;
  typ: 'access';
}

function invalidToken(): ApiError {
  return new ApiError(401, 'invalid_token', 'That sign-in token is not valid. Sign in again.');
}

export async function signAccessToken(claims: AccessTokenClaims, secret: string): Promise<string> {
  const payload = base64UrlEncode(encoder.encode(JSON.stringify(claims)));
  const signature = await hmacSha256(secret, `${HEADER}.${payload}`);
  return `${HEADER}.${payload}.${base64UrlEncode(signature)}`;
}

export async function verifyAccessToken(
  token: string,
  secret: string,
  nowSeconds: number = Math.floor(Date.now() / 1000),
): Promise<AccessTokenClaims> {
  const parts = token.split('.');
  if (parts.length !== 3) throw invalidToken();
  const [header, payload, signature] = parts as [string, string, string];

  const expected = await hmacSha256(secret, `${header}.${payload}`);
  let actual: Uint8Array;
  try {
    actual = base64UrlDecode(signature);
  } catch {
    throw invalidToken();
  }
  if (!timingSafeEqual(expected, actual)) throw invalidToken();

  let claims: Record<string, unknown>;
  try {
    const parsed: unknown = JSON.parse(decoder.decode(base64UrlDecode(payload)));
    if (typeof parsed !== 'object' || parsed === null) throw new Error('not an object');
    claims = parsed as Record<string, unknown>;
  } catch {
    throw invalidToken();
  }

  const exp = claims['exp'];
  const sub = claims['sub'];
  if (typeof exp !== 'number' || typeof sub !== 'string' || sub === '') throw invalidToken();
  if (claims['typ'] !== 'access') throw invalidToken();
  if (exp <= nowSeconds) {
    throw new ApiError(401, 'token_expired', 'Your session has expired. Sign in again.');
  }

  return {
    sub,
    exp,
    iat: typeof claims['iat'] === 'number' ? claims['iat'] : 0,
    jti: typeof claims['jti'] === 'string' ? claims['jti'] : '',
    typ: 'access',
  };
}

/** 256 bits of randomness. Only the hash of this ever reaches the database. */
export function newRefreshToken(): string {
  return base64UrlEncode(randomBytes(32));
}
