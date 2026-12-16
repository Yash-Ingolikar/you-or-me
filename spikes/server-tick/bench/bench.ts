// THROWAWAY SPIKE (Gate 2). Time one server tick (rules + snapshot encode for 2 players)
// in V8, the same engine Cloudflare runs. Two heroes move and fire non-stop.
import { createWorld, step, rand } from '../src/sim.ts';
import { encodeSnapshot } from '../src/codec.ts';

const pct = (a: number[], p: number) => a[Math.min(a.length - 1, Math.floor((a.length * p) / 100))];
for (const n of [40, 80, 150]) {
  const w = createWorld(n, 42);
  const times: number[] = []; let bytes = 0;
  const TICKS = 6000; // 5 minutes of game time at 20 ticks/s
  for (let i = 0; i < 200 + TICKS; i++) {
    for (const h of w.heroes) {
      const t = w.enemies[(i + h.id * 7) % n];
      h.input = { seq: i, mx: Math.sin(i / 40 + h.id), my: Math.cos(i / 55), ax: t.x - h.x, ay: t.y - h.y, fire: rand(w) < 0.9 };
    }
    const t0 = performance.now();
    step(w);
    const a = encodeSnapshot(w, i), b = encodeSnapshot(w, i);
    const dt = performance.now() - t0;
    if (i >= 200) { times.push(dt); bytes += a.byteLength; }
  }
  times.sort((x, y) => x - y);
  console.log(`${String(n).padStart(3)} enemies: tick p50 ${pct(times, 50).toFixed(3)} ms, p99 ${pct(times, 99).toFixed(3)} ms, max ${times[times.length - 1].toFixed(3)} ms | snapshot avg ${(bytes / TICKS).toFixed(0)} B = ${((bytes / TICKS) * 20 / 1024).toFixed(1)} KB/s per player | kills ${w.kills}`);
}
