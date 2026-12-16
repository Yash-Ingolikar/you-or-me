# Server spike (THROWAWAY, Gate 2)

Answers one question: can one Cloudflare Durable Object run the 20 Hz horde tick for two players on the free plan?
Results: `docs/gates/gate-2-server.md`.

```
npm install
npm test            # sanity tests for the tick and codecs
npm run bench       # tick cost at 40 / 80 / 150 enemies
npm run dev         # local Durable Object on :8787
npm run bots -- http://127.0.0.1:8787 300 40     # 2 bot players for 300 s, 40 enemies
```
