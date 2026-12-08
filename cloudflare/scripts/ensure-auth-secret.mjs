#!/usr/bin/env node
// Makes sure the Worker has an AUTH_SECRET, which signs access tokens.
//
// - If AUTH_SECRET is in the environment, it is stored as the Worker secret
//   (use this to rotate it on purpose; everyone signs in again afterwards).
// - Otherwise, if the Worker has no AUTH_SECRET yet, a random one is generated
//   here and stored. It never touches the repository or the logs.
//
// Run this after the first deploy, so the Worker exists.
import { randomBytes } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const npx = process.platform === 'win32' ? 'npx.cmd' : 'npx';

function wrangler(args, input) {
  return spawnSync(npx, ['wrangler', ...args], {
    cwd: root,
    encoding: 'utf8',
    input,
    env: process.env,
  });
}

function put(value) {
  const result = wrangler(['secret', 'put', 'AUTH_SECRET'], value);
  if (result.status !== 0) {
    console.error(result.stdout ?? '');
    console.error(result.stderr ?? '');
    console.error('ensure-auth-secret: could not store AUTH_SECRET.');
    process.exit(1);
  }
  console.log('Stored a new AUTH_SECRET on the Worker.');
}

const provided = (process.env.AUTH_SECRET ?? '').trim();
if (provided) {
  if (provided.length < 32) {
    console.error('ensure-auth-secret: AUTH_SECRET must be at least 32 characters.');
    process.exit(1);
  }
  put(provided);
  process.exit(0);
}

const listed = wrangler(['secret', 'list']);
const output = `${listed.stdout ?? ''}\n${listed.stderr ?? ''}`;
if (listed.status === 0 && output.includes('AUTH_SECRET')) {
  console.log('AUTH_SECRET is already set; leaving it alone.');
  process.exit(0);
}

put(randomBytes(48).toString('base64'));
