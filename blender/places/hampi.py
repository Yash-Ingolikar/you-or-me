"""Hampi arena (Level 4): a ruined stone bazaar below the fort at dusk. A 60 x 60 m play area: long
colonnades of the old bazaar on the east and west, a pillared stone pavilion and the fort gate on a
raised plinth to the north, granite boulder hills all round, dead trees, torches.
Run: python -I places/hampi.py <out.glb>"""
import json
import math
import os
import random
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import bpy  # noqa: E402,F401
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import places as P  # noqa: E402
from places import G  # noqa: E402

OUT = sys.argv[-1] if sys.argv[-1].endswith(".glb") else "/tmp/hampi.glb"
PACKS = os.environ.get("YOM_PACKS", "/home/claude/packs")
RUINS = f"{PACKS}/ruins/Ultimate Modular Ruins Pack - Aug 2021/Blends"
NATURE = os.environ.get("YOM_NATURE", "/mnt/user-data/uploads/Claude blender/assets/nature/x/glTF")
T0 = time.time()
PLAY = 30.0
rng = random.Random(44)

bpy.ops.wm.read_factory_settings(use_empty=True)
root = P.scene_root("Hampi")
S = P.Scatter(root, chunk=24.0)
colliders = {"circles": [], "boxes": []}

dust = P.principled("MI_Hampi_Dust", (0.55, 0.42, 0.3), rough=0.95)
granite = P.principled("MI_Granite", (0.62, 0.47, 0.36), rough=0.85)
stone = P.principled("MI_Temple_Stone", (0.56, 0.5, 0.42), rough=0.9)
stone_d = P.principled("MI_Temple_Stone_Dark", (0.36, 0.31, 0.27), rough=0.9)
fire = P.principled("MI_Torch_Lamp_Glow", (1.0, 0.6, 0.2), rough=0.3, emission=(1.0, 0.45, 0.1), strength=1.0)
cloth = P.principled("MI_Bazaar_Cloth", (0.6, 0.12, 0.1), rough=0.8, cull=False)


