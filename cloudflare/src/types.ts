/** Everything the Worker is bound to. Secrets live in the Worker, never in git. */
export interface Bindings {
  DB: D1Database;
  /** Signs access tokens. Set with `wrangler secret put AUTH_SECRET`. */
  AUTH_SECRET: string;
  ACCESS_TOKEN_TTL_SECONDS?: string;
  REFRESH_TOKEN_TTL_SECONDS?: string;
  PBKDF2_ITERATIONS?: string;
  CORS_ORIGINS?: string;
  /** Brute-force protection, all in seconds unless the name says otherwise. */
  LOGIN_WINDOW_SECONDS?: string;
  LOGIN_BLOCK_SECONDS?: string;
  LOGIN_FAILURE_DELAY_MS?: string;
}

export type Env = Bindings;

/** The four states the Flutter app uses, spelled exactly as it stores them. */
export const TASK_STATUSES = ['notStarted', 'inProgress', 'done', 'cancelled'] as const;
export type TaskStatus = (typeof TASK_STATUSES)[number];

export const TASK_PRIORITIES = ['none', 'low', 'medium', 'high'] as const;
export type TaskPriority = (typeof TASK_PRIORITIES)[number];

/** How often a task comes back, spelled exactly as the app stores it. */
export const TASK_RECURRENCES = ['none', 'daily', 'weekly', 'monthly'] as const;
export type TaskRecurrence = (typeof TASK_RECURRENCES)[number];

export interface ChecklistItem {
  id: string;
  text: string;
  done: boolean;
}

/**
 * A task as the API sends it. The field names match `lib/data/task.dart` in the
 * Flutter app, so the client can hand the body straight to `Task.fromJson`.
 * The last three fields are the server's own bookkeeping.
 */
export interface TaskDto {
  id: string;
  title: string;
  notes: string;
  scheduledDate: string | null;
  dueDate: string | null;
  status: TaskStatus;
  priority: TaskPriority;
  tags: string[];
  checklist: ChecklistItem[];
  sortIndex: number;
  createdAt: string;
  updatedAt: string;
  completedAt: string | null;
  archivedAt: string | null;
  /** The instant a reminder fires, in UTC, or null for no reminder. */
  reminderAt?: string | null;
  /** Minutes from the task's own day to the reminder's local time. */
  reminderOffsetMinutes?: number | null;
  /** 'none' for a one-off. */
  recurrence?: TaskRecurrence;
  /** The first task of a repeating series. */
  seriesId?: string | null;
  /** The day the series counts from, `yyyy-mm-dd`. */
  recurrenceAnchor?: string | null;
  /** Set on a tombstone. A deleted task is never removed from the table. */
  deletedAt: string | null;
  /** When the server last wrote this row. */
  serverUpdatedAt: string;
  /** Sync cursor for this row. Pull with `?cursor=` to get everything newer. */
  cursor: number;
}

export interface UserDto {
  id: string;
  email: string;
  createdAt: string;
}

export interface TaskRow {
  user_id: string;
  id: string;
  title: string;
  notes: string;
  scheduled_date: string | null;
  due_date: string | null;
  status: string;
  priority: string;
  tags: string;
  checklist: string;
  sort_index: number;
  created_at: string;
  updated_at: string;
  completed_at: string | null;
  archived_at: string | null;
  reminder_at: string | null;
  reminder_offset_minutes: number | null;
  recurrence: string | null;
  series_id: string | null;
  recurrence_anchor: string | null;
  deleted_at: string | null;
  server_updated_at: string;
  seq: number;
}

export interface UserRow {
  id: string;
  email: string;
  password_hash: string;
  created_at: string;
  updated_at: string;
}

export interface SessionRow {
  id: string;
  user_id: string;
  token_hash: string;
  created_at: string;
  expires_at: string;
  revoked_at: string | null;
  last_used_at: string | null;
}

export interface LoginAttemptRow {
  bucket: string;
  failures: number;
  first_failure_at: string;
  last_failure_at: string;
  blocked_until: string | null;
}
