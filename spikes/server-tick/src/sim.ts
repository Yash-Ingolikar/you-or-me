// THROWAWAY SPIKE (Gate 2). A horde tick shaped like the real game's server loop:
// 2 heroes driven by inputs, N enemies that chase, separate and attack, hero shots,
// hits, kills, respawns and potion drops. Pure TypeScript, no I/O, deterministic.

export const TICK_HZ = 20;
export const DT = 1 / TICK_HZ;
export const ARENA = 30; // half-size in metres (60 x 60 m arena)
const CELL = 2;
const GRID = (ARENA * 2) / CELL; // 30 x 30 cells

export interface Input { seq: number; mx: number; my: number; ax: number; ay: number; fire: boolean }
export interface Hero { id: number; x: number; y: number; hp: number; fireCd: number; input: Input; dmg: number }
export interface Enemy { id: number; kind: number; x: number; y: number; hp: number; atkCd: number; respawn: number }
export interface Shot { x: number; y: number; vx: number; vy: number; ttl: number; owner: number }

export const EV_HIT = 1, EV_KILL = 2, EV_HERO_HURT = 3, EV_POTION = 4;

export interface World {
  tick: number; seed: number;
  heroes: Hero[]; enemies: Enemy[]; shots: Shot[];
  events: number[]; // flat [type, a, b] triples for this tick
  kills: number; potions: number;
  head: Int32Array; next: Int32Array; // spatial grid of enemies
}

const SPEED = [2.6, 3.6, 5.2]; // walker, runner, dog (m/s)
const HP = [60, 40, 30];

export function rand(w: World): number { // mulberry32
  let t = (w.seed = (w.seed + 0x6d2b79f5) | 0);
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}

function edgeSpawn(w: World, e: Enemy) {
  const a = rand(w) * Math.PI * 2;
  e.x = Math.cos(a) * (ARENA - 1); e.y = Math.sin(a) * (ARENA - 1);
  e.hp = HP[e.kind]; e.atkCd = 0; e.respawn = 0;
}

export function createWorld(enemyCount: number, seed = 1): World {
  const w: World = {
    tick: 0, seed, shots: [], events: [], kills: 0, potions: 0,
    heroes: [0, 1].map((id) => ({ id, x: id ? 2 : -2, y: 0, hp: 100, fireCd: 0, dmg: 0,
      input: { seq: 0, mx: 0, my: 0, ax: 1, ay: 0, fire: false } })),
    enemies: [], head: new Int32Array(GRID * GRID), next: new Int32Array(enemyCount),
  };
  for (let i = 0; i < enemyCount; i++) {
    const e: Enemy = { id: 100 + i, kind: i % 3, x: 0, y: 0, hp: 0, atkCd: 0, respawn: 0 };
    edgeSpawn(w, e); w.enemies.push(e);
  }
  return w;
}

const cellOf = (v: number) => Math.min(GRID - 1, Math.max(0, Math.floor((v + ARENA) / CELL)));
const clamp = (v: number) => Math.max(-ARENA, Math.min(ARENA, v));

function buildGrid(w: World) {
  w.head.fill(-1);
  const es = w.enemies;
  for (let i = 0; i < es.length; i++) {
    const e = es[i];
    if (e.respawn > 0) continue;
    const c = cellOf(e.y) * GRID + cellOf(e.x);
    w.next[i] = w.head[c]; w.head[c] = i;
  }
}

