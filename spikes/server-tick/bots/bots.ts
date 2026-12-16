// THROWAWAY SPIKE (Gate 2). Two fake players: each sends an input batch every 50 ms
// (20 a second) and records when snapshots arrive. Usage:
//   node bots/bots.ts <base-url> <seconds> [enemies]   e.g. node bots/bots.ts http://127.0.0.1:8787 300 40
const [base = 'http://127.0.0.1:8787', secs = '60', enemies = '40'] = process.argv.slice(2);
const room = `spike-${Date.now().toString(36)}`;
const wsBase = base.replace(/^http/, 'ws');
const pct = (a: number[], p: number) => a[Math.min(a.length - 1, Math.floor((a.length * p) / 100))] ?? 0;

interface BotResult { seat: number; sent: number; recv: number; bytes: number; gaps: number[]; tickJumps: number; rttMs: number[] }
function bot(seat: number): Promise<BotResult> {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(`${wsBase}/room/${room}?seat=${seat}&enemies=${enemies}`);
    ws.binaryType = 'arraybuffer';
    const r: BotResult = { seat, sent: 0, recv: 0, bytes: 0, gaps: [], tickJumps: 0, rttMs: [] };
    const sentAt = new Map<number, number>();
    let seq = 0, last = 0, lastTick = 0, timer: ReturnType<typeof setInterval>;
    ws.onopen = () => {
      timer = setInterval(() => {
        seq = (seq + 1) & 0xffff;
        const b = new ArrayBuffer(7), v = new DataView(b), t = Date.now() / 1000;
        v.setUint16(0, seq, true); v.setInt8(2, Math.round(Math.sin(t + seat) * 100)); v.setInt8(3, Math.round(Math.cos(t * 0.7) * 100));
        v.setInt8(4, Math.round(Math.cos(t * 3) * 100)); v.setInt8(5, Math.round(Math.sin(t * 3) * 100)); v.setUint8(6, 1);
        ws.send(b); r.sent++; sentAt.set(seq, performance.now());
      }, 50);
      setTimeout(() => { clearInterval(timer); ws.close(1000, 'done'); }, Number(secs) * 1000);
    };
    ws.onmessage = (e) => {
      const now = performance.now(), v = new DataView(e.data as ArrayBuffer);
      const tick = v.getUint32(0, true), ack = v.getUint16(4, true);
      if (last) r.gaps.push(now - last);
      if (lastTick && tick !== lastTick + 1) r.tickJumps++;
      const s = sentAt.get(ack); if (s !== undefined) { r.rttMs.push(now - s); sentAt.delete(ack); }
      last = now; lastTick = tick; r.recv++; r.bytes += (e.data as ArrayBuffer).byteLength;
    };
    ws.onclose = () => resolve(r);
    ws.onerror = (e) => reject(new Error(`seat ${seat} socket error ${String((e as ErrorEvent).message ?? '')}`));
  });
}

const [a, b] = await Promise.all([bot(0), bot(1)]);
const stats = await (await fetch(`${base}/room/${room}/stats`)).json();
for (const r of [a, b]) {
  r.gaps.sort((x, y) => x - y); r.rttMs.sort((x, y) => x - y);
  console.log(`seat ${r.seat}: sent ${r.sent}, got ${r.recv} snapshots, ${(r.bytes / Number(secs) / 1024).toFixed(1)} KB/s; gap p50 ${pct(r.gaps, 50).toFixed(1)} ms p99 ${pct(r.gaps, 99).toFixed(1)} ms max ${r.gaps.at(-1)?.toFixed(1)} ms; skipped ticks ${r.tickJumps}; input->ack p50 ${pct(r.rttMs, 50).toFixed(1)} ms p99 ${pct(r.rttMs, 99).toFixed(1)} ms`);
}
const incoming = a.sent + b.sent;
console.log(`server: ${JSON.stringify(stats)}`);
console.log(`billing estimate: ${incoming} incoming msgs = ${(incoming / 20).toFixed(0)} billed requests in ${secs}s -> ${((incoming / 20 / Number(secs)) * 3600).toFixed(0)}/hour -> ${(100000 / ((incoming / 20 / Number(secs)) * 3600)).toFixed(1)} h/day on 100k`);
