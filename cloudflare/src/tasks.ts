import { ApiError, readJsonObject } from './http';
import type { Bindings, ChecklistItem, TaskDto, TaskRow } from './types';
import {
  LIMITS,
  asChecklist,
  asDateOnly,
  asInteger,
  asLimit,
  asNotes,
  asPriority,
  asOffsetMinutes,
  asRecordId,
  asRecurrence,
  asStatus,
  asTags,
  asTimestamp,
  asTitle,
} from './validation';

const TASK_COLUMNS = [
  'user_id',
  'id',
  'title',
  'notes',
  'scheduled_date',
  'due_date',
  'status',
  'priority',
  'tags',
  'checklist',
  'sort_index',
  'created_at',
  'updated_at',
  'completed_at',
  'archived_at',
  'reminder_at',
  'reminder_offset_minutes',
  'recurrence',
  'series_id',
  'recurrence_anchor',
  'deleted_at',
  'server_updated_at',
  'seq',
].join(', ');

const UPSERT_SQL = `
INSERT INTO tasks (
  user_id, id, title, notes, scheduled_date, due_date, status, priority,
  tags, checklist, sort_index, created_at, updated_at, completed_at,
  archived_at, reminder_at, reminder_offset_minutes, recurrence, series_id,
  recurrence_anchor, deleted_at, server_updated_at, seq
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT (user_id, id) DO UPDATE SET
  title = excluded.title,
  notes = excluded.notes,
  scheduled_date = excluded.scheduled_date,
  due_date = excluded.due_date,
  status = excluded.status,
  priority = excluded.priority,
  tags = excluded.tags,
  checklist = excluded.checklist,
  sort_index = excluded.sort_index,
  updated_at = excluded.updated_at,
  completed_at = excluded.completed_at,
  archived_at = excluded.archived_at,
  reminder_at = excluded.reminder_at,
  reminder_offset_minutes = excluded.reminder_offset_minutes,
  recurrence = excluded.recurrence,
  series_id = excluded.series_id,
  recurrence_anchor = excluded.recurrence_anchor,
  deleted_at = excluded.deleted_at,
  server_updated_at = excluded.server_updated_at,
  seq = excluded.seq
`;

function parseJsonArray<T>(raw: string): T[] {
  try {
    const parsed: unknown = JSON.parse(raw);
    return Array.isArray(parsed) ? (parsed as T[]) : [];
  } catch {
    return [];
  }
}

export function rowToDto(row: TaskRow): TaskDto {
  return {
    id: row.id,
    title: row.title,
    notes: row.notes,
    scheduledDate: row.scheduled_date,
    dueDate: row.due_date,
    status: row.status as TaskDto['status'],
    priority: row.priority as TaskDto['priority'],
    tags: parseJsonArray<string>(row.tags),
    checklist: parseJsonArray<ChecklistItem>(row.checklist),
    sortIndex: row.sort_index,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    completedAt: row.completed_at,
    archivedAt: row.archived_at,
    reminderAt: row.reminder_at ?? null,
    reminderOffsetMinutes: row.reminder_offset_minutes ?? null,
    recurrence: (row.recurrence ?? 'none') as TaskDto['recurrence'],
    seriesId: row.series_id ?? null,
    recurrenceAnchor: row.recurrence_anchor ?? null,
    deletedAt: row.deleted_at,
    serverUpdatedAt: row.server_updated_at,
    cursor: row.seq,
  };
}

export interface TaskInput {
  id: string;
  title: string;
  notes: string;
  scheduledDate: string | null;
  dueDate: string | null;
  status: TaskDto['status'];
  priority: TaskDto['priority'];
  tags: string[];
  checklist: ChecklistItem[];
  sortIndex: number;
  createdAt: string;
  updatedAt: string;
  completedAt: string | null;
  archivedAt: string | null;
  reminderAt: string | null;
  reminderOffsetMinutes: number | null;
  recurrence: TaskDto['recurrence'];
  seriesId: string | null;
  recurrenceAnchor: string | null;
  deletedAt: string | null;
}

/**
 * Turns one JSON object into a task the server is willing to store. Anything
 * the client is not allowed to set (user_id, cursor, server_updated_at) is
 * simply never read from the body.
 */
