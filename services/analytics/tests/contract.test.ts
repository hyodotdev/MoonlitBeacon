// @vitest-environment node
import { readFileSync } from 'node:fs';
import { expect, test } from 'vitest';

import * as contract from '../convex/contract';

const client = readFileSync(
  new URL('../../../apps/game/scripts/analytics/analytics.gd', import.meta.url), 'utf8');

/** The game's constant as plain data: a GDScript dictionary of literals reads as JavaScript. */
function constant(name: string): unknown {
  const start = client.indexOf(`const ${name}: `);
  if (start < 0) throw new Error(`${name} is not in analytics.gd`);
  const body = client.slice(client.indexOf(' = ', start) + 3).replace(/^\s*#.*$/gm, '');
  const end = body.startsWith('{') ? body.indexOf('\n}') + 2 : body.indexOf('\n');
  return new Function(`return (${body.slice(0, end)})`)();
}

test('the server takes exactly what the game may send', () => {
  for (const name of [
    'EVENT_PROPERTY_KEYS', 'REQUIRED_EVENT_PROPERTY_KEYS', 'STRING_PROPERTY_VALUES',
    'INTEGER_PROPERTY_RANGES', 'SCHEMA_VERSION',
  ] as const) {
    expect(contract[name], name).toEqual(constant(name));
  }
});

test('both sides keep an event for the same time', () => {
  expect(contract.RETENTION_DAYS * 24 * 60 * 60).toBe(constant('SERVER_TTL_SECONDS'));
  expect(contract.MAX_EVENT_AGE_SECONDS)
    .toBeGreaterThan(constant('MAX_LOCAL_AGE_SECONDS') as number);
});
