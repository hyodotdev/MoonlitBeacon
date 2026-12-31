#!/usr/bin/env node
// Builds and updates a test app that takes updates from a Codemagic Patch server. See README.md.
// Everything test-only goes into builds/ota/stage, a copy of the Godot project.
import { execFileSync, spawnSync } from 'node:child_process';
import { createPublicKey, generateKeyPairSync } from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { reportGodotNotFound, resolveGodot, runEnvironment } from '../godot.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const GAME = path.join(ROOT, 'apps/game');
const OUT = path.join(ROOT, 'builds/ota');
const STAGE = path.join(OUT, 'stage');
const KEY = path.join(OUT, 'signing-key.pem');
const PORT = Number(process.env.OTA_PORT ?? 4390);
const GODOT = resolveGodot().bin;
const PATCH_DIR = process.env.CODEMAGIC_PATCH_DIR;
// Written by `server up`: the deployment key of each platform.
const SERVER = path.join(OUT, 'patch-server.json');
const SERVER_URL = 'http://localhost:3000';
// The well-known token of codemagic-patch's evaluation stack, which only listens on this Mac.
const SERVER_TOKEN = 'cm_pat_local-dev-token-change-me-00000001';
const RELEASE_FILES = 'http://localhost:9100/codemagic-patch';
const DEPLOYMENT = 'Staging';
const STORE_ID = 'com.crossplatformkorea.moonlitbeacon';
const TEST_ID = `${STORE_ID}.otatest`;
const UNSTAGED = ['.godot', 'android', 'tests', 'tools', 'docs', 'firebase.cfg', 'iapkit.cfg', 'iapkit_publishable.cfg',
  'addons/moonlit-identity/bin'];

const PLATFORMS = {
  ios: {
    preset: 'OTA Test iOS',
    source: 'iOS',
    app: path.join(OUT, 'ios/MoonlitBeaconOta.app'),
    // This Mac's Bonjour name survives a new IP address, which the app could not follow.
    url: () => `http://${process.env.OTA_HOST
      ?? `${execFileSync('scutil', ['--get', 'LocalHostName'], { encoding: 'utf8' }).trim()}.local`}:${PORT}`,
    edits: [
      ['plugins/GodotIap=true', 'plugins/GodotIap=false'],
      ['plugins/MoonlitIdentity=true', 'plugins/MoonlitIdentity=false'],
      ['custom_features="iap_store"', 'custom_features="direct_distribution,ota_test"'],
      [`application/bundle_identifier="${STORE_ID}"`, `application/bundle_identifier="${TEST_ID}"`],
    ],
    build: buildIos,
    install: installIos,
  },
  android: {
    preset: 'OTA Test Android',
    source: 'Android',
    app: path.join(OUT, 'android/MoonlitBeaconOta.apk'),
    // `adb reverse` carries this to the Mac, on an emulator and on a phone.
    url: () => `http://127.0.0.1:${PORT}`,
    edits: [
      ['gradle_build/use_gradle_build=true', 'gradle_build/use_gradle_build=false'],
      ['gradle_build/min_sdk="24"', 'gradle_build/min_sdk=""'],
      ['custom_features="direct_distribution"', 'custom_features="direct_distribution,ota_test"'],
      [`package/unique_name="${STORE_ID}"`, `package/unique_name="${TEST_ID}"`],
      ['package/name="Moonlit Beacon"', 'package/name="Moonlit OTA"'],
    ],
    build: buildAndroid,
    install: installAndroid,
  },
};

