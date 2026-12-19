import { ApiError } from './http';
import { TASK_PRIORITIES, TASK_RECURRENCES, TASK_STATUSES } from './types';
import type { ChecklistItem, TaskPriority, TaskRecurrence, TaskStatus } from './types';

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const DATE_ONLY_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

export const LIMITS = {
  email: 254,
  passwordMin: 8,
  passwordMax: 200,
  title: 500,
  notes: 20_000,
  tags: 50,
  tagLength: 64,
  checklistItems: 200,
  checklistText: 500,
  idLength: 120,
  batch: 200,
} as const;

export function asEmail(value: unknown): string {
  if (typeof value !== 'string') {
    throw new ApiError(400, 'invalid_email', 'Enter an email address.');
  }
  const email = value.trim().toLowerCase();
  if (email.length > LIMITS.email || !EMAIL_PATTERN.test(email)) {
    throw new ApiError(400, 'invalid_email', 'That email address does not look right.');
  }
  return email;
}

export function asPassword(value: unknown): string {
  if (typeof value !== 'string') {
    throw new ApiError(400, 'weak_password', 'Enter a password.');
  }
  if (value.length < LIMITS.passwordMin) {
    throw new ApiError(
      400,
      'weak_password',
      `The password must be at least ${LIMITS.passwordMin} characters.`,
    );
  }
  if (value.length > LIMITS.passwordMax) {
    throw new ApiError(
      400,
      'weak_password',
      `The password must be at most ${LIMITS.passwordMax} characters.`,
    );
  }
  return value;
}

export function asRecordId(value: unknown, field = 'id'): string {
  if (typeof value !== 'string') {
    throw new ApiError(400, 'invalid_id', `The ${field} must be a string.`);
  }
  const id = value.trim();
  if (id === '' || id.length > LIMITS.idLength || !/^[A-Za-z0-9._:-]+$/.test(id)) {
    throw new ApiError(
      400,
      'invalid_id',
      `The ${field} must be 1 to ${LIMITS.idLength} characters of letters, digits, dot, dash, colon or underscore.`,
    );
  }
  return id;
}

export function asTitle(value: unknown): string {
  if (typeof value !== 'string') {
    throw new ApiError(400, 'invalid_title', 'A task needs a title.');
  }
  const title = value.trim();
  if (title === '') {
    throw new ApiError(400, 'invalid_title', 'A task needs a title.');
  }
  if (title.length > LIMITS.title) {
    throw new ApiError(400, 'invalid_title', `The title must be at most ${LIMITS.title} characters.`);
  }
  return title;
}

export function asNotes(value: unknown): string {
  if (value === undefined || value === null) return '';
  if (typeof value !== 'string') {
    throw new ApiError(400, 'invalid_notes', 'The notes must be text.');
  }
  if (value.length > LIMITS.notes) {
    throw new ApiError(400, 'invalid_notes', `The notes must be at most ${LIMITS.notes} characters.`);
  }
  return value;
}

/** A calendar day, `yyyy-mm-dd`, exactly as the app stores it. */
export function asDateOnly(value: unknown, field: string): string | null {
  if (value === undefined || value === null || value === '') return null;
  if (typeof value !== 'string' || !DATE_ONLY_PATTERN.test(value)) {
    throw new ApiError(400, `invalid_${field}`, `The ${field} must look like 2026-12-08.`);
  }
  const parsed = Date.parse(`${value}T00:00:00Z`);
  if (Number.isNaN(parsed) || new Date(parsed).toISOString().slice(0, 10) !== value) {
    throw new ApiError(400, `invalid_${field}`, `The ${field} is not a real date.`);
  }
  return value;
}

/** An ISO 8601 instant, normalised to UTC. */
export function asTimestamp(value: unknown, field: string): string | null {
  if (value === undefined || value === null || value === '') return null;
  if (typeof value !== 'string') {
    throw new ApiError(400, `invalid_${field}`, `The ${field} must be a timestamp.`);
  }
  const parsed = Date.parse(value);
  if (Number.isNaN(parsed)) {
    throw new ApiError(400, `invalid_${field}`, `The ${field} is not a valid timestamp.`);
  }
  return new Date(parsed).toISOString();
}

