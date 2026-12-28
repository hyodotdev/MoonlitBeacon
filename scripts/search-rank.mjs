#!/usr/bin/env node

// Where the game stands for search words in Apple's public search API.
//
//     pnpm growth:rank            print
//     pnpm growth:rank --save     also keep the read in notes/growth/search-rank.json
//
// The API is not the App Store app: order and length differ, so compare reads only with each
// other. "-" means not in the results that came back, "?" means the read failed.

import { readFileSync, writeFileSync } from 'node:fs';

const file = new URL('../notes/growth/search-rank.json', import.meta.url);
const store = JSON.parse(readFileSync(file, 'utf8'));
const queue = Object.entries(store.words)
  .flatMap(([country, words]) => words.map((word) => ({ country, word })));
const ranks = Object.fromEntries(Object.keys(store.words).map((country) => [country, {}]));

async function read({ country, word }) {
  const query = new URLSearchParams({ term: word, country, entity: 'software', limit: '200' });
  try {
    const response = await fetch(`https://itunes.apple.com/search?${query}`,
      { signal: AbortSignal.timeout(20_000) });
    if (!response.ok) return { failed: true };
    const { results } = await response.json();
    const index = results.findIndex((app) => app.trackId === store.appId);
    return { rank: index < 0 ? null : index + 1, of: results.length };
  } catch {
    return { failed: true };
  }
}

await Promise.all(Array.from({ length: 4 }, async () => {
  for (let item = queue.shift(); item; item = queue.shift()) {
    ranks[item.country][item.word] = await read(item);
  }
}));

for (const [country, words] of Object.entries(store.words)) {
  for (const word of words) {
    const { rank, of, failed } = ranks[country][word];
    console.log(`${country}  ${failed ? '?' : (rank ?? '-')} of ${of ?? '?'}  ${word}`);
  }
}
const failures = Object.values(ranks).flatMap((words) => Object.values(words)).filter((read) => read.failed).length;
if (process.argv.includes('--save') && failures > 0) {
  console.error(`Not saved: ${failures} searches failed. Try again.`);
  process.exitCode = 1;
} else if (process.argv.includes('--save')) {
  const date = new Date().toLocaleDateString('sv-SE', { timeZone: 'Asia/Seoul' });
  store.reads = [...store.reads.filter((entry) => entry.date !== date), { date, ranks }];
  writeFileSync(file, `${JSON.stringify(store, null, 1)}\n`);
}
