import { defineSchema, defineTable } from 'convex/server';
import { v } from 'convex/values';

export const eventFields = {
  event_id: v.string(),
  event: v.string(),
  client_at: v.number(),
  client_day: v.string(),
  session_id: v.string(),
  run_id: v.optional(v.string()),
  app_version: v.string(),
  platform: v.string(),
  locale: v.string(),
  properties: v.record(v.string(), v.union(v.string(), v.number())),
};

export default defineSchema({
  events: defineTable({ ...eventFields, expires_at: v.number() })
    .index('by_event_id', ['event_id'])
    .index('by_expires_at', ['expires_at']),
  // One row per UTC day: how much was taken in, so that a flood stops at a known size.
  intake: defineTable({
    day: v.string(),
    taken: v.number(),
    minute: v.number(),
    taken_this_minute: v.number(),
  }).index('by_day', ['day']),
});
