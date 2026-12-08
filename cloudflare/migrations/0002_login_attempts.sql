-- Brute-force protection for sign-in.
--
-- One row per bucket, where a bucket is `email:<address>` or `ip:<address>`.
-- A block is only ever a timestamp a few minutes ahead, and a good sign-in
-- wipes the email's row, so this can slow an attacker down but never locks a
-- person out for good.

CREATE TABLE login_attempts (
  bucket           TEXT PRIMARY KEY,
  failures         INTEGER NOT NULL DEFAULT 0,
  first_failure_at TEXT NOT NULL,
  last_failure_at  TEXT NOT NULL,
  blocked_until    TEXT
);

CREATE INDEX login_attempts_last_failure ON login_attempts (last_failure_at);
