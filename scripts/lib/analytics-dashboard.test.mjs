import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

import { parseEventText } from '../analyze-game-analytics.mjs';
import { buildDashboard, renderPage, storeRows, summarize } from './analytics-dashboard.mjs';

const today = '2026-12-26';
const template = readFileSync(new URL('./analytics-dashboard.html', import.meta.url), 'utf8');

// As the server hands them over (`events:page`), so that the parser is part of the test.
const events = (...rows) => parseEventText(rows.map(([event, day, properties = {}, more = {}]) => (
  JSON.stringify({
    event, client_day: day, client_at: Date.parse(`${day}T01:00:00Z`) / 1000, session_id: 's',
    app_version: '5.1.0', platform: 'android', locale: 'ko', properties, ...more,
  }))).join('\n'));
const open = (day, newDay, newWeek, newMonth, more) => ['app_opened', day, {
  open_kind: 'cold', new_day: newDay, new_week: newWeek, new_month: newMonth,
}, more];
const run = (id, first, last, more = {}) => [
  ['run_started', '2026-12-20', { hero: 'warden', night: first }, { run_id: id, ...more }],
  ['run_ended', '2026-12-20', { reason: 'defeat', night: last, duration_ms: 120000 }, { run_id: id, ...more }],
];

test('first opens add up to people, and a second open the same day does not', () => {
  const view = summarize(events(
    open('2026-11-30', 1, 1, 1),
    open('2026-12-01', 1, 0, 1),
    open('2026-12-20', 1, 1, 0),
    open('2026-12-25', 1, 1, 0),
    open('2026-12-25', 0, 0, 0),
    open('2026-12-25', 1, 1, 1, { platform: 'ios', app_version: '5.0.1' }),
    open('2026-12-26', 1, 0, 0),
  ), { today, days: 30 });
  assert.equal(view.yesterday, 2);
  assert.equal(view.todaySoFar, 1);
  assert.equal(view.thisWeek, 2, 'Monday 21 December up to now');
  assert.equal(view.thisMonth, 2);
  assert.equal(view.daily.length, 30);
  assert.deepEqual(view.daily.at(-1), { day: '2026-12-25', people: 2 }, 'today is not over yet');
  assert.deepEqual(view.versions, [{ version: '5.1.0', people: 4 }, { version: '5.0.1', people: 1 }]);
});

test('a run counts as cleared on every night it left behind and stopped on the last', () => {
  const view = summarize(events(
    ...run('a', 1, 1), ...run('b', 1, 3), ...run('c', 29, 31), ...run('d', 31, 31),
    // Killed by the system: it never said where it ended.
    ['run_started', '2026-12-20', { hero: 'sage', night: 2 }, { run_id: 'e' }],
    // An older build that did not say the night.
    ['run_started', '2026-12-20', { hero: 'sage' }, { run_id: 'f' }],
    ['run_ended', '2026-12-20', { duration_ms: 60000 }, { run_id: 'f' }],
  ), { today, days: 30 });
  const seen = view.nights.filter((row) => row.cleared + row.stopped > 0);
  assert.deepEqual(seen, [
    { night: 1, cleared: 1, stopped: 1 },
    { night: 2, cleared: 1, stopped: 0 },
    { night: 3, cleared: 0, stopped: 1 },
    { night: 29, cleared: 1, stopped: 0 },
    { night: 30, cleared: 1, stopped: 0 },
  ]);
  assert.equal(view.nights.length, 30);
  assert.equal(view.afterStory, 2);
  assert.equal(view.runs, 6);
  assert.equal(view.minutes, 2);
  assert.equal(view.heroes[0].runs, 4);
});

test('a platform is counted alone, and a desktop build never', () => {
  const rows = events(
    ...run('a', 1, 1), ...run('b', 1, 1, { platform: 'ios' }), ...run('c', 1, 1, { platform: 'macos' }));
  const runs = (platform) => summarize(rows, { today, days: 30, platform }).runs;
  assert.deepEqual([runs('all'), runs('android'), runs('ios')], [2, 1, 1]);
});

test('returns are added up over versions and keep who could have returned', () => {
  const cohort = (version, day) => ({ cohort_version: version, cohort_day: day });
  const view = summarize(events(
    ['analytics_activated', '2026-12-10', cohort('5.0.1', '2026-12-10'), { app_version: '5.0.1' }],
    ['analytics_activated', '2026-12-24', cohort('5.1.0', '2026-12-24')],
    ['retention_checkpoint', '2026-12-11', { ...cohort('5.0.1', '2026-12-10'), day: 1 }],
  ), { today, days: 7 });
  assert.deepEqual(view.retention, [
    { version: '전체', d1: [1, 2], d7: [0, 1], d30: [0, 0] },
    { version: '5.1.0', d1: [0, 1], d7: [0, 0], d30: [0, 0] },
    { version: '5.0.1', d1: [1, 1], d7: [0, 1], d30: [0, 0] },
  ]);
});

test('the store part shows the latest reading and keeps a missing number missing', () => {
  const reading = (observedAt, value) => ({
    stream: 'play-grow', observedAt, period: { start: 'a', end: 'b' },
    metrics: [{ key: 'acquisitions', value }, { key: 'first_opens', value: 5 }],
  });
  assert.deepEqual(storeRows({ snapshots: [reading('2026-12-25', null), reading('2026-12-01', 9)] }),
    [{ store: 'Google Play', label: '설치한 사람', value: null, period: 'a ~ b' }]);
});

test('the page holds the numbers, asks nothing from the network and cannot be broken out of', () => {
  const state = { snapshots: [{
    stream: 'ios-analytics', observedAt: '2026-12-25', period: { start: '</script><b>', end: '$&' },
    metrics: [{ key: 'impressions', value: 1 }],
  }] };
  const page = renderPage(buildDashboard(events(), {
    today, readAt: '2026-12-26T00:00:00.000Z', state,
  }), template);
  assert.equal(page.match(/<\/script>/gu).length, 1);
  assert.doesNotMatch(page, /https?:\/\/|<link|@import|\bfetch\(/u);
  const data = JSON.parse(page.match(/^const DATA = (.*);$/mu)[1]);
  assert.equal(Object.keys(data.views).length, 9);
  assert.equal(data.stores[0].period, '</script><b> ~ $&');
});
