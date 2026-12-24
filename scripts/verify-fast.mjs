#!/usr/bin/env node
// Everything `pnpm verify` checks, several checks at a time: about four minutes instead of twenty.
//
//   node scripts/verify-fast.mjs <log folder> [--game | --rest] [--jobs 6]
//
// `--game` runs only the game's regression cases, `--rest` only the other steps. The cases and the
// steps are read from `run_regression_tests.mjs` and `package.json`, so there is no second list to
// keep. One log per check lands in the folder; what failed is printed with its first lines.
import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';

import { godotErrorMessages } from '../apps/game/tools/godot_error_filter.mjs';

const args = process.argv.slice(2);
const out = args.find((arg) => !arg.startsWith('--') && args[args.indexOf(arg) - 1] !== '--jobs');
if (!out) {
  console.error('Usage: node scripts/verify-fast.mjs <log folder> [--game | --rest] [--jobs 6]');
  process.exit(2);
}
const jobs = args.includes('--jobs') ? Number(args[args.indexOf('--jobs') + 1]) : 6;
mkdirSync(out, { recursive: true });

const { scripts } = JSON.parse(readFileSync('package.json', 'utf8'));
const steps = (name) => scripts[name].split('&&').map((step) => step.trim().replace(/^pnpm /, ''));
let failed = 0;

function run({ name, command, words, strict = false }) {
  return new Promise((done) => {
    const began = Date.now();
    let text = '';
    const child = spawn(command, words);
    child.stdout.on('data', (data) => { text += data; });
    child.stderr.on('data', (data) => { text += data; });
    child.on('exit', (code) => {
      writeFileSync(`${out}/${name.replace(/[^a-z0-9]+/gi, '_').slice(-70)}.log`, text);
      // The full run refuses every error the engine prints, what it leaks at exit included.
      const bad = code !== 0 || /SCRIPT ERROR|Parse Error/.test(text)
        || (strict && godotErrorMessages(text).length > 0);
      if (bad) {
        failed += 1;
        console.log(`FAIL ${name} (${Math.round((Date.now() - began) / 1000)} s)`);
        console.log(text.split('\n').filter((line) => /not ok|failed|FAIL|rror/.test(line))
          .slice(0, 12).join('\n'));
      }
      done();
    });
  });
}

async function drain(queue) {
  await Promise.all(Array.from({ length: jobs }, async () => {
    while (queue.length > 0) await run(queue.shift());
  }));
}

function gameCases() {
  const source = readFileSync('apps/game/tools/run_regression_tests.mjs', 'utf8');
  const cases = [...source.matchAll(/^\s*\['([^']+)', \[(.*?)\], (true|false), (true|false)/gm)]
    .map((match) => ({
      name: match[1],
      strict: true,
      command: 'node',
      words: ['scripts/godot-run.mjs', '--timeout', '280',
        ...[...match[2].matchAll(/'([^']+)'/g)].map((word) => word[1])],
    }));
  if (cases.length < 50) throw new Error(`only ${cases.length} regression cases were read`);
  // The long ones first, so that nobody waits for one at the end.
  const long = /production_host|combat_audio|place_memories|hero_weapons|gate_entry|story_structure|journey/;
  return cases.sort((a, b) => long.test(b.words.at(-1)) - long.test(a.words.at(-1)));
}

function otherSteps() {
  const slow = ['docs:build', 'test:play-release-package', 'test:muse', 'test:app-store-release'];
  const all = steps('verify')
    .filter((step) => step !== 'test:game' && step !== 'check:docs')
    .flatMap((step) => (step === 'check:assets' ? steps('check:assets') : [step]));
  return [...slow.filter((step) => all.includes(step)), ...all.filter((step) => !slow.includes(step))]
    .map((step) => ({ name: step, command: 'sh', words: ['-c', scripts[step] ? `pnpm -s ${step}` : step] }));
}

const began = Date.now();
const queue = [
  ...(args.includes('--rest') ? [] : gameCases()),
  ...(args.includes('--game') ? [] : otherSteps()),
];
const total = queue.length;
await drain(queue);
// Reads what `docs:build` wrote.
if (!args.includes('--game')) await run({ name: 'check:docs', command: 'pnpm', words: ['-s', 'check:docs'] });
console.log(`${total} checks, ${failed} failed, ${Math.round((Date.now() - began) / 1000)} s`);
process.exit(failed > 0 ? 1 : 0);