def box(bm, center, size, mat=0, rot=0.0):
    m = Matrix.Translation(center) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Diagonal((*size, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = mat


def cyl(bm, base, r1, r2, h, segs=8, mat=0):
    m = Matrix.Translation(Vector(base) + Vector((0, 0, h / 2)))
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def ruin(name):
    t = P.load_blend(f"{RUINS}/{name}.blend", name)
    for i, m in enumerate(t.data.materials):  # one warm granite look for the whole pack
        if m and (m.name.startswith("Main") or m.name.startswith("Stone")):
            t.data.materials[i] = stone
        elif m and m.name.startswith("Highlights"):
            t.data.materials[i] = stone_d
    return t


def nat(name):
    return P.load_gltf(f"{NATURE}/{name}.gltf", name)


# ------------------------------------------------------------------ ground and the boulder hills
def hills(x, z):
    d = max(abs(x), abs(z)) - (PLAY + 4.0)
    return 0.0 if d <= 0 else min(d, 45.0) * 0.3


# build 19: a painted ground instead of flat dust: warm sand with wind ripples and pale drifts, packed dirt
# with cracks, grit, and the old bazaar street of worn granite slabs half buried in sand down the middle
import numpy as np  # noqa: E402
FAST = os.environ.get("YOM_FAST") == "1"


def paint(X, Z):
    big = P.fbm(X, Z, 0.03, 4, 1)
    mid = P.fbm(X, Z, 0.12, 3, 2)
    fine = P.noise(X, Z, 7.0, 3)
    fine2 = P.noise(X, Z, 19.0, 4)
    col = P.mix((0.6, 0.44, 0.3), (0.77, 0.61, 0.43), P.smoothstep(0.25, 0.75, big))
    dirt = P.smoothstep(0.55, 0.7, P.fbm(X, Z, 0.07, 3, 7))
    col = P.mix(col, (0.45, 0.32, 0.22), dirt * 0.75)
    crack = (1 - P.smoothstep(0.0, 0.012, np.abs(P.fbm(X, Z, 0.8, 2, 11) - 0.5))) * dirt
    crack = np.maximum(crack, (1 - P.smoothstep(0.0, 0.01, np.abs(P.noise(X, Z, 2.3, 12) - 0.5))) * dirt * 0.6)
    col = P.mix(col, (0.3, 0.2, 0.13), crack * 0.5)
    loose = (1 - dirt) * P.smoothstep(0.3, 0.6, big)
    u = X * 0.98 + Z * 0.2 + (mid - 0.5) * 3.0           # ripples across the wind (it blows from the west)
    rip = np.sin(u * 2 * np.pi / 0.55)
    col *= (1.0 + rip * 0.07 * loose)[..., None]
    streak = P.smoothstep(0.58, 0.85, P.fbm(X * 0.3, Z * 1.8, 0.22, 3, 13))
    col = P.mix(col, (0.86, 0.72, 0.54), streak * loose * 0.5)
    col = P.mix(col, (0.3, 0.23, 0.18), P.smoothstep(0.8, 0.9, fine2) * 0.55)
    col = P.mix(col, (0.9, 0.8, 0.64), P.smoothstep(0.86, 0.94, P.noise(X, Z, 31.0, 5)) * 0.45)
    col *= (0.9 + 0.2 * fine)[..., None]
    # the bazaar street: granite slabs in offset rows, joints dark, sand drifted over parts of it
    edge = 4.6 + (mid - 0.5) * 2.4
    road = (1 - P.smoothstep(edge - 0.5, edge + 0.5, np.abs(X))) * (Z > -34.0)
    row = np.floor(Z / 1.1)
    off = (row % 2) * 0.8
    cx = np.floor((X + off) / 1.6)
    joint = (np.abs((X + off) / 1.6 - np.round((X + off) / 1.6)) < 0.035) | (np.abs(Z / 1.1 - np.round(Z / 1.1)) < 0.05)
    slab = P.mix((0.5, 0.43, 0.35), (0.66, 0.57, 0.47), P.noise(cx, row, 1.0, 17)) * (0.92 + 0.12 * fine2)[..., None]
    slab = np.where(joint[..., None], slab * np.float32(0.6), slab)
    buried = P.smoothstep(0.5, 0.72, P.fbm(X, Z, 0.18, 3, 19))
    col = P.mix(col, slab, road * (1 - buried * 0.85))
    return np.clip(col, 0, 1).astype(np.float32)


grounds = []
for name, half, step, res, hole in (("Ground_In", 36.0, 1.5, 1024 if FAST else 2048, None), ("Ground_Out", 96.0, 3.0, 512 if FAST else 1024, 36.0)):
    ob = P.ground_grid(name, half, step, half, hole=hole, height=hills)
    ob.parent = root
    ob.data.materials.append(P.principled("MI_Hampi_" + name, rough=0.95))
    X, Z = P.texel_grid(res, half)
    grounds.append((ob, paint(X, Z)))
rocks = [nat(f"Rock_Medium_{i}") for i in (1, 2, 3)]
for t in rocks:
    for i in range(len(t.data.materials)):
        t.data.materials[i] = granite
pts = P.poisson(rng, 70, lambda: (rng.uniform(-90, 90), rng.uniform(-90, 90)),
                lambda x, z: PLAY + 3.0 < max(abs(x), abs(z)) < 90 and not (abs(x) < 12 and z < -30), 6.0)
for i, (x, z) in enumerate(pts):  # piled granite boulders, the Hampi landscape
    s = rng.uniform(2.5, 6.5) * (1.0 + (max(abs(x), abs(z)) - PLAY) / 60.0)
    S.add("Boulder", rocks[i % 3], x, z, rot=rng.uniform(0, 6.3), scale=s, y=hills(x, z) - 0.5)
for i, (x, z, s) in enumerate(((-15.0, 12.0, 1.5), (16.0, 16.0, 1.3), (-4.0, -12.0, 1.1), (12.0, -4.0, 1.0),
                               (-20.0, -6.0, 1.2))):  # cover inside the arena
    S.add("Boulder", rocks[i % 3], x, z, rot=rng.uniform(0, 6.3), scale=s, y=-0.3)
    colliders["circles"].append([x, z, 1.45 * s])
pebbles = [nat(f"Pebble_Round_{i}") for i in (1, 2, 3)]
for t in pebbles:
    for i in range(len(t.data.materials)):
        t.data.materials[i] = granite
pp = P.poisson(rng, 160, lambda: (rng.uniform(-PLAY, PLAY), rng.uniform(-PLAY, PLAY)),
               lambda x, z: not (abs(x) < 3 and abs(z - 4) < 3), 2.2)
for i, (x, z) in enumerate(pp):  # loose stones and rubble on the dusty ground (walk-over, no colliders)
    S.add("Pebble", pebbles[i % 3], x, z, rot=rng.uniform(0, 6.3), scale=rng.uniform(0.8, 2.2), y=-0.05)

# ------------------------------------------------------------------ the bazaar colonnades east and west
column = ruin("Column_Round")


def build_beam(bm):  # flat stone beams and roof slabs over the colonnade
    box(bm, G(0, 0, 4.15), (5.0, 3.0, 0.3), 0)
    box(bm, G(0, 0, 0.12), (5.0, 3.0, 0.24), 1)
beam = P.mesh_template("ColonnadeSlab", build_beam, [stone, stone_d])
for side in (-1, 1):
    x0 = side * 27.0
    for k in range(-5, 6):
        z = k * 5.0
        if side > 0 and abs(z) < 4:   # leave the gate gaps open (east and west, z ~ 0 and z ~ 15 on the west)
            continue
        if side < 0 and abs(z - 15.0) < 4:
            continue
        for dx in (-1.4, 1.4):
            S.add("Column", column, x0 + dx, z)
        S.add("Slab", beam, x0, z, rot=math.pi / 2)
        colliders["boxes"].append([x0, z, 1.6, 2.5, 0.0])

# ------------------------------------------------------------------ the fort gate and the pavilion to the north
def build_fort(bm):
    box(bm, G(0, -40.0, 1.0), (70.0, 10.0, 2.0), 0)           # plinth
    for x in (-24.0, -12.0, 12.0, 24.0):
        box(bm, G(x, -43.0, 6.0), (12.0, 4.0, 10.0), 0)       # fort wall
        for c in range(-2, 3):
            box(bm, G(x + c * 2.4, -41.2, 11.6), (1.2, 0.8, 1.2), 0)  # merlons
    for s in range(4):                                         # steps up the plinth
        box(bm, G(0, -35.0 + s * 0.6, 0.25 + s * 0.5), (12.0, 0.6, 0.5), 0)
fort = P.mesh_template("Fort", build_fort, [stone, stone_d, P.principled("MI_Gate_Dark", (0.02, 0.015, 0.01), rough=1.0)])
P.place(root, fort, "Fort", 0, 0)

# build 19: the temple gateway tower (Virupaksha-like) over the fort gate, and the stone chariot
import hampi_landmarks as HL  # noqa: E402
import mumbai_props as MP  # noqa: E402
stucco = P.principled("MI_Gopuram_Stucco", (0.78, 0.71, 0.6), rough=0.9)
stucco_d = P.principled("MI_Gopuram_Shade", (0.55, 0.49, 0.42), rough=0.9)
gold = P.principled("MI_Gopuram_Gold", (0.95, 0.7, 0.25), rough=0.35, metal=0.9)
gate_dark = P.principled("MI_Gopuram_Dark", (0.03, 0.025, 0.02), rough=1.0)
gopuram = P.mesh_template("Gopuram", HL.build_gopuram, [stone, gate_dark, stucco, stucco_d, gold])
P.place(root, gopuram, "Gopuram", 0, -45.0, rot=MP.face(0, 1), y=2.0)
chariot = P.mesh_template("StoneChariot", HL.build_chariot, [granite, stone_d, gold])
P.place(root, chariot, "StoneChariot", 11.0, -14.0, rot=MP.face(-0.25, 1.0))
colliders["boxes"].append([11.0, -14.0, 3.2, 4.3, round(MP.face(-0.25, 1.0), 3)])


def build_pavilion(bm):  # a pillared open hall with a stepped roof (our own design)
    box(bm, G(0, 0, 0.4), (10.0, 8.0, 0.8), 0)
    for x in (-4.0, -1.35, 1.35, 4.0):
        for z in (-3.0, 0.0, 3.0):
            box(bm, G(x, z, 2.4), (0.55, 0.55, 3.2), 1)
    box(bm, G(0, 0, 4.25), (10.6, 8.6, 0.5), 0)
    box(bm, G(0, 0, 4.85), (8.0, 6.0, 0.7), 0)
    box(bm, G(0, 0, 5.5), (5.0, 3.6, 0.6), 0)
    cyl(bm, G(0, 0, 5.8), 1.2, 0.2, 1.6, 8, 1)
pavilion = P.mesh_template("Pavilion", build_pavilion, [stone, stone_d])
for x in (-17.0, 17.0):
    P.place(root, pavilion, f"Pavilion_{x:.0f}", x, -26.0)
    colliders["boxes"].append([x, -26.0, 5.0, 4.0, 0.0])

for name, x, z, rot in (("Arch_Round", -8.0, 25.0, 0.0), ("Arch_Round", 8.0, 25.0, 0.0), ("Wall_Broken", -23.0, 25.0, 0.2),
                        ("Wall_Broken", 22.0, -15.0, 1.4), ("Wall_Broken", -21.0, -17.0, 0.6)):
    t = ruin(name)
    P.place(root, t, f"{name}_{x:.0f}_{z:.0f}", x, z, rot=rot, scale=1.3)
    colliders["circles"].append([x, z, 1.4]) if name == "Wall_Broken" else colliders["boxes"].append([x, z, 2.0, 0.4, rot])
pot = ruin("Pot2_Broken")
for x, z in ((-9.0, 4.0), (6.0, 9.0), (-3.0, 20.0), (19.0, 6.0)):
    S.add("Pot", pot, x, z, rot=rng.uniform(0, 6.3))

# ------------------------------------------------------------------ dead trees, bazaar awnings, torches
dead = [nat(f"DeadTree_{i}") for i in (1, 3, 5)]
for i, (x, z) in enumerate(((-38.0, 8.0), (40.0, -4.0), (-36.0, 34.0), (35.0, 30.0), (-10.0, 40.0), (14.0, 42.0))):
    S.add("DeadTree", dead[i % 3], x, z, rot=rng.uniform(0, 6.3), scale=0.9, y=hills(x, z) - 0.2)


def build_awning(bm):
    for z in (-20.0, -10.0, 10.0, 20.0):
        for side in (-1, 1):
            box(bm, G(side * 24.6, z, 2.9), (1.6, 3.8, 0.06), 0, rot=0.0)
awnings = P.mesh_template("Awnings", build_awning, [cloth])
P.place(root, awnings, "Awnings", 0, 0)

torch_posts = [(-8.0, -31.0), (8.0, -31.0), (-23.0, 8.0), (23.0, 8.0), (-23.0, -8.0), (23.0, -8.0), (-6.0, 27.0), (6.0, 27.0)]


def build_torches(bm):
    for x, z in torch_posts:
        cyl(bm, G(x, z, 0), 0.12, 0.08, 2.6, 6, 0)
        cyl(bm, G(x, z, 2.6), 0.22, 0.3, 0.3, 8, 0)
        cyl(bm, G(x, z, 2.9), 0.2, 0.02, 0.5, 6, 1)
torches = P.mesh_template("Torches", build_torches, [stone_d, fire])
P.place(root, torches, "Torches", 0, 0)
for x, z in torch_posts:
    colliders["circles"].append([x, z, 0.25])

# ------------------------------------------------------------------ build 19: bake soft shade into the painted ground
for ob, col in grounds:
    res = col.shape[0] // (2 if col.shape[0] > 1024 else 1)
    ao = P.bake_ao(ob, res, distance=6.0, samples=8 if FAST else 20)
    k = col.shape[0] // res
    ao = np.repeat(np.repeat(ao, k, 0), k, 1)
    pad = np.pad(ao, 1, mode="edge")
    ao = sum(pad[1 + dy:1 + dy + ao.shape[0], 1 + dx:1 + dx + ao.shape[1]] for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9
    img = P.save_image("T_" + ob.name, col * (0.4 + 0.6 * np.clip(ao, 0, 1) ** 0.8)[..., None])
    mat = ob.data.materials[0]
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

# ------------------------------------------------------------------ markers for the game
P.marker(root, "SPAWN_Ash", -0.7, 4.0, facing=0)
P.marker(root, "SPAWN_Ana", 0.7, 4.0, facing=0)
gates = [(0.0, -33.0), (29.5, 0.0), (-29.5, 15.0), (-14.0, 31.0), (14.0, 31.0)]
for i, (gx, gz) in enumerate(gates):
    P.marker(root, f"GATE_{i}", gx, gz, width=4.0)
P.marker(root, "PUZZLE", 0.0, -24.0)
P.marker(root, "COLLIDERS", 0, 0, data=colliders)
P.marker(root, "BOUNDS", 0, 0, play=PLAY, fence=PLAY + 1.0)

tris = S.tris + sum(P.tri_count_mesh(o.data) for o in root.children_recursive if o.type == "MESH" and o.parent == root)
P.export_place(OUT, root)
print(f"TRIS {tris}")
print(json.dumps({"counts": S.count, "colliders": {k: len(v) for k, v in colliders.items()}, "gates": len(gates),
                  "seconds": round(time.time() - T0)}))
