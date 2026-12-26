# Game analytics server

Takes the anonymous play events of players who agreed, keeps them for 90 days and hands them to the
owner. It runs on [Convex](https://www.convex.dev). It is deployed and shut; opening it is
[`notes/release/analytics-launch.md`](../../notes/release/analytics-launch.md), step by step.

| | |
| --- | --- |
| `convex/http.ts` | `POST /v1/events`, the only public address. Shut unless `INGEST_ENABLED` is `true`; hears only a request with one of `INGEST_KEYS` in `X-Moonlit-Key` |
| `convex/contract.ts` | What an event may hold. Everything else is refused as a whole |
| `convex/events.ts` | Store once, stop at 300 a minute and 3,000 a day, delete after 90 days, read by the owner |
| `tests/contract.test.ts` | Fails when the lists here and in the game's `analytics.gd` differ |

The folder is a pnpm workspace of its own, so its packages stay out of the course site's lockfile.
`convex/_generated/` is written by the Convex tool and committed.

## Commands, from the repository root

```bash
pnpm test:analytics-server            # install, types, tests
pnpm --dir services/analytics local   # a server on this machine, no account
pnpm analytics:dashboard --local      # the stats page from that server
```

`local` prints its addresses; events go to port 3211 unless it is taken. A debug build of the game
sends there with `allow_debug=true`, `ingest_url="http://127.0.0.1:3211/v1/events"` and an
`ingest_key` of 32 letters or more, the same as the local server's `INGEST_KEYS`, in
`apps/game/firebase.cfg` (not in git; delete it afterwards).

## What it protects and what it cannot

- **Cost.** The two limits hold the table under half of the free plan's 0.5 GB. A flood of requests
  still counts as function calls, and a Convex team shares one allowance between its projects.
  The server is in the owner's team beside other apps, so a limit on each kind of usage protects them:
  at 25,000 calls a day or 1 GB a month of database I/O it stops until the day or month ends. With
  the table full (270,000 events) one stats page reads about 0.1 GB of that.
- **Privacy.** No name, account, device ID or purchase fits the contract, and no IP address is
  stored. No address serves the events; reading needs the owner's Convex sign-in.
- **Truth.** The game is open source and the address is in the app, and so is the key, so somebody who
  takes the app apart can send events that look real. The key keeps everybody else out, a leaked one
  can be taken off the list, and the limits bound the rest; nothing here detects it. Do not base a payment, a ranking
  or a public claim on these numbers.
