import { convexTest } from 'convex-test';

import schema from '../convex/schema';

const modules = import.meta.glob('../convex/**/*.*s');

export const server = () => convexTest(schema, modules);

export const NOW = Date.parse('2026-12-26T10:00:00Z');
const hex = (value: number, length: number) => value.toString(16).padStart(length, '0');

export function sample(index = 1, changes: Record<string, unknown> = {}) {
  const at = Math.floor(NOW / 1000);
  return {
    id: `e_${hex(index, 40)}`,
    schema: 1,
    event: 'run_started',
    client_at_unix: at,
    client_day: '2026-12-26',
    session_id: hex(1, 32),
    run_id: hex(2, 32),
    app_version: '5.1.0',
    platform: 'android',
    locale: 'ko',
    properties: { hero: 'warden', boon_tier: 2, night: 4 },
    ...changes,
  };
}