export function parseTask(body: Record<string, unknown>, id: string, nowIso: string): TaskInput {
  return {
    id,
    title: asTitle(body['title']),
    notes: asNotes(body['notes']),
    scheduledDate: asDateOnly(body['scheduledDate'], 'scheduledDate'),
    dueDate: asDateOnly(body['dueDate'], 'dueDate'),
    status: body['status'] === undefined || body['status'] === null ? 'notStarted' : asStatus(body['status']),
    priority:
      body['priority'] === undefined || body['priority'] === null ? 'none' : asPriority(body['priority']),
    tags: asTags(body['tags']),
    checklist: asChecklist(body['checklist']),
    sortIndex: asInteger(body['sortIndex'], 'sortIndex', 0),
    createdAt: asTimestamp(body['createdAt'], 'createdAt') ?? nowIso,
    updatedAt: asTimestamp(body['updatedAt'], 'updatedAt') ?? nowIso,
    completedAt: asTimestamp(body['completedAt'], 'completedAt'),
    archivedAt: asTimestamp(body['archivedAt'], 'archivedAt'),
    reminderAt: asTimestamp(body['reminderAt'], 'reminderAt'),
    reminderOffsetMinutes: asOffsetMinutes(
      body['reminderOffsetMinutes'],
      'reminderOffsetMinutes',
    ),
    recurrence: asRecurrence(body['recurrence']),
    seriesId: body['seriesId'] === undefined || body['seriesId'] === null
      ? null
      : asRecordId(body['seriesId'], 'seriesId'),
    recurrenceAnchor: asDateOnly(body['recurrenceAnchor'], 'recurrenceAnchor'),
    deletedAt: asTimestamp(body['deletedAt'], 'deletedAt'),
  };
}

async function nextCursor(db: D1Database, userId: string): Promise<number> {
  const row = await db
    .prepare(
      `INSERT INTO user_counters (user_id, seq) VALUES (?, 1)
       ON CONFLICT (user_id) DO UPDATE SET seq = seq + 1
       RETURNING seq`,
    )
    .bind(userId)
    .first<{ seq: number }>();
  if (!row) throw new ApiError(500, 'cursor_failed', 'Could not allocate a sync cursor.');
  return row.seq;
}

async function findRow(db: D1Database, userId: string, id: string): Promise<TaskRow | null> {
  return db
    .prepare(`SELECT ${TASK_COLUMNS} FROM tasks WHERE user_id = ? AND id = ?`)
    .bind(userId, id)
    .first<TaskRow>();
}

async function writeTask(
  db: D1Database,
  userId: string,
  input: TaskInput,
  options: { mustNotExist?: boolean; checkConflict?: boolean } = {},
): Promise<TaskDto> {
  const existing = await findRow(db, userId, input.id);

  if (options.mustNotExist && existing) {
    throw new ApiError(409, 'task_exists', 'A task with that id already exists.', {
      task: rowToDto(existing),
    });
  }

  if (options.checkConflict && existing) {
    if (Date.parse(existing.updated_at) > Date.parse(input.updatedAt)) {
      throw new ApiError(409, 'conflict', 'The server has a newer copy of this task.', {
        task: rowToDto(existing),
      });
    }
  }

  const seq = await nextCursor(db, userId);
  const serverUpdatedAt = new Date().toISOString();
  const createdAt = existing?.created_at ?? input.createdAt;

  await db
    .prepare(UPSERT_SQL)
    .bind(
      userId,
      input.id,
      input.title,
      input.notes,
      input.scheduledDate,
      input.dueDate,
      input.status,
      input.priority,
      JSON.stringify(input.tags),
      JSON.stringify(input.checklist),
      input.sortIndex,
      createdAt,
      input.updatedAt,
      input.completedAt,
      input.archivedAt,
      input.reminderAt,
      input.reminderOffsetMinutes,
      input.recurrence,
      input.seriesId,
      input.recurrenceAnchor,
      input.deletedAt,
      serverUpdatedAt,
      seq,
    )
    .run();

  const row = await findRow(db, userId, input.id);
  if (!row) throw new ApiError(500, 'write_failed', 'The task could not be read back.');
  return rowToDto(row);
}

export interface ListParams {
  cursor: number;
  since: string | null;
  limit: number;
  includeDeleted: boolean;
}

export interface ListResult {
  tasks: TaskDto[];
  cursor: number;
  hasMore: boolean;
  serverTime: string;
}

export function parseListParams(url: URL): ListParams {
  const rawCursor = url.searchParams.get('cursor');
  let cursor = 0;
  if (rawCursor !== null && rawCursor !== '') {
    const parsed = Number.parseInt(rawCursor, 10);
    if (!Number.isInteger(parsed) || parsed < 0) {
      throw new ApiError(400, 'invalid_cursor', 'The cursor must be a whole number.');
    }
    cursor = parsed;
  }
  const since = asTimestamp(url.searchParams.get('since'), 'since');
  const limit = asLimit(url.searchParams.get('limit'), 200, 500);
  const includeDeleted = url.searchParams.get('includeDeleted') !== 'false';
  return { cursor, since, limit, includeDeleted };
}

export async function listTasks(db: D1Database, userId: string, params: ListParams): Promise<ListResult> {
  const conditions = ['user_id = ?', 'seq > ?'];
  const values: unknown[] = [userId, params.cursor];
  if (params.since !== null) {
    conditions.push('server_updated_at > ?');
    values.push(params.since);
  }
  if (!params.includeDeleted) {
    conditions.push('deleted_at IS NULL');
  }

  const { results } = await db
    .prepare(
      `SELECT ${TASK_COLUMNS} FROM tasks WHERE ${conditions.join(' AND ')} ORDER BY seq ASC LIMIT ?`,
    )
    .bind(...values, params.limit + 1)
    .all<TaskRow>();

  const rows = results ?? [];
  const hasMore = rows.length > params.limit;
  const page = hasMore ? rows.slice(0, params.limit) : rows;
  const tasks = page.map(rowToDto);
  const last = tasks[tasks.length - 1];
  return {
    tasks,
    cursor: last ? last.cursor : params.cursor,
    hasMore,
    serverTime: new Date().toISOString(),
  };
}

