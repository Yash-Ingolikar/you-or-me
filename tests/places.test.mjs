// Checks the built arena GLBs the game will load: markers, instancing, triangle budget, material names.
// Run: YOM_PLACE_DIR=build/places node --test tests/places.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const DIR = process.env.YOM_PLACE_DIR || 'build/places';
const BUDGET = 300_000;          // arena share of the 350k PC scene budget; characters get the rest

function readGlb(path) {
  const b = readFileSync(path);
  assert.equal(b.readUInt32LE(0), 0x46546c67, 'not a GLB');
  const len = b.readUInt32LE(12);
  return { json: JSON.parse(b.subarray(20, 20 + len).toString('utf8')), bytes: b.length };
}

function triangles(json) {
  const meshTris = json.meshes.map(m => m.primitives.reduce((s, p) => s + (p.indices !== undefined ? json.accessors[p.indices].count : json.accessors[p.attributes.POSITION].count) / 3, 0));
  let total = 0;
  for (const n of json.nodes) {
    if (n.mesh === undefined) continue;
    const inst = n.extensions?.EXT_mesh_gpu_instancing;
    total += meshTris[n.mesh] * (inst ? json.accessors[inst.attributes.TRANSLATION].count : 1);
  }
  return total;
}

test('cubbon arena', { skip: !existsSync(join(DIR, 'cubbon.glb')) && `no ${DIR}/cubbon.glb (run blender/build_all.sh)` }, () => {
  const { json, bytes } = readGlb(join(DIR, 'cubbon.glb'));
  const names = new Set(json.nodes.map(n => n.name));
  for (const m of ['SPAWN_Ash', 'SPAWN_Ana', 'COLLIDERS', 'LAMPS', 'BOUNDS']) assert.ok(names.has(m), `marker ${m} missing`);
  assert.ok([...names].filter(n => /^GATE_\d+$/.test(n)).length >= 4, 'fewer than 4 enemy gates');
  const byName = Object.fromEntries(json.nodes.filter(n => n.extras).map(n => [n.name, n.extras]));
  const col = JSON.parse(byName.COLLIDERS.data);
  assert.ok(col.circles.length > 10 && col.boxes.length > 0, 'colliders look empty');
  for (const [x, z, r] of col.circles) assert.ok(Math.abs(x) <= 31 && Math.abs(z) <= 31 && r > 0 && r < 3, `odd collider ${x},${z},${r}`);
  assert.ok(JSON.parse(byName.LAMPS.data).length >= 20, 'too few lamps');
  assert.equal(byName.BOUNDS.play, 30, 'play area must match the server sim (ARENA = 30)');
  assert.ok(json.extensionsUsed?.includes('EXT_mesh_gpu_instancing'), 'props are not GPU-instanced');
  const mats = new Set(json.materials.map(m => m.name));
  for (const m of ['MI_Lamp_Glow', 'MI_Ground_Park', 'MI_Leaves', 'MI_Glasshouse_Glass']) assert.ok(mats.has(m), `material ${m} renamed or missing`);
  const tris = triangles(json);
  assert.ok(tris < BUDGET, `${tris} triangles is over the ${BUDGET} arena budget`);
  assert.ok(bytes < 8 * 1024 * 1024, `${(bytes / 1048576).toFixed(1)} MB is too big to stream`);
  console.log(`cubbon.glb: ${tris} triangles, ${(bytes / 1048576).toFixed(2)} MB, ${json.nodes.length} nodes, ${json.materials.length} materials`);
});
