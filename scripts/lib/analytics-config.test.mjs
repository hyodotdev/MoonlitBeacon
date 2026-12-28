import assert from 'node:assert/strict';
import { test } from 'node:test';

import { withAnalytics } from '../analytics-config.mjs';

const KEY = 'k'.repeat(43);

test('the analytics part is set once and the rest of the file stays', () => {
  const fresh = withAnalytics('', KEY);
  assert.match(fresh, /^\[analytics\]\nenabled=true\ningestion_hardened=true\ningest_url="https:\/\/[^"]+"\ningest_key="k{43}"\n$/u);
  const kept = withAnalytics(`[firebase]\nweb_api_key="a"\n\n[analytics]\nenabled=false\nallow_debug=true\n\n[other]\nx=1\n`, KEY);
  assert.equal(kept, `[firebase]\nweb_api_key="a"\n\n[other]\nx=1\n\n${fresh}`);
  assert.equal(withAnalytics(kept, KEY), kept);
});

test('no file is made without a usable key', () => {
  for (const key of ['', 'short', `${KEY}"\nx`]) assert.throws(() => withAnalytics('', key), /no usable key/u);
});
