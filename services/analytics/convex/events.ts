import { paginationOptsValidator } from 'convex/server';
import { v } from 'convex/values';

import { internal } from './_generated/api';
import { internalMutation, internalQuery } from './_generated/server';
import { RETENTION_DAYS, dayOf } from './contract';
import { eventFields } from './schema';

// 3,000 events a day kept for 90 days is about 0.2 GB, under half of what the free plan stores, and
// 180,000 calls a month of its million. A run writes some 20 to 40 events.
export const MAX_EVENTS_PER_DAY = 3000;
export const MAX_EVENTS_PER_MINUTE = 300;
const DELETE_BATCH = 500;
const DAY_SECONDS = 24 * 60 * 60;

/** Nothing here is callable from outside: `http.ts` checks the event, then calls this. */
export const record = internalMutation({
  args: { event: v.object(eventFields) },
  returns: v.union(v.literal('stored'), v.literal('duplicate'), v.literal('full')),
  handler: async (ctx, { event }) => {
    const known = await ctx.db
      .query('events')
      .withIndex('by_event_id', (q) => q.eq('event_id', event.event_id))
      .first();
    // The game sends an event again when the answer got lost on the way.
    if (known) return 'duplicate';

    const now = Math.floor(Date.now() / 1000);
    const day = dayOf(now);
    const minute = Math.floor(now / 60);
    const intake = await ctx.db
      .query('intake')
      .withIndex('by_day', (q) => q.eq('day', day))
      .first();
    const thisMinute = intake?.minute === minute ? intake.taken_this_minute : 0;
    if ((intake?.taken ?? 0) >= MAX_EVENTS_PER_DAY || thisMinute >= MAX_EVENTS_PER_MINUTE) {
      return 'full';
    }
    const next = {
      day, taken: (intake?.taken ?? 0) + 1, minute, taken_this_minute: thisMinute + 1,
    };
    if (intake) await ctx.db.replace(intake._id, next);
    else await ctx.db.insert('intake', next);
    await ctx.db.insert('events', {
      ...event,
      expires_at: event.client_at + RETENTION_DAYS * DAY_SECONDS,
    });
    return 'stored';
  },
});

/** Run every day by `crons.ts`, and again at once while a full batch was found. */
export const deleteExpired = internalMutation({
  args: {},
  returns: v.number(),
  handler: async (ctx) => {
    const now = Math.floor(Date.now() / 1000);
    const expired = await ctx.db
      .query('events')
      .withIndex('by_expires_at', (q) => q.lte('expires_at', now))
      .take(DELETE_BATCH);
    for (const row of expired) await ctx.db.delete(row._id);
    const oldDays = await ctx.db
      .query('intake')
      .withIndex('by_day', (q) => q.lt('day', dayOf(now - RETENTION_DAYS * DAY_SECONDS)))
      .take(DELETE_BATCH);
    for (const row of oldDays) await ctx.db.delete(row._id);
    if (expired.length === DELETE_BATCH) {
      await ctx.scheduler.runAfter(0, internal.events.deleteExpired, {});
    }
    return expired.length;
  },
});

/** Read by `pnpm analytics:dashboard` through the owner's own Convex sign-in. No URL serves it. */
export const page = internalQuery({
  args: { since: v.number(), paginationOpts: paginationOptsValidator },
  handler: async (ctx, { since, paginationOpts }) => {
    const result = await ctx.db
      .query('events')
      .withIndex('by_creation_time', (q) => q.gte('_creationTime', since))
      .paginate(paginationOpts);
    return {
      events: result.page.map(({ _id, _creationTime, event_id, expires_at, ...event }) => event),
      cursor: result.continueCursor,
      done: result.isDone,
    };
  },
});
