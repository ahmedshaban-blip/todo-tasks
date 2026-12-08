import { describe, expect, it } from 'vitest';
import { api, newUser, request } from './helpers';

const WRONG = 'not-the-password';

async function failLogin(email: string, times: number) {
  const results = [];
  for (let index = 0; index < times; index += 1) {
    results.push(await api('/api/auth/login', request('POST', { email, password: WRONG })));
  }
  return results;
}

function signIn(email: string, password: string) {
  return api('/api/auth/login', request('POST', { email, password }));
}

describe('brute-force protection', () => {
  it('refuses the address after five failures, even with the right password, then lifts', async () => {
    const user = await newUser('throttle');

    const failures = await failLogin(user.email, 5);
    expect(failures.map((result) => result.status)).toEqual([401, 401, 401, 401, 401]);

    const blocked = await signIn(user.email, user.password);
    expect(blocked.status).toBe(429);
    expect(blocked.body.error).toBe('too_many_attempts');
    expect(blocked.body.details.retryAfterSeconds).toBeGreaterThan(0);
    expect(blocked.body.details.retryAfterSeconds).toBeLessThanOrEqual(2);
    expect(blocked.headers.get('retry-after')).toBe(String(blocked.body.details.retryAfterSeconds));
    expect(blocked.body.message).toMatch(/^Too many failed sign-ins\./);

    // The test config sets the block to one second.
    await new Promise((resolve) => setTimeout(resolve, 1200));

    const after = await signIn(user.email, user.password);
    expect(after.status).toBe(200);
    expect(after.body.user.id).toBe(user.userId);
  });

  it('a good sign-in clears the count, so a typo spree cannot keep it locked', async () => {
    const user = await newUser('clear');

    await failLogin(user.email, 4);
    const good = await signIn(user.email, user.password);
    expect(good.status).toBe(200);

    const again = await failLogin(user.email, 4);
    expect(again.every((result) => result.status === 401)).toBe(true);

    const stillFine = await signIn(user.email, user.password);
    expect(stillFine.status).toBe(200);
  });

  it('blocks one address without touching another account', async () => {
    const alice = await newUser('blocked-alice');
    const bob = await newUser('blocked-bob');

    await failLogin(alice.email, 5);

    const aliceNow = await signIn(alice.email, alice.password);
    expect(aliceNow.status).toBe(429);

    const bobNow = await signIn(bob.email, bob.password);
    expect(bobNow.status).toBe(200);
  });

  it('answers an address that never registered the same way', async () => {
    const ghost = `ghost.${Math.random().toString(36).slice(2, 8)}@example.com`;
    await failLogin(ghost, 5);

    const blocked = await signIn(ghost, WRONG);
    expect(blocked.status).toBe(429);
    expect(blocked.body.error).toBe('too_many_attempts');
    expect(blocked.body.message).toMatch(/^Too many failed sign-ins\./);
  });

  it('pauses on a failure and not on a good sign-in', async () => {
    const user = await newUser('timing');
    // Warm the path so a cold start cannot be mistaken for the pause.
    await failLogin(user.email, 1);

    const failureStart = Date.now();
    const failure = await signIn(user.email, WRONG);
    const failureMs = Date.now() - failureStart;
    expect(failure.status).toBe(401);
    expect(failureMs).toBeGreaterThanOrEqual(250);

    const successStart = Date.now();
    const success = await signIn(user.email, user.password);
    const successMs = Date.now() - successStart;
    expect(success.status).toBe(200);
    expect(successMs).toBeLessThan(250);
  });
});
