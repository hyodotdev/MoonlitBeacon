import { httpRouter } from 'convex/server';

import { internal } from './_generated/api';
import { env, httpAction } from './_generated/server';
import { MAX_BODY_BYTES, checkEvent } from './contract';

// The answers are what the game's queue acts on (`_on_request_completed` in analytics.gd):
// 200 and 4xx for a bad event take it off the queue, 429 and 503 keep it for a later try.
function answer(status: number, retryAfterSeconds?: number): Response {
  return new Response(null, {
    status,
    headers: retryAfterSeconds === undefined ? {} : { 'Retry-After': String(retryAfterSeconds) },
  });
}

const http = httpRouter();

http.route({
  path: '/v1/events',
  method: 'POST',
  handler: httpAction(async (ctx, request) => {
    // Closed until the owner opens it, so that a deployment alone collects nothing.
    if (env.INGEST_ENABLED !== 'true') return answer(503, 300);
    if (Number(request.headers.get('Content-Length') ?? 0) > MAX_BODY_BYTES) return answer(413);
    const text = await request.text();
    if (new TextEncoder().encode(text).length > MAX_BODY_BYTES) return answer(413);
    let body: unknown;
    try {
      body = JSON.parse(text);
    } catch {
      return answer(400);
    }
    const verdict = checkEvent(body, Math.floor(Date.now() / 1000));
    if (!verdict.ok) return answer(verdict.reason === 'stale' ? 422 : 400);
    const outcome = await ctx.runMutation(internal.events.record, { event: verdict.event });
    return outcome === 'full' ? answer(429, 300) : answer(200);
  }),
});

export default http;