export function asStatus(value: unknown): TaskStatus {
  if (typeof value === 'string' && (TASK_STATUSES as readonly string[]).includes(value)) {
    return value as TaskStatus;
  }
  throw new ApiError(
    400,
    'invalid_status',
    `The status must be one of ${TASK_STATUSES.join(', ')}.`,
  );
}

export function asPriority(value: unknown): TaskPriority {
  if (typeof value === 'string' && (TASK_PRIORITIES as readonly string[]).includes(value)) {
    return value as TaskPriority;
  }
  throw new ApiError(
    400,
    'invalid_priority',
    `The priority must be one of ${TASK_PRIORITIES.join(', ')}.`,
  );
}

export function asRecurrence(value: unknown): TaskRecurrence {
  if (value === undefined || value === null || value === '') return 'none';
  if (typeof value === 'string' && (TASK_RECURRENCES as readonly string[]).includes(value)) {
    return value as TaskRecurrence;
  }
  throw new ApiError(
    400,
    'invalid_recurrence',
    `The repeat must be one of ${TASK_RECURRENCES.join(', ')}.`,
  );
}

/** A reminder's distance from the task's own day, in minutes. */
export function asOffsetMinutes(value: unknown, field: string): number | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'number' || !Number.isInteger(value) || Math.abs(value) > 525_600) {
    throw new ApiError(
      400,
      `invalid_${field}`,
      `The ${field} must be a whole number of minutes within a year.`,
    );
  }
  return value;
}

export function asTags(value: unknown): string[] {
  if (value === undefined || value === null) return [];
  if (!Array.isArray(value)) {
    throw new ApiError(400, 'invalid_tags', 'The tags must be a list of strings.');
  }
  if (value.length > LIMITS.tags) {
    throw new ApiError(400, 'invalid_tags', `A task can have at most ${LIMITS.tags} tags.`);
  }
  const tags: string[] = [];
  for (const entry of value) {
    if (typeof entry !== 'string') {
      throw new ApiError(400, 'invalid_tags', 'The tags must be a list of strings.');
    }
    const tag = entry.trim();
    if (tag === '') continue;
    if (tag.length > LIMITS.tagLength) {
      throw new ApiError(400, 'invalid_tags', `A tag must be at most ${LIMITS.tagLength} characters.`);
    }
    tags.push(tag);
  }
  return tags;
}

export function asChecklist(value: unknown): ChecklistItem[] {
  if (value === undefined || value === null) return [];
  if (!Array.isArray(value)) {
    throw new ApiError(400, 'invalid_checklist', 'The checklist must be a list.');
  }
  if (value.length > LIMITS.checklistItems) {
    throw new ApiError(
      400,
      'invalid_checklist',
      `A checklist can have at most ${LIMITS.checklistItems} items.`,
    );
  }
  const items: ChecklistItem[] = [];
  for (const entry of value) {
    if (typeof entry !== 'object' || entry === null) {
      throw new ApiError(400, 'invalid_checklist', 'Each checklist item must be an object.');
    }
    const item = entry as Record<string, unknown>;
    const id = asRecordId(item['id'], 'checklist item id');
    const text = typeof item['text'] === 'string' ? item['text'] : '';
    if (text.length > LIMITS.checklistText) {
      throw new ApiError(
        400,
        'invalid_checklist',
        `A checklist item must be at most ${LIMITS.checklistText} characters.`,
      );
    }
    items.push({ id, text, done: item['done'] === true });
  }
  return items;
}

export function asInteger(value: unknown, field: string, fallback: number): number {
  if (value === undefined || value === null) return fallback;
  if (typeof value !== 'number' || !Number.isInteger(value) || Math.abs(value) > 2_000_000_000) {
    throw new ApiError(400, `invalid_${field}`, `The ${field} must be a whole number.`);
  }
  return value;
}

export function asLimit(value: string | null, fallback: number, max: number): number {
  if (value === null || value === '') return fallback;
  const parsed = Number.parseInt(value, 10);
  if (!Number.isInteger(parsed) || parsed < 1) {
    throw new ApiError(400, 'invalid_limit', 'The limit must be a positive whole number.');
  }
  return Math.min(parsed, max);
}
