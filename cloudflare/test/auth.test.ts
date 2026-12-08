import { describe, expect, it } from 'vitest';
import { env } from 'cloudflare:test';
import { hashPassword, iterationsOf, verifyPassword } from '../src/password';
import { signAccessToken } from '../src/tokens';
import { api, newUser, request } from './helpers';

const PASSWORD = 'a-long-enough-password';

describe('register', () => {
  it('creates an account and returns tokens that work', async () => {
    const created = await api('/api/auth/register', request('POST', { email: 'Ahmed@Example.com', password: PASSWORD }));

    expect(created.status).toBe(201);
    expect(created.body.user.email).toBe('ahmed@example.com');
    expect(created.body.user.id).toMatch(/^u_/);
    expect(created.body.tokenType).toBe('Bearer');
    expect(created.body.expiresIn).toBe(900);
    expect(typeof created.body.accessToken).toBe('string');
    expect(typeof created.body.refreshToken).toBe('string');

    const me = await api('/api/auth/me', request('GET', undefined, created.body.accessToken));
    expect(me.status).toBe(200);
    expect(me.body.user.email).toBe('ahmed@example.com');
  });

  it('never stores or returns the password', async () => {
    const created = await api('/api/auth/register', request('POST', { email: 'hash@example.com', password: PASSWORD }));
    expect(created.status).toBe(201);
    expect(JSON.stringify(created.body)).not.toContain(PASSWORD);

    const row = await env.DB.prepare('SELECT password_hash FROM users WHERE email = ?')
      .bind('hash@example.com')
      .first<{ password_hash: string }>();

    expect(row).not.toBeNull();
    expect(row!.password_hash).not.toContain(PASSWORD);
    expect(row!.password_hash).toMatch(/^pbkdf2-sha256\$\d+\$[^$]+\$[^$]+$/);
  });

  it('refuses a second account on the same email, whatever the case', async () => {
    const first = await api('/api/auth/register', request('POST', { email: 'twice@example.com', password: PASSWORD }));
    expect(first.status).toBe(201);

    const second = await api('/api/auth/register', request('POST', { email: 'TWICE@example.com', password: PASSWORD }));
    expect(second.status).toBe(409);
    expect(second.body.error).toBe('email_taken');
  });

  it('upgrades a stored hash that carries fewer iterations', async () => {
    const user = await newUser('rehash');
    const weaker = await hashPassword(user.password, 500);
    await env.DB.prepare('UPDATE users SET password_hash = ? WHERE id = ?')
      .bind(weaker, user.userId)
      .run();

    const before = await env.DB.prepare('SELECT password_hash FROM users WHERE id = ?')
      .bind(user.userId)
      .first<{ password_hash: string }>();
    expect(iterationsOf(before!.password_hash)).toBe(500);

    const result = await api('/api/auth/login', request('POST', { email: user.email, password: user.password }));
    expect(result.status).toBe(200);

    const after = await env.DB.prepare('SELECT password_hash FROM users WHERE id = ?')
      .bind(user.userId)
      .first<{ password_hash: string }>();
    expect(iterationsOf(after!.password_hash)).toBe(2000);
    expect(await verifyPassword(user.password, after!.password_hash)).toBe(true);
  });

  it('refuses a short password and a malformed email', async () => {
    const short = await api('/api/auth/register', request('POST', { email: 'short@example.com', password: 'short' }));
    expect(short.status).toBe(400);
    expect(short.body.error).toBe('weak_password');

    const badEmail = await api('/api/auth/register', request('POST', { email: 'not-an-email', password: PASSWORD }));
    expect(badEmail.status).toBe(400);
    expect(badEmail.body.error).toBe('invalid_email');
  });
});

