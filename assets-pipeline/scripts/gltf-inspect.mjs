// Read glTF/GLB JSON without deps; print animations + skin joints summary as JSON.
import fs from 'node:fs';
function readJson(p) {
  const buf = fs.readFileSync(p);
  if (buf.readUInt32LE(0) === 0x46546c67) { // 'glTF'
    const len = buf.readUInt32LE(12);
    return JSON.parse(buf.subarray(20, 20 + len).toString('utf8'));
  }
  return JSON.parse(buf.toString('utf8'));
}
const out = {};
for (const p of process.argv.slice(2)) {
  const j = readJson(p);
  const nodes = j.nodes || [];
  const skins = (j.skins || []).map(s => s.joints.map(i => nodes[i].name));
  const anims = (j.animations || []).map(a => {
    let max = 0;
    for (const s of a.samplers) { const acc = j.accessors[s.input]; if (acc.max) max = Math.max(max, acc.max[0]); }
    return { name: a.name, sec: +max.toFixed(2) };
  });
  let tris = 0;
  for (const m of j.meshes || []) for (const pr of m.primitives) {
    if (pr.indices != null) tris += j.accessors[pr.indices].count / 3;
  }
  out[p] = { meshes: (j.meshes||[]).map(m=>m.name), materials: (j.materials||[]).map(m=>m.name), tris, skins, anims };
}
console.log(JSON.stringify(out));
