// Find the project's Godot and forward every argument unchanged.
//
// `GODOT_VERSION` below is the one place that pins the engine. Any other version is refused, a newer
// one included: opening the project with it rewrites scenes and `.import` files, and an export needs
// templates of exactly the same version. `check-hygiene.mjs` holds AGENTS.md, project.godot, CI and
// the documents to this number.
//
// Search order
//   1. GODOT_BIN environment variable (explicit path; a wrong version is an error, not a fallback)
//   2. PATH entries godot / godot4
//   3. Common per-platform install locations. On a Mac `Godot_<version>.app` comes before `Godot.app`,
//      so another project can keep its own version there
//
// If nothing matches, print every place that was searched, what version was there, and exit.

import './lib/load-env.mjs';

import { spawnSync } from 'node:child_process';
import { existsSync, readdirSync } from 'node:fs';
import { homedir, platform } from 'node:os';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

export const GODOT_VERSION = '4.8';

/** What `--version` prints, such as `4.8.stable.official.6b1d9928d`, or '' when it does not run. */
function versionOf(bin, isWin) {
  const byName = !/[\\/]/.test(bin);
  const probe = spawnSync(bin, ['--version'], { encoding: 'utf8', shell: isWin && byName });
  return probe.status === 0 ? probe.stdout.trim().split('\n').at(-1).trim() : '';
}

export const isProjectGodot = (version) => version.startsWith(`${GODOT_VERSION}.stable`);

// Matching binaries in a directory, `_console.exe` first so headless stdout is complete.
function findIn(dir, re) {
  if (!existsSync(dir)) return [];
  let names;
  try {
    names = readdirSync(dir);
  } catch {
    return [];
  }
  return names.filter((n) => re.test(n))
    .sort((a, b) => Number(b.includes('console')) - Number(a.includes('console')))
    .map((n) => join(dir, n));
}

function installFolders(isWin) {
  return isWin
    ? [
        join(homedir(), 'AppData/Local/Microsoft/WinGet/Packages'),
        'C:/Program Files/Godot',
        join(homedir(), 'scoop/apps/godot/current'),
      ]
    : [
        `/Applications/Godot_${GODOT_VERSION}.app/Contents/MacOS`,
        '/Applications/Godot.app/Contents/MacOS',
        '/usr/local/bin',
        '/opt/godot',
        join(homedir(), '.local/bin'),
      ];
}

function findGodot(isWin, tried, env, folders) {
  const accept = (bin, label) => {
    const version = versionOf(bin, isWin);
    tried.push(version ? `${label} (${version})` : label);
    return isProjectGodot(version);
  };

  if (env.GODOT_BIN) {
    return accept(env.GODOT_BIN, `GODOT_BIN=${env.GODOT_BIN}`) ? env.GODOT_BIN : null;
  }

  for (const name of ['godot', 'godot4']) {
    if (accept(name, `PATH ${name}`)) return name;
  }

  const re = isWin ? /^Godot.*\.exe$/i : /^Godot/;
  for (const base of folders) {
    const found = findIn(base, re);
    // winget nests one extra folder per package
    if (existsSync(base)) {
      for (const sub of readdirSync(base)) {
        if (/godot/i.test(sub)) found.push(...findIn(join(base, sub), re));
      }
    }
    if (found.length === 0) tried.push(base);
    for (const bin of found) if (accept(bin, bin)) return bin;
  }
  return null;
}

// Other launchers reuse the same per-platform lookup. Callers can resolve
// the real binary before they overwrite HOME for isolation.
export function resolveGodot({ env = process.env, folders } = {}) {
  const isWin = platform() === 'win32';
  const tried = [];
  return {
    bin: findGodot(isWin, tried, env, folders ?? installFolders(isWin)),
    isWin,
    tried,
  };
}

export function reportGodotNotFound({ isWin, tried }) {
  console.error(`This project needs Godot ${GODOT_VERSION} stable, and no other version. Searched:`);
  for (const t of tried) console.error('  ' + t);
  console.error('');
  console.error(`Install it from https://godotengine.org/download/archive/${GODOT_VERSION}-stable/ and, if it is`);
  console.error('somewhere else, set GODOT_BIN (also in .env) to the full path:');
  console.error(
    isWin
      ? `  set GODOT_BIN=C:\\...\\Godot_v${GODOT_VERSION}-stable_win64_console.exe`
      : `  export GODOT_BIN=/Applications/Godot_${GODOT_VERSION}.app/Contents/MacOS/Godot`,
  );
}

/**
 * The editor stops the adb server when it quits, exports included, and cuts off whatever else is
 * talking to a phone or an emulator. A run without a window never needs a device, so it is given
 * a port where nobody listens. `pnpm game:editor` keeps the real one for one-click deploy.
 */
export function runEnvironment(args) {
  if (!args.includes('--headless')) return process.env;
  return { ...process.env, ANDROID_ADB_SERVER_PORT: '5999' };
}

function main() {
  const search = resolveGodot();
  if (!search.bin) {
    reportGodotNotFound(search);
    process.exitCode = 127;
    return;
  }

  const run = spawnSync(search.bin, process.argv.slice(2), {
    env: runEnvironment(process.argv.slice(2)),
    stdio: 'inherit',
    shell: false,
  });
  process.exitCode = run.status ?? 1;
}

const invokedPath = process.argv[1] ? pathToFileURL(resolve(process.argv[1])).href : '';
if (import.meta.url === invokedPath) {
  main();
}
