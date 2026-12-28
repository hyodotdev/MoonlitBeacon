import { defineApp } from 'convex/server';
import { v } from 'convex/values';

// `pnpm exec convex env set INGEST_ENABLED true` opens collection; anything else keeps it shut.
// INGEST_KEYS holds the keys the released games carry, separated by spaces. Without one it stays shut.
export default defineApp({
  env: { INGEST_ENABLED: v.optional(v.string()), INGEST_KEYS: v.optional(v.string()) },
});
