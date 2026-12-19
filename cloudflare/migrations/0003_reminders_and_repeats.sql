-- Reminders and repeating tasks.
--
-- All five columns are nullable or defaulted, so rows written before this
-- migration read back exactly as they did: a task with no reminder and no
-- repeat. A client older than this schema simply never sends them, and the
-- server keeps the stored value only when the client sends the whole row, so
-- the app and the Worker have to be upgraded in that order: Worker first.

-- The instant a reminder fires, in UTC.
ALTER TABLE tasks ADD COLUMN reminder_at TEXT;

-- Minutes from the start of the task's own day to the reminder's local time.
-- It is what carries "the evening before at 20:00" onto the next occurrence of
-- a repeating task.
ALTER TABLE tasks ADD COLUMN reminder_offset_minutes INTEGER;

-- 'none' | 'daily' | 'weekly' | 'monthly'. Defaulted, so every existing row is
-- a one-off.
ALTER TABLE tasks ADD COLUMN recurrence TEXT NOT NULL DEFAULT 'none';

-- The first task of a repeating series, and the day that series counts from.
ALTER TABLE tasks ADD COLUMN series_id TEXT;
ALTER TABLE tasks ADD COLUMN recurrence_anchor TEXT;
