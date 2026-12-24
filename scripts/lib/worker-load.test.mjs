import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join, resolve } from 'node:path';
import test from 'node:test';

// The title reads arena.tscn on a worker thread. While a worker compiles a script it holds the
// GDScript lock, and a preload of a scene makes the engine hand that scene to a second worker and
// wait for it. If the scene has a script, the second worker waits for the same lock, and the player
// stays on a black screen. One start in eight did that on a busy Mac before 5.0.0.

const GAME = resolve('apps/game');
const read = (path) => readFileSync(join(GAME, path), 'utf8');

const classes = new Map();
for (const entry of readdirSync(join(GAME, 'scripts'), { recursive: true })) {
  if (!entry.endsWith('.gd')) continue;
  const path = `scripts/${entry}`;
  const name = /^class_name (\w+)/mu.exec(read(path))?.[1];
  if (name) classes.set(name, path);
}

function parts(path) {
  return [...read(path).matchAll(/\[ext_resource type="(\w+)"[^\]]*?path="res:\/\/([^"]+)"/gu)]
    .map(([, type, target]) => ({ type, target }));
}

function hasScript(path, above = []) {
  if (!/\.t(?:scn|res)$/u.test(path) || above.includes(path) || !existsSync(join(GAME, path))) {
    return false;
  }
  return parts(path).some(({ type, target }) => (
    type === 'Script' || hasScript(target, [...above, path])
  ));
}

const withoutComments = (source) => source.replace(/^\s*#.*$/gmu, '');
const preloads = (source) => (
  [...withoutComments(source).matchAll(/preload\(\s*"res:\/\/([^"]+)"\s*\)/gu)].map((match) => match[1])
);

function reach(start) {
  const seen = new Set();
  const todo = [start];
  while (todo.length > 0) {
    const path = todo.pop();
    if (seen.has(path) || !existsSync(join(GAME, path))) continue;
    seen.add(path);
    if (path.endsWith('.gd')) {
      const source = read(path);
      todo.push(...preloads(source));
      for (const [word] of withoutComments(source).matchAll(/\b[A-Z]\w+\b/gu)) {
        if (classes.has(word)) todo.push(classes.get(word));
      }
    } else if (/\.t(?:scn|res)$/u.test(path)) {
      todo.push(...parts(path).map(({ target }) => target));
    }
  }
  return seen;
}

test('no script the worker compiles for the arena preloads a scene that has a script', () => {
  // What the title already uses was compiled before the worker started.
  const compiled = reach('scenes/menus/title_menu.tscn');
  const scripts = [...reach('scenes/gameplay/arena.tscn')]
    .filter((path) => path.endsWith('.gd') && !compiled.has(path));
  assert.ok(scripts.includes('scripts/gameplay/arena.gd') && scripts.length > 20);
  const risky = scripts.flatMap((path) => {
    const source = read(path);
    return [
      ...preloads(source).filter((target) => hasScript(target)).map((target) => `${path} -> ${target}`),
      ...(/^static var .*=.*\bload\(/mu.test(withoutComments(source)) ? [`${path} loads in a static var`] : []),
    ];
  });
  assert.deepEqual(risky, [], 'hang these scenes on the .tscn with an @export instead');
});
