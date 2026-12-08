# Todo Tasks API: Cloudflare Worker + D1

The server side of Todo Tasks: accounts, sign-in, and one private task list per
account, stored in Cloudflare D1.

The Windows app stays offline-first. It keeps writing its own JSON files and
keeps working with no network; this API is a sync target it can push to and
pull from, not a replacement for local storage.

## What is here

```
cloudflare/
  src/index.ts              the Worker: routing, CORS, error shape
  src/auth.ts               register, login, refresh, logout, current user
  src/password.ts           PBKDF2-SHA256 hashing and checking
  src/tokens.ts             signed access tokens (HS256)
  src/tasks.ts              task CRUD, the pull endpoint, batch sync
  src/validation.ts         what the server will accept
  migrations/0001_init.sql  users, sessions, tasks, per-user sync counter
  test/                     the tests (they run in the real Workers runtime)
  scripts/ensure-d1.mjs     finds or creates the D1 database
  scripts/ensure-auth-secret.mjs  makes sure the Worker has a signing secret
```

## The API

Base URL after the first deploy: `https://todo-tasks-api.<your-subdomain>.workers.dev`

Every task call needs a header: `Authorization: Bearer <accessToken>`

| Method | Path | What it does |
| --- | --- | --- |
| GET | `/health` | says whether the Worker is up |
| POST | `/api/auth/register` | `{email, password}` -> `201` with tokens |
| POST | `/api/auth/login` | `{email, password}` -> tokens |
| POST | `/api/auth/refresh` | `{refreshToken}` -> a new pair; the old one is spent |
| POST | `/api/auth/logout` | `{refreshToken}` -> ends that session |
| GET | `/api/auth/me` | the signed-in user |
| GET | `/api/tasks` | pull, see below |
| POST | `/api/tasks` | create; `409` if that id already exists |
| GET | `/api/tasks/{id}` | one task |
| PUT | `/api/tasks/{id}` | create or replace; `409` if the server copy is newer |
| PATCH | `/api/tasks/{id}` | change only the fields you send |
| DELETE | `/api/tasks/{id}` | leaves a tombstone, does not erase the row |
| POST | `/api/sync` | push up to 200 changed tasks in one call |

A token response looks like this:

```json
{
  "user": { "id": "u_...", "email": "ahmed@example.com", "createdAt": "2026-12-08T14:00:00.000Z" },
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "tokenType": "Bearer",
  "expiresIn": 900,
  "refreshToken": "8Kd...",
  "refreshTokenExpiresAt": "2027-01-07T14:00:00.000Z"
}
```

A task looks like the app's own `Task.toJson()`, plus three server fields:

```json
{
  "id": "t1a2b3c4d5",
  "title": "Call the bank",
  "notes": "",
  "scheduledDate": "2026-12-08",
  "dueDate": null,
  "status": "notStarted",
  "priority": "medium",
  "tags": ["money"],
  "checklist": [{ "id": "c1", "text": "Find the number", "done": false }],
  "sortIndex": 0,
  "createdAt": "2026-12-08T14:00:00.000Z",
  "updatedAt": "2026-12-08T14:00:00.000Z",
  "completedAt": null,
  "archivedAt": null,
  "deletedAt": null,
  "serverUpdatedAt": "2026-12-08T14:00:01.204Z",
  "cursor": 7
}
```

Errors are always JSON:

```json
{ "error": "invalid_credentials", "message": "That email or password is not right." }
```

A conflict on `PUT` or on sync adds the server's copy under `details.task` (or
`task` in a sync result item), so the client can show what won without a second
request.

## How sync works

- **Ids come from the client.** The app already makes them (`t` plus a clock
  stamp plus noise), so a task keeps its id across devices and a retry after a
  timeout cannot create a duplicate. Tasks are keyed by `(user_id, id)`, so the
  same id in two accounts is two separate rows.
- **`updatedAt` is the client's clock**, and it is what the conflict rule uses.
  The server also stamps `serverUpdatedAt` from its own clock, so a device with
  a wrong clock cannot poison the pull order.
- **`cursor` is the pull position.** The server keeps a counter per user and
  bumps it on every write; each row carries the number it got. `GET
  /api/tasks?cursor=7` returns everything with a higher number, oldest first,
  plus the new `cursor` and `hasMore`. Because the counter is the server's, no
  amount of client clock skew can make a device miss a change.
- **`?since=<ISO timestamp>`** also works, filtering on `serverUpdatedAt`. It is
  easier to read, but `cursor` is the safer one to store.
- **Deletes are tombstones.** `DELETE` sets `deletedAt` and bumps the cursor, so
  the delete reaches the other devices. Tombstones come back on a pull unless
  you pass `includeDeleted=false`.
- **Conflicts go to the newer copy.** If a write carries an `updatedAt` older
  than the row on the server, the server answers `409` and hands back its copy
  instead of overwriting. Same rule inside `/api/sync`, where a rejected item
  does not stop the rest of the batch.

A first sync, in order:

1. `POST /api/auth/login`, keep `accessToken` and `refreshToken`.
2. `GET /api/tasks` with no cursor: that is the whole server side. Apply it to
   the local file (newer `updatedAt` wins per task).
