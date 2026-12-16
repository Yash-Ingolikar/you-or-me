# Gate 2: server spike (local PASS, 2026-12-16; Cloudflare run pending)

Throwaway code in `spikes/server-tick/` (deleted once the real server exists). It runs a horde tick
shaped like the real one: 2 heroes from inputs, N enemies that chase, separate (spatial grid) and attack,
hero shots sub-stepped against enemies, hits, kills, respawns, potion drops, and a binary snapshot per player.

## 1. Tick cost in V8 (`npm run bench`, 6,000 ticks = 5 min of play, both heroes firing non-stop)

| Enemies | Tick + 2 snapshots p50 | p99 | max | Snapshot per player |
|---|---|---|---|---|
| 40 | 0.010 ms | 0.162 ms | 1.5 ms (warm-up) | 310 B, 6.1 KB/s |
| 80 | 0.014 ms | 0.116 ms | 0.9 ms | 602 B, 11.8 KB/s |
| 150 | 0.049 ms | 0.141 ms | 0.4 ms | 1,154 B, 22.5 KB/s |

The strictest reading of the free plan is 10 ms of CPU per invocation. The spike tick is about 60x under it at p99.
The real rules (powers, bosses, pathing) will cost more; the budget for a real tick is set at 2 ms p99.

## 2. Local Durable Object (`wrangler dev`, workerd) with 2 bot players over WebSockets

| Run | Ticks/s | Snapshot gap p50 / p99 / max | Skipped ticks | Input to ack p50 / p99 |
|---|---|---|---|---|
| 40 enemies, 5 min | 19.38 | 51.5 / 54.5 / 98.5 ms | 0 | 27 / 53 ms |
| 150 enemies, 1 min | 19.14 | 52.2 / 54.6 / 64.1 ms | 0 | 28 / 53 ms |

## 3. Free-plan budget from measured traffic
- Incoming: 2 players x 20 input batches/s = 7,168 billed requests/hour (WebSocket messages bill 20:1)
  = **14.0 hours of play a day** on the 100,000/day allowance. Outgoing snapshots are free.
- Sending inputs 10 times a second (2 frames per message) would double that to about 28 h, where the
  13,000 GB-s/day duration allowance (about 28 h of one room) becomes the limit.

## Findings for the real server
1. `setInterval(50)` drifts to about 19.4 ticks/s. The real loop uses a fixed 50 ms step with catch-up from the clock.
2. Snapshot size grows with enemies (8 B each). Fine up to 150; send deltas only if bandwidth matters on phones.

## Still to verify on Cloudflare (Gate 2b)
One hour on the free plan from Yash's PC: no CPU-limit errors or resets, tick gaps, real latency from India,
and the dashboard's request and duration use. The spike Worker is deleted afterwards.
