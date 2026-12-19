import { describe, expect, it } from 'vitest';
import { api, newUser, request, taskBody } from './helpers';

async function putTask(token: string, body: Record<string, unknown>) {
  return api(`/api/tasks/${encodeURIComponent(String(body['id']))}`, request('PUT', body, token));
}

describe('tasks', () => {
  it('creates a task and reads it back with the same fields', async () => {
    const user = await newUser('crud');
    const body = taskBody({ title: '  Call the bank  ', tags: ['money', 'today'] });

    const created = await putTask(user.accessToken, body);
    expect(created.status).toBe(200);
    expect(created.body.task.title).toBe('Call the bank');
    expect(created.body.task.tags).toEqual(['money', 'today']);
    expect(created.body.task.status).toBe('notStarted');
    expect(created.body.task.deletedAt).toBeNull();
    expect(created.body.task.cursor).toBeGreaterThan(0);

    const fetched = await api(`/api/tasks/${body['id']}`, request('GET', undefined, user.accessToken));
    expect(fetched.status).toBe(200);
    expect(fetched.body.task.id).toBe(body['id']);
    expect(fetched.body.task.updatedAt).toBe(created.body.task.updatedAt);
  });

  it('patches one field and leaves the rest alone', async () => {
    const user = await newUser('patch');
    const body = taskBody({ title: 'Write the report', notes: 'two pages' });
    await putTask(user.accessToken, body);

    const patched = await api(
      `/api/tasks/${body['id']}`,
      request('PATCH', { status: 'done', completedAt: new Date().toISOString() }, user.accessToken),
    );

    expect(patched.status).toBe(200);
    expect(patched.body.task.status).toBe('done');
    expect(patched.body.task.title).toBe('Write the report');
    expect(patched.body.task.notes).toBe('two pages');
    expect(patched.body.task.completedAt).not.toBeNull();
  });

  it('refuses a bad status', async () => {
    const user = await newUser('invalid');
    const result = await putTask(user.accessToken, taskBody({ status: 'almostDone' }));
    expect(result.status).toBe(400);
    expect(result.body.error).toBe('invalid_status');
  });

  it('refuses a second create with the same id, but a PUT is an upsert', async () => {
    const user = await newUser('upsert');
    const body = taskBody();

    const first = await api('/api/tasks', request('POST', body, user.accessToken));
    expect(first.status).toBe(201);

    const duplicate = await api('/api/tasks', request('POST', body, user.accessToken));
    expect(duplicate.status).toBe(409);
    expect(duplicate.body.error).toBe('task_exists');

    const updated = await putTask(user.accessToken, {
      ...body,
      title: 'Renamed',
      updatedAt: new Date(Date.now() + 5000).toISOString(),
    });
    expect(updated.status).toBe(200);
    expect(updated.body.task.title).toBe('Renamed');
    expect(updated.body.task.createdAt).toBe(first.body.task.createdAt);
  });

  it('rejects a write that is older than what the server holds', async () => {
    const user = await newUser('conflict');
    const body = taskBody();
    await putTask(user.accessToken, { ...body, title: 'Newer' });

    const stale = await putTask(user.accessToken, {
      ...body,
      title: 'Older',
      updatedAt: new Date(Date.now() - 60_000).toISOString(),
    });

    expect(stale.status).toBe(409);
    expect(stale.body.error).toBe('conflict');
    expect(stale.body.details.task.title).toBe('Newer');
  });

  it('deletes as a tombstone that still comes back on a pull', async () => {
    const user = await newUser('delete');
    const body = taskBody();
    await putTask(user.accessToken, body);

    const deleted = await api(`/api/tasks/${body['id']}`, request('DELETE', undefined, user.accessToken));
    expect(deleted.status).toBe(200);
    expect(deleted.body.task.deletedAt).not.toBeNull();

    const pull = await api('/api/tasks', request('GET', undefined, user.accessToken));
    const tombstone = pull.body.tasks.find((task: any) => task.id === body['id']);
    expect(tombstone).toBeDefined();
    expect(tombstone.deletedAt).not.toBeNull();

    const withoutDeleted = await api('/api/tasks?includeDeleted=false', request('GET', undefined, user.accessToken));
    expect(withoutDeleted.body.tasks.some((task: any) => task.id === body['id'])).toBe(false);

    const again = await api(`/api/tasks/${body['id']}`, request('DELETE', undefined, user.accessToken));
    expect(again.status).toBe(200);
  });
});