describe('login', () => {
  it('signs in with the right password', async () => {
    const user = await newUser('login');
    const result = await api('/api/auth/login', request('POST', { email: user.email, password: user.password }));

    expect(result.status).toBe(200);
    expect(result.body.user.id).toBe(user.userId);
    expect(typeof result.body.accessToken).toBe('string');
    expect(result.body.refreshToken).not.toBe(user.refreshToken);
  });

  it('refuses a wrong password and an unknown email the same way', async () => {
    const user = await newUser('wrong');

    const wrongPassword = await api('/api/auth/login', request('POST', { email: user.email, password: 'not-the-password' }));
    const unknownEmail = await api('/api/auth/login', request('POST', { email: 'nobody@example.com', password: PASSWORD }));

    expect(wrongPassword.status).toBe(401);
    expect(unknownEmail.status).toBe(401);
    expect(wrongPassword.body.error).toBe('invalid_credentials');
    expect(unknownEmail.body.error).toBe('invalid_credentials');
    expect(wrongPassword.body.message).toBe(unknownEmail.body.message);
  });
});

describe('access tokens', () => {
  it('rejects a request with no token', async () => {
    const result = await api('/api/tasks', request('GET'));
    expect(result.status).toBe(401);
    expect(result.body.error).toBe('missing_token');
  });

  it('rejects an expired token', async () => {
    const user = await newUser('expired');
    const now = Math.floor(Date.now() / 1000);
    const expired = await signAccessToken(
      { sub: user.userId, iat: now - 7200, exp: now - 60, jti: 'test', typ: 'access' },
      env.AUTH_SECRET,
    );

    const result = await api('/api/tasks', request('GET', undefined, expired));
    expect(result.status).toBe(401);
    expect(result.body.error).toBe('token_expired');
  });

  it('rejects a token signed with another secret, and a tampered one', async () => {
    const user = await newUser('forged');
    const now = Math.floor(Date.now() / 1000);

    const foreign = await signAccessToken(
      { sub: user.userId, iat: now, exp: now + 600, jti: 'test', typ: 'access' },
      'a-different-secret-that-is-long-enough-to-sign',
    );
    const forged = await api('/api/tasks', request('GET', undefined, foreign));
    expect(forged.status).toBe(401);
    expect(forged.body.error).toBe('invalid_token');

    const [header, payload, signature] = user.accessToken.split('.');
    const tampered = `${header}.${payload}.${signature!.slice(0, -2)}xx`;
    const result = await api('/api/tasks', request('GET', undefined, tampered));
    expect(result.status).toBe(401);
  });

  it('rejects a refresh token used as an access token', async () => {
    const user = await newUser('swapped');
    const result = await api('/api/tasks', request('GET', undefined, user.refreshToken));
    expect(result.status).toBe(401);
  });
});

describe('refresh and logout', () => {
  it('exchanges a refresh token for a new pair, and spends the old one', async () => {
    const user = await newUser('refresh');
    const first = await api('/api/auth/refresh', request('POST', { refreshToken: user.refreshToken }));

    expect(first.status).toBe(200);
    expect(first.body.refreshToken).not.toBe(user.refreshToken);

    const me = await api('/api/auth/me', request('GET', undefined, first.body.accessToken));
    expect(me.status).toBe(200);
    expect(me.body.user.id).toBe(user.userId);

    const reused = await api('/api/auth/refresh', request('POST', { refreshToken: user.refreshToken }));
    expect(reused.status).toBe(401);
    expect(reused.body.error).toBe('invalid_refresh_token');
  });

  it('rejects an unknown refresh token', async () => {
    const result = await api('/api/auth/refresh', request('POST', { refreshToken: 'not-a-real-token' }));
    expect(result.status).toBe(401);
  });

  it('logout ends the session', async () => {
    const user = await newUser('logout');
    const out = await api('/api/auth/logout', request('POST', { refreshToken: user.refreshToken }));
    expect(out.status).toBe(200);

    const afterLogout = await api('/api/auth/refresh', request('POST', { refreshToken: user.refreshToken }));
    expect(afterLogout.status).toBe(401);
  });

  it('stores only a hash of the refresh token', async () => {
    const user = await newUser('hashed');
    const rows = await env.DB.prepare('SELECT token_hash FROM sessions WHERE user_id = ?')
      .bind(user.userId)
      .all<{ token_hash: string }>();

    expect(rows.results?.length).toBe(1);
    expect(rows.results![0]!.token_hash).not.toBe(user.refreshToken);
    expect(rows.results![0]!.token_hash).toMatch(/^[0-9a-f]{64}$/);
  });
});
