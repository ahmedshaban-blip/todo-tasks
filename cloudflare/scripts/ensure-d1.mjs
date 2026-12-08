#!/usr/bin/env node
// Finds the D1 database by the name in wrangler.toml, creates it when it is
// missing, and writes its id back into wrangler.toml. Safe to run every time.
//
// Needs CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID in the environment.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const configPath = join(root, 'wrangler.toml');
const npx = process.platform === 'win32' ? 'npx.cmd' : 'npx';

function fail(message) {
  console.error(`ensure-d1: ${message}`);
  process.exit(1);
}

function wrangler(args) {
  return execFileSync(npx, ['wrangler', ...args], {
    cwd: root,
    encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'inherit'],
  });
}

function listDatabases() {
  const raw = wrangler(['d1', 'list', '--json']);
  try {
    return JSON.parse(raw);
  } catch {
    return fail(`could not read the database list. Wrangler printed:\n${raw}`);
  }
}

const config = readFileSync(configPath, 'utf8');
const nameMatch = /database_name\s*=\s*"([^"]+)"/.exec(config);
if (!nameMatch) fail('wrangler.toml has no database_name under [[d1_databases]].');
const databaseName = nameMatch[1];

let database = listDatabases().find((entry) => entry.name === databaseName);

if (!database) {
  console.log(`Creating the D1 database "${databaseName}"...`);
  wrangler(['d1', 'create', databaseName]);
  database = listDatabases().find((entry) => entry.name === databaseName);
  if (!database) fail(`"${databaseName}" still is not listed after creating it.`);
}

const id = database.uuid ?? database.id;
if (!id) fail(`no id came back for "${databaseName}".`);

const updated = config.replace(/(database_id\s*=\s*")[^"]*(")/, `$1${id}$2`);
if (updated === config) {
  console.log(`wrangler.toml already points at "${databaseName}" (${id}).`);
} else {
  writeFileSync(configPath, updated);
  console.log(`wrangler.toml now points at "${databaseName}" (${id}).`);
}
