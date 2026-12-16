import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createWorld, step, EV_KILL } from '../src/sim.ts';
import { encodeSnapshot, decodeHead, encodeInputs, decodeLastInput } from '../src/codec.ts';

test('same seed gives the same world (deterministic)', () => {
  const a = createWorld(40, 7), b = createWorld(40, 7);
  for (let i = 0; i < 200; i++) { step(a); step(b); }
  assert.deepEqual(a.enemies.map((e) => [e.x, e.y, e.hp]), b.enemies.map((e) => [e.x, e.y, e.hp]));
});

test('enemies close in on the heroes', () => {
  const w = createWorld(40, 3);
  const avg = () => w.enemies.reduce((s, e) => s + Math.hypot(e.x, e.y), 0) / w.enemies.length;
  const before = avg();
  for (let i = 0; i < 60; i++) step(w);
  assert.ok(avg() < before - 5, `avg distance ${before.toFixed(1)} -> ${avg().toFixed(1)}`);
});

test('a firing hero kills enemies and kills are reported as events', () => {
  const w = createWorld(40, 5);
  let killEvents = 0;
  for (let i = 0; i < 400; i++) {
    for (const h of w.heroes) {
      const t = w.enemies.find((e) => e.respawn <= 0)!;
      h.input = { seq: i, mx: 0, my: 0, ax: t.x - h.x, ay: t.y - h.y, fire: true };
    }
    step(w);
    for (let k = 0; k < w.events.length; k += 3) if (w.events[k] === EV_KILL) killEvents++;
  }
  assert.ok(w.kills > 10, `kills ${w.kills}`);
  assert.equal(killEvents, w.kills);
});

test('snapshot and input codecs round-trip', () => {
  const w = createWorld(40, 9);
  for (let i = 0; i < 30; i++) step(w);
  const head = decodeHead(encodeSnapshot(w, 1234));
  assert.equal(head.tick, 30); assert.equal(head.ackSeq, 1234); assert.equal(head.entities, 42);
  const inp = decodeLastInput(encodeInputs([{ seq: 1, mx: 0, my: 0, ax: 0, ay: 0, fire: false }, { seq: 2, mx: 1, my: -0.5, ax: 0.25, ay: 1, fire: true }]));
  assert.deepEqual(inp, { seq: 2, mx: 1, my: -0.5, ax: 0.25, ay: 1, fire: true });
});
