import { createHash } from 'node:crypto';

// Short texts of the Google Play listing: title and short description only.
const LIMITS = { title: 30, shortDescription: 80 };
const FIELDS = Object.keys(LIMITS);

export function listingTextsToken(google, direction = 'after') {
  const digest = createHash('sha256')
    .update(JSON.stringify([direction, google.packageName, google.listings]))
    .digest('hex');
  return `google-play-texts:${direction}:${digest.slice(0, 16)}`;
}

// Google replaces a whole listing, so the full description and the video are carried over from
// the live one. A live text that is neither side of the plan was changed by somebody: stop.
export function planListingTexts(google, liveListings, direction = 'after') {
  if (!['after', 'before'].includes(direction)) throw new Error('Unknown direction');
  const live = new Map(liveListings.map((entry) => [entry.language, entry]));
  const updates = [];
  for (const [language, texts] of Object.entries(google.listings)) {
    const current = live.get(language);
    if (!current) throw new Error(`${language}: no live listing`);
    for (const field of FIELDS) {
      const value = texts[direction][field];
      const size = [...(value ?? '')].length;
      if (size < 1 || size > LIMITS[field]) {
        throw new Error(`${language}: ${field} has ${size} characters, allowed 1-${LIMITS[field]}`);
      }
      if (![texts.before[field], texts.after[field]].includes(current[field])) {
        throw new Error(`${language}: live ${field} is not the one this plan was written for`);
      }
    }
    if (FIELDS.every((field) => current[field] === texts[direction][field])) continue;
    updates.push({ language, body: { ...current, ...texts[direction] } });
  }
  return updates;
}
