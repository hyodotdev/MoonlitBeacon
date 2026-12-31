import assert from 'node:assert/strict';
import { chmodSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';

import { buildGodotArguments, isNoise, isolatedEnvironment, parseGodotRun } from './godot-run.mjs';
import { GODOT_VERSION, resolveGodot } from '../godot.mjs';

test('wrapper options come first and everything else is for Godot', () => {
  const parsed = parseGodotRun(['--timeout', '150', 'res://tools/play_bot.tscn', '--', 'tag=x', 'runs=3']);
  assert.equal(parsed.options.timeoutSeconds, 150);
  assert.deepEqual(parsed.godotArguments, ['res://tools/play_bot.tscn', '--', 'tag=x', 'runs=3']);
  assert.deepEqual(parseGodotRun(['--script', 'res://tests/t.gd']).godotArguments, ['--script', 'res://tests/t.gd']);
  assert.equal(parseGodotRun([]).options.timeoutSeconds, 900);
  assert.throws(() => parseGodotRun(['--timeout', 'soon']), /seconds/);
  assert.throws(() => parseGodotRun(['--timeout', '0']), /seconds/);
});

test('runs are headless against apps/game unless windowed, and import is the editor quit', () => {
  const game = '/repo/apps/game';
  assert.deepEqual(buildGodotArguments(parseGodotRun(['--script', 'res://t.gd']), game),
    ['--headless', '--path', game, '--script', 'res://t.gd']);
  assert.deepEqual(buildGodotArguments(parseGodotRun(['--windowed', 'res://tools/shot_ui.tscn']), game),
    ['--path', game, 'res://tools/shot_ui.tscn']);
  const imported = parseGodotRun(['--import']);
  assert.deepEqual(buildGodotArguments(imported, game), ['--headless', '--path', game, '--editor', '--quit']);
  assert.equal(imported.options.realHome, true);
});

test('a run sees a throwaway user directory and none of the developer\'s secrets', () => {
  const source = { PATH: '/bin', HOME: '/real/home', LANG: 'C', GH_TOKEN: 'x', MOONLIT_KEYSTORE_PASSWORD: 'x', IAPKIT_API_KEY: 'x' };
  const environment = isolatedEnvironment(source, '/tmp/throwaway');
  assert.equal(environment.HOME, '/tmp/throwaway');
  assert.equal(environment.MOONLIT_VAULT_TEST_ROOT, '/tmp/throwaway');
  assert.ok(environment.XDG_DATA_HOME.startsWith('/tmp/throwaway'));
  assert.ok(environment.APPDATA.startsWith('/tmp/throwaway'));
  assert.equal(environment.PATH, '/bin');
  assert.ok(!('GH_TOKEN' in environment) && !('MOONLIT_KEYSTORE_PASSWORD' in environment) && !('IAPKIT_API_KEY' in environment));
  // The import is the one run that uses the real HOME, and it still carries no vault switch.
  const real = isolatedEnvironment(source, '/tmp/throwaway', { realHome: true });
  assert.equal(real.HOME, '/real/home');
  assert.ok(!('MOONLIT_VAULT_TEST_ROOT' in real));
});

test('only the known engine noise is filtered', () => {
  assert.ok(isNoise('[GodotIap] Initializing native plugin...'));
  assert.ok(isNoise('   GDScript backtrace (most recent call first):'));
  assert.ok(!isNoise('ERROR: Failed to load resource'));
  assert.ok(!isNoise('bullet-field test passed — 46 case(s)'));
});

test('only the pinned engine is used, whatever else is installed', { skip: process.platform === 'win32' }, () => {
  const root = mkdtempSync(join(tmpdir(), 'moonlit-godot-version-'));
  const engine = (folder, version) => {
    mkdirSync(join(root, folder), { recursive: true });
    const file = join(root, folder, 'Godot');
    writeFileSync(file, `#!/bin/sh\necho ${version}\n`);
    chmodSync(file, 0o755);
    return file;
  };
  try {
    const old = engine('old', '4.7.2.stable.official.ed1daf0bf');
    const patch = engine('patch', `${GODOT_VERSION}.1.stable.official.0`);
    const right = engine('right', `${GODOT_VERSION}.stable.official.6b1d9928d`);
    const folders = ['old', 'patch', 'right'].map((name) => join(root, name));
    const env = { GODOT_BIN: '' };
    assert.equal(resolveGodot({ env: { GODOT_BIN: right }, folders }).bin, right);
    // A GODOT_BIN of another version is an error, so that nobody works with an engine they did not mean.
    const refused = resolveGodot({ env: { GODOT_BIN: old }, folders });
    assert.equal(refused.bin, null);
    assert.match(refused.tried.join(), /4\.7\.2\.stable/);
    const found = resolveGodot({ env, folders });
    // A CI machine has the pinned engine on PATH, which comes first.
    assert.ok([right, 'godot', 'godot4'].includes(found.bin), found.bin);
    if (found.bin === right) assert.ok(found.tried.some((line) => line.startsWith(old)) && found.tried.some((line) => line.startsWith(patch)));
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