3. Push local tasks that never went up with `POST /api/sync`.
4. From then on, pull with the stored `cursor` and push changed rows. When an
   access token expires (15 minutes), `POST /api/auth/refresh` with the refresh
   token and keep the new pair.

## Deploy it

### 1. Make an API token

Cloudflare dashboard, **My Profile > API Tokens > Create Token > Custom token**,
with these three permissions:

- Account, **Workers Scripts: Edit**
- Account, **D1: Edit**
- Account, **Account Settings: Read**

Scope it to your account and nothing else. Do not use the Global API Key.

### 2. Add the two repository secrets

On the GitHub repository: **Settings > Secrets and variables > Actions > New
repository secret**.

- `CLOUDFLARE_API_TOKEN`: the token from step 1.
- `CLOUDFLARE_ACCOUNT_ID`: in the Cloudflare dashboard, **Workers & Pages**, on
  the right side of the page.

Nothing else is needed. The signing secret for access tokens is generated on the
first deploy and stored as a Worker secret; it never enters the repository.

### 3. Run the workflow

`.github/workflows/cloudflare.yml` runs on any push to `main` that touches
`cloudflare/`, or by hand from the **Actions** tab (**Cloudflare API > Run
workflow**). It installs the packages, typechecks, runs the tests, finds or
creates the D1 database, applies the migrations, deploys the Worker, and makes
sure the signing secret exists.

The Worker's address is printed at the end of the deploy step.

To rotate the signing secret later (this signs everyone out), set an
`AUTH_SECRET` repository secret with 32 or more random characters, or delete the
secret on the Worker and run the workflow again.

## Run it on your machine

```bash
cd cloudflare
npm ci
cp .dev.vars.example .dev.vars     # then put a long random AUTH_SECRET in it
npm run migrate:local             # applies migrations to the local D1
npm run dev                       # http://127.0.0.1:8787
npm test                          # the tests below
npm run typecheck
```

`npm run d1:ensure` and `npm run deploy` work locally too, if `CLOUDFLARE_API_TOKEN`
and `CLOUDFLARE_ACCOUNT_ID` are in the environment.

## Tests

`npm test` runs 29 tests inside the real Workers runtime (workerd) against a real
local D1 database built from `migrations/0001_init.sql`:

- **Accounts:** register returns usable tokens; a second account on the same
  email is refused, including with different capitalisation; short passwords and
  malformed emails are refused; the password is never stored or echoed back and
  the stored value is a PBKDF2 string.
- **Sign-in:** the right password works; a wrong password and an unknown email
  fail identically, so the API does not reveal which accounts exist.
- **Tokens:** a missing token, an expired token, a token signed with another
  secret, a tampered token, and a refresh token used as an access token are all
  refused. Refresh rotates the pair and the old refresh token stops working.
  Logout ends the session. Only a SHA-256 hash of the refresh token is stored.
- **Isolation:** user B cannot read, patch or delete user A's task (all `404`),
  B's list never contains A's rows, and the same task id in two accounts stays
  two separate rows.
- **Sync:** pull by cursor returns only what changed; pull by `since` works and
  rejects a bad timestamp; `hasMore` pages; a delete comes back as a tombstone;
  an older write is refused with the server's copy; a bad status is refused; a
  batch applies the good items and reports the bad ones.

## Security notes

- Passwords are hashed with **PBKDF2-SHA256, 100,000 iterations, 16-byte random
  salt per user**, stored as `pbkdf2-sha256$iterations$salt$hash`. The iteration
  count travels with the hash, so it can be raised later without locking anyone
  out. The password itself is never stored, logged, or returned.
- **A hash costs about 15 ms of CPU** (measured in workerd here). The Workers
  free plan allows 10 ms of CPU per request, so sign-in and registration need the
  **Workers Paid plan ($5/month)**. If you must stay on the free plan, lower
  `PBKDF2_ITERATIONS` in `wrangler.toml` to about 25,000 (roughly 4 ms), which is
  weaker; upgrading is the better answer.
- Access tokens are HS256-signed with `AUTH_SECRET`, last 15 minutes, and carry
  only the user id. Refresh tokens are 256 random bits, stored as SHA-256 hashes,
  last 30 days, and are rotated on every refresh.
- **Isolation is in the queries, not the handlers.** Every task statement filters
  on `user_id = ?`, and the primary key is `(user_id, id)`, so a guessed or
  borrowed id finds nothing. The user id comes from the verified token, never
  from the request body.
- Not included, and worth adding before this faces the open internet: login rate
  limiting, email verification, password reset, and a check that a refresh token
  was not replayed after rotation (today a replay is simply refused).
- `CORS_ORIGINS` is `*` because the Windows app is not a browser and uses a
  bearer token, not a cookie. Tighten it if a web build ever calls the API.

## Add to the main README

```md
## Cloud (optional)

`cloudflare/` holds the API that syncs tasks between devices: a Cloudflare
Worker with D1, email and password accounts, and one private task list per
account. The app still works offline; the cloud is a sync target. See
[cloudflare/README.md](cloudflare/README.md) for the endpoints and how to deploy
it.
```
