// What an event may hold. The same lists live in the game
// (`apps/game/scripts/analytics/analytics.gd`); `tests/contract.test.ts` compares the two, so a
// value added on one side only fails a test instead of being dropped in silence.
//
// Everything not listed here is refused as a whole. That is what keeps a name, a product or a
// device ID out of the table, whoever wrote the request.

export const SCHEMA_VERSION = 1;
export const RETENTION_DAYS = 90;
export const MAX_BODY_BYTES = 4096;
/** The game keeps an unsent event for 14 days; one more day for a slow clock. */
export const MAX_EVENT_AGE_SECONDS = 15 * 24 * 60 * 60;
export const MAX_CLOCK_AHEAD_SECONDS = 10 * 60;

export const EVENT_PROPERTY_KEYS: Record<string, readonly string[]> = {
  analytics_activated: ['cohort_version', 'cohort_day'],
  app_opened: ['open_kind', 'new_day', 'new_week', 'new_month'],
  retention_checkpoint: ['day', 'cohort_version', 'cohort_day'],
  hero_selected: ['hero'],
  boon_purchased: ['boon', 'rank', 'shards_spent'],
  run_started: ['hero', 'boon_tier', 'night'],
  tutorial_step_completed: ['step', 'elapsed_ms'],
  relic_chosen: ['relic', 'family', 'source', 'stack', 'cycle', 'elapsed_ms'],
  beacon_choice: ['beacon', 'cycle', 'terrain', 'mode', 'elapsed_ms'],
  beacon_lit: ['beacon', 'cycle', 'terrain', 'mode', 'elapsed_ms'],
  overcharge_resolved: ['outcome', 'terrain', 'cycle', 'duration_ms', 'reward'],
  gate_crossed: ['cycle', 'terrain', 'elapsed_ms'],
  guardian_started: ['guardian', 'terrain', 'cycle', 'elapsed_ms'],
  guardian_defeated: ['guardian', 'terrain', 'cycle', 'duration_ms', 'elapsed_ms'],
  cycle_decision: ['choice', 'cycle', 'overcharges', 'elapsed_ms'],
  evolution_unlocked: ['family', 'cycle', 'elapsed_ms'],
  continue_used: ['cycle', 'elapsed_ms'],
  run_ended: [
    'reason', 'cycle', 'duration_ms', 'score', 'kills', 'beacons',
    'guardians', 'relics', 'continues', 'night',
  ],
};

export const REQUIRED_EVENT_PROPERTY_KEYS: Record<string, readonly string[]> = {
  analytics_activated: ['cohort_version', 'cohort_day'],
  retention_checkpoint: ['day', 'cohort_version', 'cohort_day'],
};

export const STRING_PROPERTY_VALUES: Record<string, readonly string[]> = {
  hero: ['warden', 'dancer', 'keeper', 'knight', 'eclipse', 'sage'],
  boon: [
    'steady_heart', 'keen_edge', 'light_foot', 'first_gift', 'dew_sense', 'shard_sense',
  ],
  step: ['move', 'dash', 'core', 'beacon', 'relic'],
  relic: [
    'dew_hunter', 'heavy_arrow', 'light_step', 'long_blade', 'moon_dash', 'moon_ring',
    'moon_ripple', 'pierce_arrow', 'quick_arrow', 'shadow_veil', 'sharp_moon', 'swift_hand',
    'tough_life', 'twin_arrow', 'warm_beacon', 'wide_arc', 'lantern_familiar', 'moon_ward',
    'comet_call', 'star_magnet', 'thorn_bloom', 'second_light', 'moon_burst', 'winter_bell',
    'comet_trail',
  ],
  family: ['starfall', 'full_moon', 'moon_dance', 'support'],
  source: ['opening', 'level', 'beacon', 'guardian'],
  terrain: ['forest', 'field', 'camp', 'frost', 'marsh', 'ruins'],
  mode: ['normal', 'overcharge'],
  outcome: ['success', 'failed', 'abandoned', 'defeat'],
  reward: ['core', 'growth', 'relic', 'shards', 'none'],
  choice: ['cashout', 'continue'],
  open_kind: ['cold', 'resume'],
  guardian: [
    'guardian', 'guardian_forest', 'guardian_forest_thorn', 'guardian_field',
    'guardian_field_storm', 'guardian_camp', 'guardian_camp_siege', 'guardian_frost',
    'guardian_frost_rime', 'guardian_marsh', 'guardian_marsh_glow', 'guardian_ruins',
    'guardian_ruins_halo',
  ],
  reason: ['defeat', 'restart', 'title', 'quit', 'cashout'],
};

const WEEK_MS = 7 * 24 * 60 * 60 * 1000;

export const INTEGER_PROPERTY_RANGES: Record<string, readonly [number, number]> = {
  day: [1, 30],
  new_day: [0, 1],
  new_week: [0, 1],
  new_month: [0, 1],
  night: [1, 31],
  rank: [1, 20],
  shards_spent: [0, 1000000],
  boon_tier: [0, 100],
  elapsed_ms: [0, WEEK_MS],
  duration_ms: [0, WEEK_MS],
  stack: [1, 999],
  cycle: [0, 999],
  beacon: [1, 9],
  overcharges: [0, 3],
  score: [0, 2000000000],
  kills: [0, 2000000000],
  beacons: [0, 9999],
  guardians: [0, 9999],
  relics: [0, 9999],
  continues: [0, 999],
};

