import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

import { listingTextsToken, planListingTexts } from './play-listing-texts.mjs';

const { google } = JSON.parse(readFileSync(
  new URL('../../notes/release/store-texts-next.json', import.meta.url), 'utf8'));
const live = (side) => Object.entries(google.listings).map(([language, texts]) => ({
  language, fullDescription: `full ${language}`, video: `video ${language}`, ...texts[side],
}));

test('changes only the two short fields and keeps description and video', () => {
  const updates = planListingTexts(google, live('before'));
  assert.equal(updates.length, 5);
  for (const { language, body } of updates) {
    assert.equal(body.title, google.listings[language].after.title);
    assert.equal(body.fullDescription, `full ${language}`);
    assert.equal(body.video, `video ${language}`);
  }
});

test('a repeated run changes nothing, and undo restores the old texts', () => {
  assert.deepEqual(planListingTexts(google, live('after')), []);
  const undo = planListingTexts(google, live('after'), 'before');
  assert.equal(undo.find((entry) => entry.language === 'en-US').body.title, 'Moonlit Beacon');
});

test('stops when somebody changed the live text or a listing is missing', () => {
  const changed = live('before');
  changed[0].title = 'Another title';
  assert.throws(() => planListingTexts(google, changed), /not the one this plan/u);
  assert.throws(() => planListingTexts(google, live('before').slice(1)), /no live listing/u);
});

test('refuses texts over the limit', () => {
  const long = structuredClone(google);
  long.listings['en-US'].after.title = 'x'.repeat(31);
  assert.throws(() => planListingTexts(long, live('before')), /31 characters/u);
});

test('undo needs its own confirmation', () => {
  assert.notEqual(listingTextsToken(google), listingTextsToken(google, 'before'));
});
