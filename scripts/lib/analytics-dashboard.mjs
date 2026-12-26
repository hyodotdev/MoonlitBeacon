// The owner's stats page: what the numbers are (`summarize`) and how they look (`renderPage`).
// The page is for the owner, who reads Korean, so its words are Korean.
import { buildReport } from '../analyze-game-analytics.mjs';

const DAY_MS = 24 * 60 * 60 * 1000;
export const MIN_SAMPLE = 20;
export const RANGES = [7, 30, 90];
export const STORY_NIGHTS = 30;
const PLATFORMS = { all: ['android', 'ios'], android: ['android'], ios: ['ios'] };
const HEROES = {
  warden: '달빛 파수꾼', dancer: '그림자 무희', keeper: '봉화지기', knight: '백월 기사',
  eclipse: '월식 마도사', sage: '성좌 현자',
};

const addDays = (day, count) => new Date(Date.parse(`${day}T00:00:00Z`) + count * DAY_MS)
  .toISOString().slice(0, 10);
const mondayOf = (day) => addDays(day, -((new Date(`${day}T00:00:00Z`).getUTCDay() + 6) % 7));

function median(values) {
  const sorted = values.filter(Number.isFinite).sort((a, b) => a - b);
  if (sorted.length === 0) return null;
  const middle = sorted.length >> 1;
  return sorted.length % 2 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

function tally(rows, key) {
  const counts = new Map();
  for (const row of rows) counts.set(key(row), (counts.get(key(row)) ?? 0) + 1);
  return counts;
}

/** `today` is the UTC day the numbers were read; it is not over yet, so the range ends before it. */
export function summarize(allEvents, { today, days, platform = 'all' }) {
  // A desktop build is somebody trying the game out, not a player.
  const events = allEvents.filter((event) => PLATFORMS[platform].includes(event.platform));
  const from = addDays(today, -days);
  const until = addDays(today, -1);
  const within = (event) => event.clientDay >= from && event.clientDay <= until;
  const opens = events.filter((event) => event.event === 'app_opened');
  // The game marks the first open of a day, a week and a month. The marks add up to people, and no
  // event says which two opens belong to one person.
  const people = (mark, since, to) => opens.filter((event) => event.properties[mark] === 1
    && event.clientDay >= since && event.clientDay <= to);

  const daily = tally(people('new_day', from, until), (event) => event.clientDay);
  const versions = tally(people('new_day', from, until), (event) => event.appVersion);

  const starts = new Map(events
    .filter((event) => event.event === 'run_started' && event.runId && within(event))
    .map((event) => [event.runId, event]));
  const ends = new Map(events
    .filter((event) => event.event === 'run_ended' && starts.has(event.runId))
    .map((event) => [event.runId, event]));

  // A run from night 3 to night 5 cleared 3 and 4 and stopped on 5. Night 31 stands for everything
  // after the story: it has no next night to reach, so it is a count of its own and not a place
  // where people get stuck.
  const nights = Array.from({ length: STORY_NIGHTS }, (_, index) => (
    { night: index + 1, cleared: 0, stopped: 0 }));
  let afterStory = 0;
  for (const [runId, end] of ends) {
    const first = starts.get(runId).properties.night;
    const last = end.properties.night;
    if (!(first >= 1 && last >= first && last <= STORY_NIGHTS + 1)) continue;
    for (let night = first; night < last; night += 1) nights[night - 1].cleared += 1;
    if (last > STORY_NIGHTS) afterStory += 1;
    else nights[last - 1].stopped += 1;
  }

  const heroes = Object.entries(HEROES).map(([hero, name]) => {
    const runs = [...starts.values()].filter((event) => event.properties.hero === hero);
    return {
      name,
      runs: runs.length,
      minutes: median(runs.map((run) => ends.get(run.runId)?.properties.duration_ms / 60000)),
    };
  }).sort((a, b) => b.runs - a.runs);

  return {
    days,
    platform,
    from,
    until,
    yesterday: daily.get(until) ?? 0,
    todaySoFar: people('new_day', today, today).length,
    thisWeek: people('new_week', mondayOf(today), today).length,
    thisMonth: people('new_month', `${today.slice(0, 7)}-01`, today).length,
    consented: events.filter((event) => event.event === 'analytics_activated' && within(event)).length,
    runs: starts.size,
    minutes: median([...ends.values()].map((event) => event.properties.duration_ms / 60000)),
    daily: Array.from({ length: days }, (_, index) => {
      const day = addDays(from, index);
      return { day, people: daily.get(day) ?? 0 };
    }),
    versions: [...versions].map(([version, count]) => ({ version, people: count }))
      .sort((a, b) => b.people - a.people || (a.version < b.version ? 1 : -1)),
    nights,
    afterStory,
    heroes,
    retention: retention(events, until),
  };
}

/** Returns are counted by the version somebody agreed on, over everything the server still holds. */
function retention(events, until) {
  const versions = new Set(events
    .filter((event) => event.event === 'analytics_activated')
    .map((event) => event.properties.cohort_version || event.appVersion));
  const total = { version: '전체', d1: [0, 0], d7: [0, 0], d30: [0, 0] };
  const rows = [...versions].sort().reverse().flatMap((version) => (
    buildReport(events, { version, to: until }).retention.map((cohort) => {
      const row = { version: cohort.version };
      for (const key of ['d1', 'd7', 'd30']) {
        row[key] = [cohort[key], cohort.eligible[key]];
        total[key][0] += cohort[key];
        total[key][1] += cohort.eligible[key];
      }
      return row;
    })));
  return rows.length > 0 ? [total, ...rows] : [];
}

const STORE_ROWS = [
  ['play-grow', 'Google Play', { impressions: '노출', acquisitions: '설치한 사람' }],
  ['play-listing', 'Google Play', { visitors: '스토어 페이지 방문' }],
  ['ios-analytics', 'App Store', {
    impressions: '노출', page_views: '스토어 페이지 조회', first_downloads: '첫 다운로드',
  }],
];

/** The latest store reading of each kind from `notes/growth/state.json`. */
export function storeRows(state) {
  return STORE_ROWS.flatMap(([stream, store, labels]) => {
    const latest = state.snapshots.filter((snapshot) => snapshot.stream === stream)
      .sort((a, b) => (a.observedAt < b.observedAt ? 1 : -1))[0];
    if (!latest) return [];
    return latest.metrics.filter((metric) => labels[metric.key]).map((metric) => ({
      store, label: labels[metric.key], value: metric.value,
      period: `${latest.period.start} ~ ${latest.period.end}`,
    }));
  });
}

export function buildDashboard(events, { today, readAt, state }) {
  const views = {};
  for (const platform of Object.keys(PLATFORMS)) {
    for (const days of RANGES) {
      views[`${platform}-${days}`] = summarize(events, { today, days, platform });
    }
  }
  return { readAt, minSample: MIN_SAMPLE, views, stores: storeRows(state) };
}

export function renderPage(data, template) {
  // `<` cannot close the script element from inside a string that holds none.
  const json = JSON.stringify(data).replaceAll('<', '\\u003c');
  return template.replace('/*DATA*/null', () => json);
}
