import { cronJobs } from 'convex/server';

import { internal } from './_generated/api';

const crons = cronJobs();
crons.daily('delete events older than 90 days', { hourUTC: 18, minuteUTC: 30 },
  internal.events.deleteExpired, {});
export default crons;
