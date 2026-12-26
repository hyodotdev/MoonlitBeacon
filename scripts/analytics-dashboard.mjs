#!/usr/bin/env node
// Reads the collected events through the owner's own Convex sign-in and writes the stats page.
//
//   pnpm analytics:dashboard                 the live server
//   pnpm analytics:dashboard --local         the server running on this machine
//   pnpm analytics:dashboard --file x.jsonl  events saved before
//
// The page and the events land in `builds/analytics/` (not in git). `pnpm analytics:report --file
// builds/analytics/events.jsonl` goes deeper into one version.
import { spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { parseEventText } from './analyze-game-analytics.mjs';
import { buildDashboard, renderPage } from './lib/analytics-dashboard.mjs';
import { LIVE_SERVER } from './lib/analytics-server.mjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2).filter((arg) => arg !== '--');
const PAGE_SIZE = 2000;

function readPage(cursor) {
  const request = JSON.stringify({ since: 0, paginationOpts: { numItems: PAGE_SIZE, cursor } });
  const result = spawnSync('pnpm', ['-s', 'exec', 'convex', 'run',
    ...(args.includes('--local') ? [] : ['--deployment', LIVE_SERVER]), 'events:page', request], {
    cwd: join(root, 'services/analytics'), encoding: 'utf8', maxBuffer: 256 * 1024 * 1024,
  });
  if (result.status !== 0) {
    throw new Error(`The server could not be read.\n${result.stderr || result.error?.message}`);
  }
  return JSON.parse(result.stdout);
}

function readServer() {
  const events = [];
  let cursor = null;
  for (;;) {
    const page = readPage(cursor);
    events.push(...page.events);
    if (page.done) return events.map((event) => JSON.stringify(event)).join('\n');
    cursor = page.cursor;
  }
}

try {
  const fileAt = args.indexOf('--file');
  if (fileAt >= 0 && !args[fileAt + 1]) throw new Error('--file needs a path.');
  const text = fileAt >= 0 ? readFileSync(resolve(args[fileAt + 1]), 'utf8') : readServer();
  const out = join(root, 'builds/analytics');
  mkdirSync(out, { recursive: true });
  if (fileAt < 0) writeFileSync(join(out, 'events.jsonl'), `${text}\n`);
  const readAt = new Date().toISOString();
  const page = renderPage(buildDashboard(parseEventText(text), {
    today: readAt.slice(0, 10),
    readAt,
    state: JSON.parse(readFileSync(join(root, 'notes/growth/state.json'), 'utf8')),
  }), readFileSync(join(root, 'scripts/lib/analytics-dashboard.html'), 'utf8'));
  writeFileSync(join(out, 'index.html'), page);
  console.log(join(out, 'index.html'));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
