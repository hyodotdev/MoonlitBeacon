#!/usr/bin/env node
// Makes an update for a store build and uploads it with the Codemagic Patch CLI.
// Run it from the Godot project's folder. See docs/setup.md in the repository.
import { spawnSync } from 'node:child_process';
import { generateKeyPairSync } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

const GODOT = process.env.GODOT ?? 'godot';
const CMPATCH = process.env.CMPATCH ?? 'cmpatch';
const OUT = '.code_push'; // Godot skips folders that start with a dot.
const USAGE = `Usage, from the Godot project's folder:

  release.mjs keys <private-key.pem>        Make a signing key and print its public half
  release.mjs base <preset>                 Keep the pack of a store build to compare updates with
  release.mjs publish <preset> [flags]      Upload what changed since that store build

Flags of publish go to \`cmpatch release create\`, for example:
  --app my-game-ios --deployment Staging --private-key-path ../key.pem

GODOT and CMPATCH name the two programs when they are not on PATH as godot and cmpatch.`;

const fail = (message) => {
  console.error(message);
  process.exit(1);
};

function run(command, args, options) {
  const result = spawnSync(command, args, { encoding: 'utf8', maxBuffer: 1 << 28, ...options });
  if (result.error) fail(`Could not run ${command}: ${result.error.message}`);
  return result;
}

function godot(args, pack) {
  const { status, stdout, stderr } = run(GODOT, ['--headless', '--path', '.', ...args]);
  const log = stdout + stderr;
  // Godot exits with 0 even when a script does not compile. plugin.gd makes it print the error.
  const broken = pack && (!fs.existsSync(pack) || /SCRIPT ERROR|Failed to load script/.test(log));
  if (status !== 0 || broken) fail(`${log}\nGodot could not run ${args[0]}. Nothing was uploaded.`);
}

const engineVersion = () => run(GODOT, ['--version']).stdout.trim();

/** The version updates are matched with, which the addon reads from the same setting. */
function gameVersion() {
  if (!fs.existsSync('project.godot')) fail('There is no project.godot here. Run this from the Godot project.');
  const version = fs.readFileSync('project.godot', 'utf8').match(/^config\/version="(.+)"$/m)?.[1];
  if (!version) fail('Set application/config/version in the project settings first.');
  return version;
}

function exportPack(args, pack) {
  fs.mkdirSync(path.dirname(pack), { recursive: true });
  fs.rmSync(pack, { force: true });
  godot(['--import']);
  godot(args, pack);
}

const commands = {
  keys(file) {
    if (!file) fail(USAGE);
    if (fs.existsSync(file)) fail(`${file} exists. Released games only take updates signed with their own key.`);
    const { privateKey, publicKey } = generateKeyPairSync('rsa', {
      modulusLength: 2048,
      privateKeyEncoding: { format: 'pem', type: 'pkcs8' },
      publicKeyEncoding: { format: 'pem', type: 'spki' },
    });
    fs.writeFileSync(file, privateKey, { flag: 'wx', mode: 0o600 }); // Never replaces a key.
    console.log(`Private key: ${file}. Keep it out of the project and out of git.\n`);
    console.log(`Put this under [code_push] in project.godot:\n\npublic_key="${publicKey.trim()}"`);
  },

  base(preset) {
    if (!preset) fail(USAGE);
    const folder = path.join(OUT, preset, gameVersion());
    exportPack(['--export-pack', preset, path.join(folder, 'base.pck')], path.join(folder, 'base.pck'));
    fs.writeFileSync(path.join(folder, 'base.json'), `${JSON.stringify({ godot: engineVersion() })}\n`);
    console.log(`Kept ${folder}. Store it with this build: every update for ${gameVersion()} needs it.`);
  },

  publish(preset, ...flags) {
    if (!preset || preset.startsWith('--')) fail(USAGE);
    const version = gameVersion();
    const folder = path.join(OUT, preset, version);
    const base = path.join(folder, 'base.pck');
    if (!fs.existsSync(base)) fail(`${base} is missing. Run \`base ${preset}\` on the code of store build ${version}.`);
    const built = JSON.parse(fs.readFileSync(path.join(folder, 'base.json'), 'utf8')).godot;
    const engine = engineVersion();
    if (engine !== built) fail(`Store build ${version} was made with Godot ${built}, and this is ${engine}.`);

    const payload = path.join(folder, 'payload');
    fs.rmSync(payload, { force: true, recursive: true });
    const pack = path.join(payload, 'game.pck');
    exportPack(['--export-patch', preset, pack, '--patches', base], pack);
    console.log(`Update for ${version}: ${Math.ceil(fs.statSync(pack).size / 1024)} KB`);

    const { status } = run(CMPATCH, ['release', 'create', '--bundle-path', payload,
      '--target-binary-version', version, '--fingerprint', `godot-${engine}`, ...flags], { stdio: 'inherit' });
    process.exitCode = status ?? 1;
  },
};

const [name, ...args] = process.argv.slice(2);
if (!Object.hasOwn(commands, name ?? '')) fail(USAGE);
commands[name](...args);
