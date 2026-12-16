// THROWAWAY SPIKE (Gate 2). One Durable Object per room runs the 20 Hz horde tick,
// takes input batches from 2 players over WebSockets and sends each a binary snapshot.
import { DurableObject } from 'cloudflare:workers';
import { createWorld, step, type World } from './sim.ts';
import { encodeSnapshot, decodeLastInput } from './codec.ts';

interface Env { ROOM: DurableObjectNamespace<GameRoom> }

export class GameRoom extends DurableObject<Env> {
  world: World = createWorld(40, 1);
  timer: ReturnType<typeof setInterval> | null = null;
  lastSeq = [0, 0];
  stats = { enemies: 40, startedAt: 0, ticks: 0, msgsIn: 0, msgsOut: 0, bytesOut: 0, maxGapMs: 0, gapsOver75ms: 0, gapsOver150ms: 0, lastTickAt: 0 };

  async fetch(req: Request): Promise<Response> {
    const url = new URL(req.url);
    if (url.pathname.endsWith('/stats')) {
      const up = (Date.now() - this.stats.startedAt) / 1000;
      return Response.json({ ...this.stats, running: !!this.timer, uptimeS: up, ticksPerS: this.stats.ticks / up, kills: this.world.kills, potions: this.world.potions, sockets: this.open().length });
    }
    if (req.headers.get('Upgrade') !== 'websocket') return new Response('expected a websocket', { status: 426 });
    const seat = url.searchParams.get('seat') === '1' ? 1 : 0;
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1], [String(seat)]);
    if (!this.timer) this.start(Math.min(200, Math.max(1, Number(url.searchParams.get('enemies') || 40))));
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  open() { return this.ctx.getWebSockets().filter((ws) => ws.readyState === WebSocket.OPEN); }

  start(enemies: number) {
    this.world = createWorld(enemies, (Date.now() & 0xffff) + 1);
    this.stats = { enemies, startedAt: Date.now(), ticks: 0, msgsIn: 0, msgsOut: 0, bytesOut: 0, maxGapMs: 0, gapsOver75ms: 0, gapsOver150ms: 0, lastTickAt: 0 };
    this.timer = setInterval(() => this.tick(), 50);
  }

  tick() {
    const now = Date.now(), s = this.stats;
    if (s.lastTickAt) { const gap = now - s.lastTickAt; if (gap > s.maxGapMs) s.maxGapMs = gap; if (gap > 75) s.gapsOver75ms++; if (gap > 150) s.gapsOver150ms++; }
    s.lastTickAt = now;
    step(this.world); s.ticks++;
    for (const ws of this.open()) {
      const seat = Number(this.ctx.getTags(ws)[0] ?? 0);
      const buf = encodeSnapshot(this.world, this.lastSeq[seat]);
      try { ws.send(buf); s.msgsOut++; s.bytesOut += buf.byteLength; } catch { /* socket closing */ }
    }
  }

  async webSocketMessage(ws: WebSocket, msg: ArrayBuffer | string) {
    if (typeof msg === 'string' || msg.byteLength < 7) return;
    const seat = Number(this.ctx.getTags(ws)[0] ?? 0);
    const inp = decodeLastInput(msg);
    this.world.heroes[seat].input = inp; this.lastSeq[seat] = inp.seq; this.stats.msgsIn++;
  }

  async webSocketClose(ws: WebSocket, code: number) {
    try { ws.close(code, 'bye'); } catch { /* already closed */ }
    if (this.open().length === 0 && this.timer) { clearInterval(this.timer); this.timer = null; }
  }
}

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const m = new URL(req.url).pathname.match(/^\/room\/([\w-]{1,64})/);
    if (!m) return new Response('you-or-me server spike');
    return env.ROOM.get(env.ROOM.idFromName(m[1])).fetch(req);
  },
};