export const PLATFORMS = ['android', 'ios', 'macos', 'windows', 'linux', 'web', 'other'] as const;
export const LOCALES = ['ko', 'en', 'ja', 'zh_CN', 'zh_TW'] as const;

const REQUIRED_KEYS = [
  'id', 'schema', 'event', 'client_at_unix', 'client_day', 'session_id', 'app_version',
  'platform', 'locale', 'properties',
];
const OPTIONAL_KEYS = ['run_id'];

const DOCUMENT_ID = /^e_[0-9a-f]{40}$/;
const TOKEN = /^[0-9a-f]{32}$/;
const VERSION = /^[0-9A-Za-z.+-]{1,32}$/;
const DAY = /^\d{4}-\d{2}-\d{2}$/;

export type GameEvent = {
  event_id: string;
  event: string;
  client_at: number;
  client_day: string;
  session_id: string;
  run_id?: string;
  app_version: string;
  platform: string;
  locale: string;
  properties: Record<string, string | number>;
};

export type Verdict =
  | { ok: true; event: GameEvent }
  // `stale` is a well-formed event outside the time window. The game drops both kinds.
  | { ok: false; reason: 'malformed' | 'stale' };

const MALFORMED: Verdict = { ok: false, reason: 'malformed' };

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function matches(value: unknown, pattern: RegExp): value is string {
  return typeof value === 'string' && pattern.test(value);
}

function isIntegerWithin(value: unknown, low: number, high: number): value is number {
  return Number.isInteger(value) && (value as number) >= low && (value as number) <= high;
}

export function dayOf(unixSeconds: number): string {
  return new Date(unixSeconds * 1000).toISOString().slice(0, 10);
}

function isRealDay(value: unknown): value is string {
  if (!matches(value, DAY)) return false;
  const time = Date.parse(`${value}T00:00:00Z`);
  return Number.isFinite(time) && new Date(time).toISOString().slice(0, 10) === value;
}

function propertyIsAllowed(key: string, value: unknown): boolean {
  if (key === 'cohort_version') return matches(value, VERSION);
  if (key === 'cohort_day') return isRealDay(value);
  if (Object.hasOwn(STRING_PROPERTY_VALUES, key)) {
    return typeof value === 'string' && STRING_PROPERTY_VALUES[key].includes(value);
  }
  if (Object.hasOwn(INTEGER_PROPERTY_RANGES, key)) {
    const [low, high] = INTEGER_PROPERTY_RANGES[key];
    return isIntegerWithin(value, low, high);
  }
  return false;
}

export function checkEvent(body: unknown, nowSeconds: number): Verdict {
  if (!isRecord(body)) return MALFORMED;
  const keys = Object.keys(body);
  if (REQUIRED_KEYS.some((key) => !keys.includes(key))
    || keys.some((key) => !REQUIRED_KEYS.includes(key) && !OPTIONAL_KEYS.includes(key))) {
    return MALFORMED;
  }
  const {
    id, schema, event, client_at_unix: clientAt, client_day: clientDay, session_id: sessionId,
    run_id: runId, app_version: appVersion, platform, locale, properties,
  } = body;
  if (schema !== SCHEMA_VERSION
    || !matches(id, DOCUMENT_ID)
    || typeof event !== 'string' || !Object.hasOwn(EVENT_PROPERTY_KEYS, event)
    || !matches(sessionId, TOKEN)
    || (runId !== undefined && !matches(runId, TOKEN))
    || !matches(appVersion, VERSION)
    || !(PLATFORMS as readonly unknown[]).includes(platform)
    || !(LOCALES as readonly unknown[]).includes(locale)
    || !isIntegerWithin(clientAt, 0, 8_000_000_000)
    || clientDay !== dayOf(clientAt)
    || !isRecord(properties)) {
    return MALFORMED;
  }
  const allowed = EVENT_PROPERTY_KEYS[event];
  for (const [key, value] of Object.entries(properties)) {
    if (!allowed.includes(key) || !propertyIsAllowed(key, value)) return MALFORMED;
  }
  const required = REQUIRED_EVENT_PROPERTY_KEYS[event] ?? [];
  if (required.some((key) => !Object.hasOwn(properties, key))) return MALFORMED;
  if (event === 'retention_checkpoint' && ![1, 7, 30].includes(properties.day as number)) {
    return MALFORMED;
  }
  if (clientAt < nowSeconds - MAX_EVENT_AGE_SECONDS
    || clientAt > nowSeconds + MAX_CLOCK_AHEAD_SECONDS) {
    return { ok: false, reason: 'stale' };
  }
  return {
    ok: true,
    event: {
      event_id: id,
      event,
      client_at: clientAt,
      client_day: clientDay,
      session_id: sessionId,
      ...(runId === undefined ? {} : { run_id: runId }),
      app_version: appVersion,
      platform: platform as string,
      locale: locale as string,
      properties: properties as Record<string, string | number>,
    },
  };
}
