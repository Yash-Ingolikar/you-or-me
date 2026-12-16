// THROWAWAY SPIKE (Gate 2). Binary snapshot: header + 8 bytes per entity + events.
import type { World } from './sim.ts';

// Layout: u32 tick | u16 ackSeq | u16 entityCount | u16 shotCount | u16 eventCount
//         entities: u16 id, i16 x*100, i16 y*100, u8 hp, u8 flags
//         shots:    i16 x*100, i16 y*100
//         events:   u8 type, u16 a, u16 b
export function encodeSnapshot(w: World, ackSeq: number): ArrayBuffer {
  const live = w.enemies.filter((e) => e.respawn <= 0);
  const n = 2 + live.length, ev = w.events.length / 3;
  const buf = new ArrayBuffer(12 + n * 8 + w.shots.length * 4 + ev * 5);
  const v = new DataView(buf);
  v.setUint32(0, w.tick, true); v.setUint16(4, ackSeq & 0xffff, true);
  v.setUint16(6, n, true); v.setUint16(8, w.shots.length, true); v.setUint16(10, ev, true);
  let o = 12;
  for (const h of w.heroes) { v.setUint16(o, h.id, true); v.setInt16(o + 2, Math.round(h.x * 100), true); v.setInt16(o + 4, Math.round(h.y * 100), true); v.setUint8(o + 6, Math.max(0, h.hp)); v.setUint8(o + 7, 1); o += 8; }
  for (const e of live) { v.setUint16(o, e.id, true); v.setInt16(o + 2, Math.round(e.x * 100), true); v.setInt16(o + 4, Math.round(e.y * 100), true); v.setUint8(o + 6, Math.max(0, e.hp)); v.setUint8(o + 7, e.kind << 1); o += 8; }
  for (const s of w.shots) { v.setInt16(o, Math.round(s.x * 100), true); v.setInt16(o + 2, Math.round(s.y * 100), true); o += 4; }
  for (let i = 0; i < w.events.length; i += 3) { v.setUint8(o, w.events[i]); v.setUint16(o + 1, w.events[i + 1] & 0xffff, true); v.setUint16(o + 3, w.events[i + 2] & 0xffff, true); o += 5; }
  return buf;
}

export interface SnapshotHead { tick: number; ackSeq: number; entities: number; shots: number; events: number }
export function decodeHead(buf: ArrayBuffer): SnapshotHead {
  const v = new DataView(buf);
  return { tick: v.getUint32(0, true), ackSeq: v.getUint16(4, true), entities: v.getUint16(6, true), shots: v.getUint16(8, true), events: v.getUint16(10, true) };
}

// Input batch from a player: u16 seq, i8 mx, i8 my, i8 ax, i8 ay, u8 fire  (7 bytes per frame)
export function encodeInputs(frames: { seq: number; mx: number; my: number; ax: number; ay: number; fire: boolean }[]): ArrayBuffer {
  const buf = new ArrayBuffer(frames.length * 7), v = new DataView(buf);
  frames.forEach((f, i) => { const o = i * 7; v.setUint16(o, f.seq & 0xffff, true); v.setInt8(o + 2, Math.round(f.mx * 100)); v.setInt8(o + 3, Math.round(f.my * 100)); v.setInt8(o + 4, Math.round(f.ax * 100)); v.setInt8(o + 5, Math.round(f.ay * 100)); v.setUint8(o + 6, f.fire ? 1 : 0); });
  return buf;
}
export function decodeLastInput(buf: ArrayBuffer) {
  const v = new DataView(buf), o = buf.byteLength - 7;
  return { seq: v.getUint16(o, true), mx: v.getInt8(o + 2) / 100, my: v.getInt8(o + 3) / 100, ax: v.getInt8(o + 4) / 100, ay: v.getInt8(o + 5) / 100, fire: v.getUint8(o + 6) === 1 };
}
