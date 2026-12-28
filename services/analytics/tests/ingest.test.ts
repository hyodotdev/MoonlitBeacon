import { afterEach, beforeEach, expect, test, vi } from 'vitest';

import { internal } from '../convex/_generated/api';
import { MAX_EVENTS_PER_DAY, MAX_EVENTS_PER_MINUTE } from '../convex/events';
import { NOW, sample, server } from './support';

beforeEach(() => {
  vi.useFakeTimers();
  vi.setSystemTime(NOW);
  vi.stubEnv('INGEST_ENABLED', 'true');
  vi.stubEnv('INGEST_KEYS', 'old-key new-key');
});
afterEach(() => {
  vi.unstubAllEnvs();
  vi.useRealTimers();
});

type Server = ReturnType<typeof server>;
const send = async (t: Server, body: unknown, key = 'new-key') => (await t.fetch('/v1/events', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', ...(key && { 'X-Moonlit-Key': key }) },
  body: typeof body === 'string' ? body : JSON.stringify(body),
})).status;
const stored = (t: Server) => t.run((ctx) => ctx.db.query('events').collect());

test('an event is stored once, with nothing but its own fields', async () => {
  const t = server();
  expect(await send(t, sample())).toBe(200);
  expect(await send(t, sample())).toBe(200);
  const rows = await stored(t);
  expect(rows).toHaveLength(1);
  expect(Object.keys(rows[0]).sort()).toEqual([
    '_creationTime', '_id', 'app_version', 'client_at', 'client_day', 'event', 'event_id',
    'expires_at', 'locale', 'platform', 'properties', 'run_id', 'session_id',
  ]);
  expect(rows[0].expires_at - rows[0].client_at).toBe(90 * 24 * 60 * 60);
});

test('nothing is taken in until the owner opens it', async () => {
  const t = server();
  for (const value of ['', 'false', '1']) {
    vi.stubEnv('INGEST_ENABLED', value);
    expect(await send(t, sample())).toBe(503);
  }
  expect(await stored(t)).toHaveLength(0);
});

test('only a game that carries a key in use is heard', async () => {
  const t = server();
  for (const key of ['', 'wrong', 'old-key new-key', 'new-ke', 'NEW-KEY']) {
    expect(await send(t, sample(), key), `key "${key}"`).toBe(401);
  }
  expect(await stored(t)).toHaveLength(0);
  expect(await send(t, sample(1), 'old-key')).toBe(200);
  expect(await send(t, sample(2), 'new-key')).toBe(200);
  // A key that leaked is taken off the list; with no key at all nothing gets in.
  vi.stubEnv('INGEST_KEYS', 'new-key');
  expect(await send(t, sample(3), 'old-key')).toBe(401);
  for (const none of ['', '  ']) {
    vi.stubEnv('INGEST_KEYS', none);
    expect(await send(t, sample(3), '')).toBe(503);
  }
});

