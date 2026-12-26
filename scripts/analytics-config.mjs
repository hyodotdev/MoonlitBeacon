#!/usr/bin/env node
// Writes the analytics settings of a release build from the live server, without showing the key.
//
//   pnpm analytics:config            apps/game/firebase.cfg (not in git) for the next export
//   pnpm analytics:config --new-key  first gives the server one more key, which that build will carry
//
// The server keeps the older keys, so the games already out there go on. A key that leaked is taken off
// the list in INGEST_KEYS on the Convex dashboard; the versions that carry it are not counted any more.
import { randomBytes } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

import { INGEST_URL, LIVE_SERVER } from './lib/analytics-server.mjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KEY = /^[A-Za-z0-9_-]{32,64}$/u;

function convex(args, input) {
  const result = spawnSync('pnpm', ['-s', 'exec', 'convex', 'env', ...args, '--deployment', LIVE_SERVER], {
    cwd: join(root, 'services/analytics'), encoding: 'utf8', input,
  });
  return { ok: result.status === 0, text: result.stdout ?? '' };
}

/** The file with its [analytics] part set; every other part stays as it is. */
export function withAnalytics(text, key) {
  if (!KEY.test(key)) throw new Error('The server has no usable key. Make one with --new-key.');
  const others = text.split(/^(?=\[)/mu).filter((part) => !part.startsWith('[analytics]')).join('').trim();
  const own = `[analytics]\nenabled=true\ningestion_hardened=true\ningest_url="${INGEST_URL}"\ningest_key="${key}"\n`;
  return others ? `${others}\n\n${own}` : own;
}

function main() {
  const names = convex(['list', '--names-only']);
  if (!names.ok) throw new Error('The server could not be read. Is this Mac signed in to Convex?');
  let keys = names.text.split(/\s+/u).includes('INGEST_KEYS')
    ? convex(['get', 'INGEST_KEYS']).text.split(/\s+/u).filter(Boolean) : [];
  if (process.argv.includes('--new-key')) {
    keys = [...keys, randomBytes(32).toString('base64url')];
    // By standard input, so that the key is in no process list and no shell history.
    if (!convex(['set', 'INGEST_KEYS'], keys.join(' ')).ok) throw new Error('The key could not be saved.');
  }
  const path = join(root, 'apps/game/firebase.cfg');
  let before = '';
  try {
    before = readFileSync(path, 'utf8');
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
  writeFileSync(path, withAnalytics(before, keys.at(-1) ?? ''), { mode: 0o600 });
  console.log(`${path}: the newest of ${keys.length} key(s)`);
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  try {
    main();
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