// Leaves the update settings empty, as they are in the store app.
const NO_KEYS = 'no-keys';
// Differences to try on purpose. They touch the staged copy only.
const VARIANTS = {
  'attack-crash': ['scripts/actors/player.gd', '\t_attack_cooldown = attack_cooldown_time\n',
    '\t_attack_cooldown = attack_cooldown_time\n\tOS.crash("OTA test: crash on attack")\n'],
  'start-crash': ['scripts/ui/production_entry.gd', 'func _ready() -> void:\n',
    'func _ready() -> void:\n\tOS.crash("OTA test: crash at start")\n'],
  'new-text': ['localization/moonlit.csv', 'TAP_TO_START,화면을 탭하여 시작,Tap to start,',
    'TAP_TO_START,코드 푸시로 바뀐 문구,Updated over the air,'],
};

const fail = message => { console.error(message); process.exit(1); };
const read = file => fs.readFileSync(file, 'utf8');
const adb = (...args) => execFileSync(process.execPath, [path.join(ROOT, 'scripts/android.mjs'), 'adb', ...args], { stdio: 'inherit' });

function replaceOnce(text, from, to) {
  const parts = text.split(from);
  if (parts.length !== 2) fail(`Expected exactly one place for the test setting: ${from}`);
  return parts.join(to);
}

/** Runs a slow tool with its output in a log file. */
function logged(step, name, command, args, isFailure = () => false, env = process.env) {
  console.log(`· ${step}`);
  const started = Date.now();
  const log = path.join(OUT, `${name}.log`);
  const file = fs.openSync(log, 'w');
  const result = spawnSync(command, args, { env, stdio: ['ignore', file, file] });
  fs.closeSync(file);
  if (result.status !== 0 || isFailure(read(log))) fail(`${step} failed (${result.status}). Log: ${log}`);
  console.log(`  ${((Date.now() - started) / 1000).toFixed(0)} s`);
}

function godot(step, name, args) {
  // Godot exits with 0 even when a script does not compile.
  const all = ['--headless', '--path', STAGE, ...args];
  logged(step, name, GODOT, all,
    log => /SCRIPT ERROR|Failed to load script|Project export for preset .* failed/.test(log), runEnvironment(all));
}

const appName = id => `moonlit-ota-${id}`;

function deploymentKeys() {
  if (!fs.existsSync(SERVER)) fail('Run server up first');
  return JSON.parse(read(SERVER));
}

/** A file in the clone of codemagic-patch, which has the server and its CLI. */
function patchFile(name) {
  const found = PATCH_DIR && path.resolve(PATCH_DIR, name);
  if (!found || !fs.existsSync(found)) fail(`Set CODEMAGIC_PATCH_DIR to a clone of codemagic-patch with its dependencies installed (no ${name})`);
  return found;
}

/** Runs Codemagic Patch's own CLI against the local server and returns what it prints as JSON. */
function cmpatch(...args) {
  const result = spawnSync(patchFile('node_modules/.bin/tsx'),
    [patchFile('cli/src/bin/cmpatch.ts'), ...args, '--format', 'json'], {
      cwd: OUT,
      encoding: 'utf8',
      env: { ...process.env, CODEMAGIC_PATCH_HOME: path.join(OUT, 'cmpatch-home'),
        CODEMAGIC_PATCH_SERVER_URL: SERVER_URL, CODEMAGIC_PATCH_TOKEN: SERVER_TOKEN },
    });
  if (result.status !== 0) fail(`cmpatch ${args.slice(0, 2).join(' ')} failed:\n${result.stdout}${result.stderr}`);
  return JSON.parse(result.stdout);
}

function compose(...args) {
  execFileSync('docker', ['compose', '-p', 'codemagic-patch-local-eval',
    '-f', patchFile('docker-compose.dev.yml'), '-f', path.join(HERE, 'patch-server.yml'), ...args],
  { stdio: 'inherit', env: { ...process.env, OTA_PUBLIC_BASE_URL: PLATFORMS.ios.url() } });
}

function privateKey() {
  if (!fs.existsSync(KEY)) {
    const { privateKey: pem } = generateKeyPairSync('rsa', {
      modulusLength: 2048,
      privateKeyEncoding: { format: 'pem', type: 'pkcs8' },
      publicKeyEncoding: { format: 'pem', type: 'spki' },
    });
    fs.writeFileSync(KEY, pem, { mode: 0o600 });
  }
  return read(KEY);
}

