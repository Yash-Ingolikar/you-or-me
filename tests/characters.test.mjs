// Checks the built character GLBs: skeleton, clips, triangle budget, material names.
// Run after blender/build_all.sh:  node --test tests/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const DIR = process.env.YOM_CHAR_DIR || path.join(import.meta.dirname, '..', 'build', 'characters');
const read = (f) => { const b = fs.readFileSync(f); const l = b.readUInt32LE(12); return JSON.parse(b.subarray(20, 20 + l).toString()); };
const tris = (j) => j.meshes.flatMap((m) => m.primitives).reduce((s, p) => s + j.accessors[p.indices].count / 3, 0);

const HERO = ['Idle_Loop', 'Walk_Loop', 'Jog_Fwd_Loop', 'Sprint_Loop', 'Roll', 'Pistol_Aim_Neutral', 'Pistol_Shoot', 'Sword_Attack', 'Spell_Simple_Shoot', 'Hit_Chest', 'Death01'];
const expect = {
  ash: { clips: HERO, mats: ['MI_Ash_Jacket', 'MI_Ash_Hair'] },
  ana: { clips: HERO, mats: ['MI_Ana_Kurta', 'MI_Ana_Scarf', 'MI_Ana_Hair'] },
  zombie_jogger: { clips: ['Zombie_Idle_Loop', 'Zombie_Walk_Fwd_Loop', 'Zombie_Scratch', 'Death01'], mats: ['MI_ZombieJogger_Skin', 'MI_Zombie_Eyes'] },
  thief: { clips: ['Idle_Loop', 'Sprint_Loop', 'Crouch_Fwd_Loop', 'Punch_Jab', 'Death01'], mats: ['MI_Thief_Hoodie', 'MI_Thief_Bag'] },
};

for (const [name, e] of Object.entries(expect)) {
  test(`${name}.glb`, () => {
    const j = read(path.join(DIR, `${name}.glb`));
    assert.equal(j.skins.length, 1, 'one shared skin');
    assert.equal(j.skins[0].joints.length, 65, 'the 65-bone library skeleton');
    const clips = j.animations.map((a) => a.name);
    for (const c of e.clips) assert.ok(clips.includes(c), `clip ${c} present (got ${clips.join(', ')})`);
    for (const a of j.animations) assert.ok(a.channels.length >= 60, `${a.name} animates the whole body`);
    const mats = j.materials.map((m) => m.name);
    for (const m of e.mats) assert.ok(mats.includes(m), `material ${m} kept`);
    assert.ok(tris(j) < 25000, `under 25k triangles before optimisation (got ${tris(j)})`);
  });
}
