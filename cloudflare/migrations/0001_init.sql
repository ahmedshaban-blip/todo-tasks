-- Users, sessions, and per-user tasks.
--
-- Everything the API touches lives under a user_id, and tasks are keyed by
-- (user_id, id) so one user's client-generated id can never collide with, or
-- reach, another user's row.

CREATE TABLE users (
  id            TEXT PRIMARY KEY,
  email         TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  created_at    TEXT NOT NULL,
  updated_at    TEXT NOT NULL
);

CREATE UNIQUE INDEX users_email_unique ON users (email);

CREATE TABLE sessions (
  id           TEXT PRIMARY KEY,
  user_id      TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  token_hash   TEXT NOT NULL UNIQUE,
  created_at   TEXT NOT NULL,
  expires_at   TEXT NOT NULL,
  revoked_at   TEXT,
  last_used_at TEXT
);

CREATE INDEX sessions_user_id ON sessions (user_id);

-- One counter per user, bumped on every write. `seq` is the sync cursor: a
-- client asks for everything above the highest number it has seen. It is
-- server-assigned, so a wrong clock on a client cannot make it miss changes.
CREATE TABLE user_counters (
  user_id TEXT PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
  seq     INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE tasks (
  user_id           TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  id                TEXT NOT NULL,
  title             TEXT NOT NULL,
  notes             TEXT NOT NULL DEFAULT '',
  scheduled_date    TEXT,
  due_date          TEXT,
  status            TEXT NOT NULL DEFAULT 'notStarted'
                      CHECK (status IN ('notStarted', 'inProgress', 'done', 'cancelled')),
  priority          TEXT NOT NULL DEFAULT 'none'
                      CHECK (priority IN ('none', 'low', 'medium', 'high')),
  tags              TEXT NOT NULL DEFAULT '[]',
  checklist         TEXT NOT NULL DEFAULT '[]',
  sort_index        INTEGER NOT NULL DEFAULT 0,
  created_at        TEXT NOT NULL,
  updated_at        TEXT NOT NULL,
  completed_at      TEXT,
  archived_at       TEXT,
  deleted_at        TEXT,
  server_updated_at TEXT NOT NULL,
  seq               INTEGER NOT NULL,
  PRIMARY KEY (user_id, id)
);

CREATE INDEX tasks_user_seq ON tasks (user_id, seq);
CREATE INDEX tasks_user_server_updated ON tasks (user_id, server_updated_at);
