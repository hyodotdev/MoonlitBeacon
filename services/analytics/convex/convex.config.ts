import { defineApp } from 'convex/server';
import { v } from 'convex/values';

// `pnpm exec convex env set INGEST_ENABLED true` opens collection; anything else keeps it shut.
export default defineApp({ env: { INGEST_ENABLED: v.optional(v.string()) } });
