#!/usr/bin/env node

// Change only the title and short description of the Google Play listing, from
// notes/release/store-texts-next.json. A public change: apply only after the owner's yes.
//
//     node scripts/apply-play-listing-texts.mjs --check [--undo]
//     node scripts/apply-play-listing-texts.mjs --apply [--undo] --confirm <token>
//
// --check reads the live texts through a temporary edit and throws the edit away.

import './lib/load-env.mjs';

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { createGooglePlayPublisherClient } from './lib/google-play-publisher-apply.mjs';
import { listingTextsToken, planListingTexts } from './lib/play-listing-texts.mjs';

const root = fileURLToPath(new URL('..', import.meta.url));
const args = process.argv.slice(2);
const apply = args.includes('--apply');
if (apply === args.includes('--check')) throw new Error('Give exactly one of --check or --apply');
const direction = args.includes('--undo') ? 'before' : 'after';

const { google } = JSON.parse(
  readFileSync(new URL('../notes/release/store-texts-next.json', import.meta.url), 'utf8'));
const token = listingTextsToken(google, direction);
if (apply && args[args.indexOf('--confirm') + 1] !== token) {
  throw new Error('Confirmation is missing or different. Use the one --check prints.');
}

const client = await createGooglePlayPublisherClient({ env: process.env, root });
const { id: editId } = await client.insertEdit(google.packageName);
let committed = false;
try {
  const { listings } = await client.listEditListings(google.packageName, editId);
  const updates = planListingTexts(google, listings, direction);
  for (const { language, body } of updates) {
    console.log(`${language}: ${body.title} | ${body.shortDescription}`);
  }
  if (updates.length === 0) {
    console.log('Nothing to change.');
  } else if (!apply) {
    console.log(`Not sent. To apply: --apply${direction === 'before' ? ' --undo' : ''} --confirm ${token}`);
  } else {
    for (const { language, body } of updates) {
      await client.updateListing(google.packageName, editId, language, body);
    }
    await client.validateEdit(google.packageName, editId);
    await client.commitEdit(google.packageName, editId, {
      changesInReviewBehavior: 'ERROR_IF_IN_REVIEW',
      changesNotSentForReview: false,
    });
    committed = true;
    console.log('Sent to Google Play. Read the listing back before reporting it as live.');
  }
} finally {
  if (!committed) {
    // What went wrong before matters more; an edit that is left behind expires by itself.
    await client.discardEdit(google.packageName, editId).catch(() => {});
  }
}