export async function getTask(db: D1Database, userId: string, id: string): Promise<TaskDto> {
  const row = await findRow(db, userId, id);
  if (!row) throw new ApiError(404, 'task_not_found', 'No such task.');
  return rowToDto(row);
}

export async function createTask(
  db: D1Database,
  userId: string,
  request: Request,
): Promise<TaskDto> {
  const body = await readJsonObject(request);
  const id = asRecordId(body['id'] ?? `t${crypto.randomUUID().replace(/-/g, '')}`);
  const input = parseTask(body, id, new Date().toISOString());
  return writeTask(db, userId, input, { mustNotExist: true });
}

export async function replaceTask(
  db: D1Database,
  userId: string,
  id: string,
  request: Request,
): Promise<TaskDto> {
  const body = await readJsonObject(request);
  const input = parseTask(body, id, new Date().toISOString());
  return writeTask(db, userId, input, { checkConflict: true });
}

export async function patchTask(
  db: D1Database,
  userId: string,
  id: string,
  request: Request,
): Promise<TaskDto> {
  const body = await readJsonObject(request);
  const row = await findRow(db, userId, id);
  if (!row) throw new ApiError(404, 'task_not_found', 'No such task.');

  const merged: Record<string, unknown> = { ...rowToDto(row) };
  for (const key of [
    'title',
    'notes',
    'scheduledDate',
    'dueDate',
    'status',
    'priority',
    'tags',
    'checklist',
    'sortIndex',
    'createdAt',
    'completedAt',
    'archivedAt',
    'reminderAt',
    'reminderOffsetMinutes',
    'recurrence',
    'seriesId',
    'recurrenceAnchor',
    'deletedAt',
  ]) {
    if (key in body) merged[key] = body[key];
  }
  merged['updatedAt'] = body['updatedAt'] ?? new Date().toISOString();

  const input = parseTask(merged, id, new Date().toISOString());
  return writeTask(db, userId, input);
}

export async function deleteTask(db: D1Database, userId: string, id: string): Promise<TaskDto> {
  const row = await findRow(db, userId, id);
  if (!row) throw new ApiError(404, 'task_not_found', 'No such task.');
  if (row.deleted_at !== null) return rowToDto(row);

  const now = new Date().toISOString();
  const seq = await nextCursor(db, userId);
  await db
    .prepare(
      'UPDATE tasks SET deleted_at = ?, updated_at = ?, server_updated_at = ?, seq = ? WHERE user_id = ? AND id = ?',
    )
    .bind(now, now, now, seq, userId, id)
    .run();

  const updated = await findRow(db, userId, id);
  if (!updated) throw new ApiError(500, 'write_failed', 'The task could not be read back.');
  return rowToDto(updated);
}

export interface SyncItemResult {
  id: string | null;
  status: 'applied' | 'rejected';
  task?: TaskDto;
  error?: string;
  message?: string;
}

export interface SyncResult {
  results: SyncItemResult[];
  serverTime: string;
}

/** Push a batch of local changes. Each item succeeds or fails on its own. */
export async function syncTasks(env: Bindings, userId: string, request: Request): Promise<SyncResult> {
  // A full batch of 200 tasks, each with long notes, is a few megabytes.
  const body = await readJsonObject(request, 8 * 1024 * 1024);
  const raw = body['tasks'];
  if (!Array.isArray(raw)) {
    throw new ApiError(400, 'invalid_body', 'Send { "tasks": [ ... ] }.');
  }
  if (raw.length > LIMITS.batch) {
    throw new ApiError(400, 'batch_too_large', `Send at most ${LIMITS.batch} tasks per request.`);
  }

  const results: SyncItemResult[] = [];
  for (const entry of raw) {
    const fallbackId =
      typeof entry === 'object' && entry !== null && typeof (entry as Record<string, unknown>)['id'] === 'string'
        ? ((entry as Record<string, unknown>)['id'] as string)
        : null;
    try {
      if (typeof entry !== 'object' || entry === null || Array.isArray(entry)) {
        throw new ApiError(400, 'invalid_body', 'Each task must be an object.');
      }
      const record = entry as Record<string, unknown>;
      const id = asRecordId(record['id']);
      const input = parseTask(record, id, new Date().toISOString());
      const task = await writeTask(env.DB, userId, input, { checkConflict: true });
      results.push({ id, status: 'applied', task });
    } catch (error) {
      if (error instanceof ApiError) {
        const details = error.details as { task?: TaskDto } | undefined;
        results.push({
          id: fallbackId,
          status: 'rejected',
          error: error.code,
          message: error.message,
          ...(details?.task ? { task: details.task } : {}),
        });
      } else {
        throw error;
      }
    }
  }

  return { results, serverTime: new Date().toISOString() };
}