/** Copies the project, adds the test-only settings and imports it. Returns the game version. */
function stage(variants) {
  const known = [NO_KEYS, ...Object.keys(VARIANTS)];
  for (const name of variants) if (!known.includes(name)) fail(`Unknown variant "${name}". Use: ${known.join(', ')}`);
  const keys = variants.includes(NO_KEYS) ? null : deploymentKeys();
  fs.mkdirSync(STAGE, { recursive: true });
  execFileSync('rsync', ['-a', '--delete', ...UNSTAGED.map(name => `--exclude=/${name}`),
    '--exclude=/localization/*.translation', `${GAME}/`, `${STAGE}/`]);
  fs.copyFileSync(path.join(HERE, 'ota_status.gd'), path.join(STAGE, 'ota_status.gd'));
  for (const name of variants.filter(name => name !== NO_KEYS)) {
    const [file, from, to] = VARIANTS[name];
    fs.writeFileSync(path.join(STAGE, file), replaceOnce(read(path.join(STAGE, file)), from, to));
  }

  const { ios, android } = PLATFORMS;
  const publicKey = createPublicKey(privateKey()).export({ format: 'pem', type: 'spki' });
  const settings = path.join(STAGE, 'project.godot');
  let project = read(settings).replace(/config\/name_localized=\{[^}]*\}\n/, '');
  project = replaceOnce(project, 'config/name="Moonlit Beacon"', 'config/name="Moonlit OTA"');
  if (keys) {
    project = replaceOnce(project, 'deployment_key.ios=""', `deployment_key.ios="${keys.ios}"`);
    project = replaceOnce(project, 'deployment_key.android=""', `deployment_key.android="${keys.android}"`);
    project = replaceOnce(project, 'download_base_url=""',
      `download_base_url=""\ndownload_base_url.ios="${ios.url()}"\ndownload_base_url.android="${android.url()}"`);
    project = replaceOnce(project, 'public_key=""', `public_key="${publicKey}"`);
  }
  project = replaceOnce(project, '\n[code_push]\n',
    'OtaStatus="*res://ota_status.gd"\n\n[debug]\n\nfile_logging/enable_file_logging=true\n\n[code_push]\n');
  // No native purchase or sign-in: the test app cannot reach a store or an account.
  project = project.replace(/^enabled=PackedStringArray\("res:\/\/addons\/code_push.*$/m,
    'enabled=PackedStringArray("res://addons/code_push/plugin.cfg")');
  fs.writeFileSync(settings, project);

  const presets = read(path.join(GAME, 'export_presets.cfg')).split(/(?=^\[preset\.\d+\]$)/m);
  fs.writeFileSync(path.join(STAGE, 'export_presets.cfg'), Object.values(PLATFORMS).map((platform, index) => {
    const found = presets.find(part => part.includes(`\nname="${platform.source}"\n`));
    if (!found) fail(`export_presets.cfg has no "${platform.source}" preset`);
    return [[`name="${platform.source}"`, `name="${platform.preset}"`], ...platform.edits]
      .reduce((text, [from, to]) => replaceOnce(text, from, to), found.replace(/^\[preset\.\d+/gm, `[preset.${index}`));
  }).join('\n'));

  godot('Import resources', 'import', ['--import']);
  return project.match(/^config\/version="(.+)"$/m)[1];
}

function buildIos({ preset, app }, basePack) {
  const xcode = path.join(OUT, 'ios/xcode');
  fs.rmSync(xcode, { force: true, recursive: true });
  fs.mkdirSync(xcode, { recursive: true });
  godot('Export for iOS', 'export-ios', ['--export-debug', preset, path.join(xcode, 'MoonlitBeaconOta.xcodeproj')]);
  fs.copyFileSync(path.join(xcode, 'MoonlitBeaconOta.pck'), basePack);
  const plist = path.join(xcode, 'MoonlitBeaconOta/MoonlitBeaconOta-Info.plist');
  execFileSync('plutil', ['-replace', 'NSLocalNetworkUsageDescription', '-string',
    'Gets test updates from the Mac on this network.', plist]);
  const derived = path.join(OUT, 'ios/derived');
  logged('Build and sign with Xcode', 'xcodebuild', 'xcodebuild', [
    '-project', path.join(xcode, 'MoonlitBeaconOta.xcodeproj'), '-scheme', 'MoonlitBeaconOta', '-configuration', 'Debug',
    '-destination', 'generic/platform=iOS', '-derivedDataPath', derived, 'build']);
  fs.rmSync(app, { force: true, recursive: true });
  fs.cpSync(path.join(derived, 'Build/Products/Debug-iphoneos/MoonlitBeaconOta.app'), app,
    { recursive: true, verbatimSymlinks: true });
}

function buildAndroid({ preset, app }, basePack) {
  fs.mkdirSync(path.dirname(app), { recursive: true });
  // An APK holds loose files, so the pack to compare updates with is exported on its own.
  godot('Export the Android base pack', 'export-android-pack', ['--export-pack', preset, basePack]);
  godot('Export for Android', 'export-android', ['--export-debug', preset, app]);
}

function installIos({ app }, name) {
  const list = path.join(OUT, 'devices.json');
  execFileSync('xcrun', ['devicectl', 'list', 'devices', '--json-output', list], { stdio: 'ignore' });
  const devices = JSON.parse(read(list)).result.devices.filter(({ hardwareProperties, connectionProperties }) =>
    hardwareProperties?.reality !== 'simulated' && connectionProperties?.pairingState === 'paired');
  const device = name ? devices.find(({ deviceProperties }) => deviceProperties.name === name) : devices[0];
  if (!device || (devices.length > 1 && !name)) {
    fail(`Name one paired iPhone: ${devices.map(({ deviceProperties }) => deviceProperties.name).join(', ') || 'none found'}`);
  }
  execFileSync('xcrun', ['devicectl', 'device', 'install', 'app', '--device', device.identifier, app], { stdio: 'inherit' });
}

function installAndroid({ app }) {
  adb('install', '--no-incremental', '-r', app);
  adb('reverse', `tcp:${PORT}`, `tcp:${PORT}`);
}

const file = (id, name) => path.join(OUT, id, name);

function selected(value) {
  if (!PLATFORMS[value]) fail(`Choose a platform: ${Object.keys(PLATFORMS).join(' or ')}`);
  return PLATFORMS[value];
}

/** Passes on published release files, and nothing else of the server. */
async function passOn({ method, url }, response) {
  const { pathname } = new URL(url, RELEASE_FILES);
  const allowed = method === 'GET' && /^\/dep_[0-9a-f]+\/[\w.+/-]+$/.test(pathname) && !pathname.includes('..');
  const answer = allowed ? await fetch(RELEASE_FILES + pathname).catch(() => null) : null;
  const status = answer?.status ?? (allowed ? 502 : 404);
  console.log(`${new Date().toLocaleTimeString()} ${status} ${pathname}`);
  const body = Buffer.from(answer?.ok ? await answer.arrayBuffer() : []);
  response.writeHead(status, { 'Content-Length': body.length }).end(body);
}

/** Starts the evaluation server and gives each platform its own app and deployment key. */
function startServer() {
  fs.mkdirSync(OUT, { recursive: true });
  compose('up', '--build', '--detach', '--wait', 'dashboard');
  compose('up', '--detach', 'seed');
  const keys = {};
  for (const id of Object.keys(PLATFORMS)) {
    const exists = cmpatch('app', 'list').apps.some(({ name }) => name === appName(id));
    if (!exists) cmpatch('app', 'create', '--name', appName(id), '--platform', id, '--require-code-signing');
    keys[id] = cmpatch('deployment', 'list', '--app', appName(id)).deployments
      .find(({ name }) => name === DEPLOYMENT).deployment_key;
  }
  fs.writeFileSync(SERVER, JSON.stringify(keys));
  console.log('Patch server is ready. Dashboard: http://localhost:8080. Build the app again so it has the new key');
}

/** The server takes one change at a time, and refuses the next one until it is done. */
const waitFor = releaseId => cmpatch('release', 'inspect', '--release-id', releaseId, '--wait');

const target = id => ['--app', appName(id), '--deployment', DEPLOYMENT];

function serverPublish(id, notes, payloadDir, binaryVersion) {
  const engine = execFileSync(GODOT, ['--version'], { encoding: 'utf8' }).trim();
  const result = cmpatch('release', 'create', ...target(id), '--bundle-path', payloadDir, '--release-notes', notes,
    '--target-binary-version', binaryVersion, '--fingerprint', `godot-${engine}`, '--private-key-path', KEY,
    '--yes', '--non-interactive');
  waitFor(result.release.id);
  console.log(`Published ${result.release.release_label}`);
}

const commands = {
  server(action) {
    if (action === 'up') return startServer();
    if (action !== 'down') fail('Use: server up, or server down');
    compose('down');
  },
  build(id, ...variants) {
    const platform = selected(id);
    const version = stage(variants);
    fs.mkdirSync(path.join(OUT, id), { recursive: true });
    platform.build(platform, file(id, 'base.pck'));
    fs.writeFileSync(file(id, 'version'), version);
    const source = variants.includes(NO_KEYS) ? 'no updates' : `updates from ${platform.url()}`;
    console.log(`Built ${path.relative(ROOT, platform.app)} (${version}, ${source})`);
  },
  install(id, name) {
    const platform = selected(id);
    if (!fs.existsSync(platform.app)) fail(`Run build ${id} first`);
    platform.install(platform, name);
  },
  publish(id, notes, ...variants) {
    const platform = selected(id);
    if (!notes) fail('Say what the update does, for example: publish ios "fix the crash"');
    if (!fs.existsSync(file(id, 'version'))) fail(`Run build ${id} first`);
    const built = read(file(id, 'version'));
    const version = stage(variants);
    if (version !== built) fail(`The app is ${built}, the code is ${version}. Build again`);
    const payloadDir = file(id, 'payload');
    fs.rmSync(payloadDir, { force: true, recursive: true });
    fs.mkdirSync(payloadDir);
    godot('Export what changed', `export-patch-${id}`,
      ['--export-patch', platform.preset, path.join(payloadDir, 'game.pck'), '--patches', file(id, 'base.pck')]);
    serverPublish(id, notes, payloadDir, version);
  },
  revert(id) {
    selected(id);
    // With no release left to offer, the server tells the app to go back to what it ships with.
    const live = cmpatch('release', 'list', ...target(id)).releases
      .map(({ release }) => release).filter(({ status }) => status === 'published');
    for (const { id: releaseId, release_label: label } of live) {
      cmpatch('release', 'patch', ...target(id), '--label', label, '--status', 'disabled', '--yes');
      waitFor(releaseId);
    }
    console.log(`Turned off: ${live.map(({ release_label: label }) => label).join(', ') || 'nothing was published'}`);
  },
  serve() {
    http.createServer(passOn).listen(PORT, () => console.log(`Serving updates on port ${PORT}. Stop with Ctrl+C`));
  },
};

const [name, ...args] = process.argv.slice(2);
if (!commands[name]) fail(`Usage: node scripts/ota/ota.mjs <${Object.keys(commands).join('|')}> [ios|android] ...`);
if (!GODOT) {
  reportGodotNotFound(resolveGodot());
  process.exit(1);
}
commands[name](...args);
