import { applyD1Migrations, env } from 'cloudflare:test';

// Each test file starts from the real schema, applied by the same migration
// file `wrangler d1 migrations apply` uses.
await applyD1Migrations(env.DB, env.TEST_MIGRATIONS);