export function step(w: World): void {
  w.tick++; w.events.length = 0;
  // Heroes: move from input, fire along aim.
  for (const h of w.heroes) {
    const m = Math.hypot(h.input.mx, h.input.my) || 1;
    h.x = clamp(h.x + (h.input.mx / m) * 5 * DT * (h.input.mx || h.input.my ? 1 : 0));
    h.y = clamp(h.y + (h.input.my / m) * 5 * DT * (h.input.mx || h.input.my ? 1 : 0));
    h.fireCd -= DT;
    if (h.input.fire && h.fireCd <= 0 && h.hp > 0) {
      const a = Math.hypot(h.input.ax, h.input.ay) || 1;
      w.shots.push({ x: h.x, y: h.y, vx: (h.input.ax / a) * 30, vy: (h.input.ay / a) * 30, ttl: 1, owner: h.id });
      h.fireCd = 0.15;
    }
    if (h.hp <= 0) { h.hp = 100; h.x = h.id ? 2 : -2; h.y = 0; } // spike: instant respawn
  }
  buildGrid(w);
  // Enemies: chase nearest hero, separate from neighbours, attack in range.
  const es = w.enemies;
  for (let i = 0; i < es.length; i++) {
    const e = es[i];
    if (e.respawn > 0) { e.respawn -= DT; if (e.respawn <= 0) edgeSpawn(w, e); continue; }
    let best = w.heroes[0], bd = Infinity;
    for (const h of w.heroes) { const d = (h.x - e.x) ** 2 + (h.y - e.y) ** 2; if (d < bd) { bd = d; best = h; } }
    const d = Math.sqrt(bd) || 1;
    let dx = (best.x - e.x) / d, dy = (best.y - e.y) / d;
    const cx = cellOf(e.x), cy = cellOf(e.y);
    for (let gy = Math.max(0, cy - 1); gy <= Math.min(GRID - 1, cy + 1); gy++)
      for (let gx = Math.max(0, cx - 1); gx <= Math.min(GRID - 1, cx + 1); gx++)
        for (let j = w.head[gy * GRID + gx]; j !== -1; j = w.next[j]) {
          if (j === i) continue;
          const o = es[j], sx = e.x - o.x, sy = e.y - o.y, s2 = sx * sx + sy * sy;
          if (s2 < 0.81 && s2 > 1e-6) { const s = Math.sqrt(s2); dx += (sx / s) * (0.9 - s) * 2; dy += (sy / s) * (0.9 - s) * 2; }
        }
    const n = Math.hypot(dx, dy) || 1;
    e.atkCd -= DT;
    if (d < 1.1) {
      if (e.atkCd <= 0) { best.hp -= 4; e.atkCd = 1; w.events.push(EV_HERO_HURT, best.id, e.id); }
    } else {
      e.x = clamp(e.x + (dx / n) * SPEED[e.kind] * DT); e.y = clamp(e.y + (dy / n) * SPEED[e.kind] * DT);
    }
  }
  buildGrid(w);
  // Shots: sub-stepped so fast bullets can't skip an enemy.
  let k = 0;
  for (const s of w.shots) {
    let alive = true;
    for (let sub = 0; sub < 3 && alive; sub++) {
      s.x += (s.vx * DT) / 3; s.y += (s.vy * DT) / 3;
      const cx = cellOf(s.x), cy = cellOf(s.y);
      for (let gy = Math.max(0, cy - 1); gy <= Math.min(GRID - 1, cy + 1) && alive; gy++)
        for (let gx = Math.max(0, cx - 1); gx <= Math.min(GRID - 1, cx + 1) && alive; gx++)
          for (let j = w.head[gy * GRID + gx]; j !== -1; j = w.next[j]) {
            const e = es[j];
            if (e.respawn > 0) continue;
            if ((e.x - s.x) ** 2 + (e.y - s.y) ** 2 < 0.36) {
              e.hp -= 20; w.heroes[s.owner].dmg += 20; alive = false;
              w.events.push(EV_HIT, s.owner, e.id);
              if (e.hp <= 0) {
                e.respawn = 2; w.kills++; w.events.push(EV_KILL, s.owner, e.id);
                if (rand(w) < 0.1) { w.potions++; w.events.push(EV_POTION, Math.round(e.x), Math.round(e.y)); }
              }
              break;
            }
          }
    }
    s.ttl -= DT;
    if (alive && s.ttl > 0 && Math.abs(s.x) < ARENA && Math.abs(s.y) < ARENA) w.shots[k++] = s;
  }
  w.shots.length = k;
}