describe('pull', () => {
  it('returns only what changed after the cursor it is given', async () => {
    const user = await newUser('pull');

    const first = taskBody({ title: 'First' });
    const second = taskBody({ title: 'Second' });
    await putTask(user.accessToken, first);
    await putTask(user.accessToken, second);

    const everything = await api('/api/tasks', request('GET', undefined, user.accessToken));
    expect(everything.body.tasks.length).toBe(2);
    expect(everything.body.cursor).toBe(everything.body.tasks[1].cursor);
    expect(everything.body.hasMore).toBe(false);

    const third = taskBody({ title: 'Third' });
    await putTask(user.accessToken, third);

    const sinceCursor = await api(`/api/tasks?cursor=${everything.body.cursor}`, request('GET', undefined, user.accessToken));
    expect(sinceCursor.body.tasks.length).toBe(1);
    expect(sinceCursor.body.tasks[0].id).toBe(third['id']);

    const nothingNew = await api(`/api/tasks?cursor=${sinceCursor.body.cursor}`, request('GET', undefined, user.accessToken));
    expect(nothingNew.body.tasks).toEqual([]);
    expect(nothingNew.body.cursor).toBe(sinceCursor.body.cursor);
  });

  it('filters by a timestamp as well', async () => {
    const user = await newUser('since');
    await putTask(user.accessToken, taskBody());

    const all = await api('/api/tasks?since=2000-01-01T00:00:00.000Z', request('GET', undefined, user.accessToken));
    expect(all.body.tasks.length).toBe(1);

    const future = await api('/api/tasks?since=2100-01-01T00:00:00.000Z', request('GET', undefined, user.accessToken));
    expect(future.body.tasks).toEqual([]);

    const bad = await api('/api/tasks?since=yesterday', request('GET', undefined, user.accessToken));
    expect(bad.status).toBe(400);
  });

  it('pages with hasMore', async () => {
    const user = await newUser('paging');
    for (let index = 0; index < 3; index += 1) {
      await putTask(user.accessToken, taskBody({ title: `Page ${index}` }));
    }

    const page = await api('/api/tasks?limit=2', request('GET', undefined, user.accessToken));
    expect(page.body.tasks.length).toBe(2);
    expect(page.body.hasMore).toBe(true);

    const rest = await api(`/api/tasks?limit=2&cursor=${page.body.cursor}`, request('GET', undefined, user.accessToken));
    expect(rest.body.tasks.length).toBe(1);
    expect(rest.body.hasMore).toBe(false);
  });
});

describe('isolation between accounts', () => {
  it('never shows one user the other user\'s tasks', async () => {
    const alice = await newUser('alice');
    const bob = await newUser('bob');

    const aliceTask = taskBody({ title: 'Alice private' });
    await putTask(alice.accessToken, aliceTask);

    const bobList = await api('/api/tasks', request('GET', undefined, bob.accessToken));
    expect(bobList.status).toBe(200);
    expect(bobList.body.tasks).toEqual([]);

    const bobRead = await api(`/api/tasks/${aliceTask['id']}`, request('GET', undefined, bob.accessToken));
    expect(bobRead.status).toBe(404);

    const bobPatch = await api(`/api/tasks/${aliceTask['id']}`, request('PATCH', { title: 'Stolen' }, bob.accessToken));
    expect(bobPatch.status).toBe(404);

    const bobDelete = await api(`/api/tasks/${aliceTask['id']}`, request('DELETE', undefined, bob.accessToken));
    expect(bobDelete.status).toBe(404);

    const aliceRead = await api(`/api/tasks/${aliceTask['id']}`, request('GET', undefined, alice.accessToken));
    expect(aliceRead.status).toBe(200);
    expect(aliceRead.body.task.title).toBe('Alice private');
    expect(aliceRead.body.task.deletedAt).toBeNull();
  });

  it('keeps the same id separate for two accounts', async () => {
    const alice = await newUser('alice2');
    const bob = await newUser('bob2');
    const sharedId = taskBody({ id: 't-same-id', title: 'Alice version' });

    await putTask(alice.accessToken, sharedId);
    const bobWrite = await putTask(bob.accessToken, { ...sharedId, title: 'Bob version' });
    expect(bobWrite.status).toBe(200);
    expect(bobWrite.body.task.title).toBe('Bob version');

    const aliceRead = await api('/api/tasks/t-same-id', request('GET', undefined, alice.accessToken));
    expect(aliceRead.body.task.title).toBe('Alice version');

    const bobRead = await api('/api/tasks/t-same-id', request('GET', undefined, bob.accessToken));
    expect(bobRead.body.task.title).toBe('Bob version');
  });

  it('refuses task calls with no token at all', async () => {
    const result = await api('/api/tasks', request('GET'));
    expect(result.status).toBe(401);
  });
});