test('a request that could carry something else is refused as a whole', async () => {
  const t = server();
  const at = Math.floor(NOW / 1000);
  const { run_id: _run, ...withoutRun } = sample();
  const refused: [string, unknown][] = [
    ['not JSON', '{'],
    ['a list', [sample()]],
    ['an extra field', { ...sample(), player_name: 'moon' }],
    ['a missing field', { ...sample(), session_id: undefined }],
    ['an unknown event', sample(1, { event: 'made_up' })],
    ['an inherited name as the event', sample(1, { event: 'constructor' })],
    ['an extra property', sample(1, { properties: { hero: 'warden', device_id: 'x' } })],
    ['free text in a property', sample(1, { properties: { hero: 'my name' } })],
    ['a night past the last', sample(1, { properties: { night: 32 } })],
    ['a fraction', sample(1, { properties: { night: 1.5 } })],
    ['a nested property', sample(1, { properties: { night: { a: 1 } } })],
    ['a bad event ID', sample(1, { id: 'e_1' })],
    ['a bad session', sample(1, { session_id: 'me@example.com' })],
    ['a bad run', sample(1, { run_id: 'x' })],
    ['a day that is not the time', sample(1, { client_day: '2026-12-25' })],
    ['a wrong platform', sample(1, { platform: 'toaster' })],
    ['an unlisted locale', sample(1, { locale: 'fr' })],
    ['text as a version', sample(1, { app_version: 'five one' })],
    ['a return day that is not counted', sample(1, {
      event: 'retention_checkpoint',
      properties: { day: 2, cohort_version: '5.1.0', cohort_day: '2026-12-24' },
    })],
    ['a first consent without its day', sample(1, {
      event: 'analytics_activated', properties: { cohort_version: '5.1.0' },
    })],
    ['a day that does not exist', sample(1, {
      event: 'analytics_activated',
      properties: { cohort_version: '5.1.0', cohort_day: '2026-02-30' },
    })],
  ];
  for (const [label, body] of refused) expect(await send(t, body), label).toBe(400);
  expect(await send(t, 'x'.repeat(5000))).toBe(413);
  const old = at - 16 * 24 * 60 * 60;
  expect(await send(t, sample(1, { client_at_unix: old, client_day: '2026-12-10' }))).toBe(422);
  expect(await send(t, sample(1, { client_at_unix: at + 3600 }))).toBe(422);
  expect(await stored(t)).toHaveLength(0);
  // The same sample passes when nothing is wrong with it, with or without a run.
  expect(await send(t, withoutRun)).toBe(200);
});

test('a flood stops at the minute and at the day', async () => {
  const t = server();
  for (let index = 0; index < MAX_EVENTS_PER_MINUTE; index += 1) {
    expect(await send(t, sample(index))).toBe(200);
  }
  expect(await send(t, sample(9000))).toBe(429);
  // One that is already stored is answered, or the game would send it for ever.
  expect(await send(t, sample(0))).toBe(200);
  vi.setSystemTime(NOW + 60_000);
  expect(await send(t, sample(9000))).toBe(200);

  await t.run(async (ctx) => {
    const intake = await ctx.db.query('intake').first();
    await ctx.db.patch(intake!._id, { taken: MAX_EVENTS_PER_DAY, taken_this_minute: 0 });
  });
  expect(await send(t, sample(9001))).toBe(429);
  vi.setSystemTime(NOW + 24 * 60 * 60 * 1000);
  expect(await send(t, sample(9001))).toBe(200);
});

test('events are deleted after 90 days, however many there are', async () => {
  const t = server();
  const at = Math.floor(NOW / 1000);
  const { id: _id, schema: _schema, client_at_unix: _at, ...event } = sample();
  await t.run(async (ctx) => {
    for (let index = 0; index < 1100; index += 1) {
      await ctx.db.insert('events', {
        ...event, event_id: `old${index}`, client_at: 0, expires_at: at - index,
      });
    }
    await ctx.db.insert('events', {
      ...event, event_id: 'new', client_at: at, expires_at: at + 1,
    });
    await ctx.db.insert('intake', { day: '2026-01-01', taken: 1, minute: 0, taken_this_minute: 1 });
  });
  await t.mutation(internal.events.deleteExpired, {});
  await t.finishAllScheduledFunctions(vi.runAllTimers);
  expect((await stored(t)).map((row) => row.event_id)).toEqual(['new']);
  expect(await t.run((ctx) => ctx.db.query('intake').collect())).toHaveLength(0);
});

test('the owner reads page by page, without the two bookkeeping fields', async () => {
  const t = server();
  for (let index = 0; index < 5; index += 1) await send(t, sample(index));
  const first = await t.query(internal.events.page, {
    since: 0, paginationOpts: { numItems: 3, cursor: null },
  });
  expect(first.events).toHaveLength(3);
  expect(first.done).toBe(false);
  expect(first.events[0]).toMatchObject({ event: 'run_started', client_day: '2026-12-26' });
  expect(Object.keys(first.events[0])).not.toContain('event_id');
  const rest = await t.query(internal.events.page, {
    since: 0, paginationOpts: { numItems: 3, cursor: first.cursor },
  });
  expect(rest.events).toHaveLength(2);
});