describe('batch sync', () => {
  it('applies the good items and reports the bad ones', async () => {
    const user = await newUser('sync');
    const good = taskBody({ title: 'Good' });
    const bad = taskBody({ title: '' });

    const result = await api(
      '/api/sync',
      request('POST', { tasks: [good, bad] }, user.accessToken),
    );

    expect(result.status).toBe(200);
    expect(result.body.results.length).toBe(2);
    expect(result.body.results[0].status).toBe('applied');
    expect(result.body.results[0].task.title).toBe('Good');
    expect(result.body.results[1].status).toBe('rejected');
    expect(result.body.results[1].error).toBe('invalid_title');

    const list = await api('/api/tasks', request('GET', undefined, user.accessToken));
    expect(list.body.tasks.length).toBe(1);
  });

  it('reports a conflict for an older copy instead of overwriting', async () => {
    const user = await newUser('sync-conflict');
    const body = taskBody();
    await putTask(user.accessToken, { ...body, title: 'Server copy' });

    const result = await api(
      '/api/sync',
      request('POST', {
        tasks: [{ ...body, title: 'Stale copy', updatedAt: new Date(Date.now() - 60_000).toISOString() }],
      }, user.accessToken),
    );

    expect(result.body.results[0].status).toBe('rejected');
    expect(result.body.results[0].error).toBe('conflict');
    expect(result.body.results[0].task.title).toBe('Server copy');
  });

  it('refuses a body that is not a task list', async () => {
    const user = await newUser('sync-bad');
    const result = await api('/api/sync', request('POST', { tasks: 'nope' }, user.accessToken));
    expect(result.status).toBe(400);
  });
});

describe('reminders and repeats', () => {
  it('stores a reminder and a repeat and reads them back', async () => {
    const user = await newUser('remind');
    const body = taskBody({
      reminderAt: '2026-12-09T18:00:00.000Z',
      reminderOffsetMinutes: 1200,
      recurrence: 'daily',
      seriesId: 'tseries1',
      recurrenceAnchor: '2026-12-08',
    });

    const created = await putTask(user.accessToken, body);
    expect(created.status).toBe(200);
    expect(created.body.task.reminderAt).toBe('2026-12-09T18:00:00.000Z');
    expect(created.body.task.reminderOffsetMinutes).toBe(1200);
    expect(created.body.task.recurrence).toBe('daily');
    expect(created.body.task.seriesId).toBe('tseries1');
    expect(created.body.task.recurrenceAnchor).toBe('2026-12-08');
  });

  it('reads a row written before the fields existed as a one-off', async () => {
    const user = await newUser('old');
    const body = taskBody();
    const created = await putTask(user.accessToken, body);
    expect(created.body.task.reminderAt).toBeNull();
    expect(created.body.task.reminderOffsetMinutes).toBeNull();
    expect(created.body.task.recurrence).toBe('none');
    expect(created.body.task.seriesId).toBeNull();
  });

  it('keeps the reminder through a patch of another field', async () => {
    const user = await newUser('patchkeep');
    const body = taskBody({
      reminderAt: '2026-12-09T18:00:00.000Z',
      reminderOffsetMinutes: 1200,
      recurrence: 'weekly',
      seriesId: 'tseries2',
      recurrenceAnchor: '2026-12-08',
    });
    await putTask(user.accessToken, body);

    const patched = await api(
      `/api/tasks/${body['id']}`,
      request('PATCH', { title: 'Renamed' }, user.accessToken),
    );
    expect(patched.status).toBe(200);
    expect(patched.body.task.reminderAt).toBe('2026-12-09T18:00:00.000Z');
    expect(patched.body.task.reminderOffsetMinutes).toBe(1200);
    expect(patched.body.task.recurrence).toBe('weekly');
  });

  it('refuses a repeat it does not know, and a nonsense offset', async () => {
    const user = await newUser('badrepeat');
    const badRepeat = await putTask(user.accessToken, taskBody({ recurrence: 'yearly' }));
    expect(badRepeat.status).toBe(400);
    expect(badRepeat.body.error).toBe('invalid_recurrence');

    const badOffset = await putTask(
      user.accessToken,
      taskBody({ reminderOffsetMinutes: 1.5 }),
    );
    expect(badOffset.status).toBe(400);
    expect(badOffset.body.error).toBe('invalid_reminderOffsetMinutes');
  });

  it('carries the fields through a sync push and pull', async () => {
    const user = await newUser('syncfields');
    const body = taskBody({
      reminderAt: '2026-12-09T18:00:00.000Z',
      reminderOffsetMinutes: 1200,
      recurrence: 'monthly',
      seriesId: 'tseries3',
      recurrenceAnchor: '2026-12-31',
    });

    const pushed = await api(
      '/api/sync',
      request('POST', { tasks: [body] }, user.accessToken),
    );
    expect(pushed.status).toBe(200);
    expect(pushed.body.results[0].status).toBe('applied');

    const pulled = await api('/api/tasks?cursor=0', request('GET', undefined, user.accessToken));
    const row = pulled.body.tasks.find((task: { id: string }) => task.id === body['id']);
    expect(row.reminderAt).toBe('2026-12-09T18:00:00.000Z');
    expect(row.reminderOffsetMinutes).toBe(1200);
    expect(row.recurrence).toBe('monthly');
    expect(row.seriesId).toBe('tseries3');
    expect(row.recurrenceAnchor).toBe('2026-12-31');
  });
});
