"""Manali, "The cave trap": the story scene before stage 2 of level 3.

A quiet camp above Manali, a blizzard that puts the fire out, a green light in the cave, the masked man's ice
trap, and one hero shoving the other clear. Either hero can be the one who is caught (the game picks).

  python cutscenes/manali_trap.py --out DIR [--trapped ana|ash] [--from F] [--to F] [--step N] [--shot N] [--scale 1.0] [--samples 24]
"""
import argparse
import json
import math
import os
import random
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from bpy_extras.object_utils import world_to_camera_view  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import film as F  # noqa: E402
from film import mix, smooth  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("--out", required=True)
ap.add_argument("--trapped", default="ana", choices=("ana", "ash"))
ap.add_argument("--from", dest="f0", type=int, default=0)
ap.add_argument("--to", dest="f1", type=int, default=10 ** 6)
ap.add_argument("--step", type=int, default=1)
ap.add_argument("--frames", default="")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--samples", type=int, default=24)
A = ap.parse_args()

# ------------------------------------------------------------------ the script: shots and lines (seconds)
SHOTS = [("camp_wide", 5.0), ("camp_two", 7.6), ("fire_out", 3.0), ("green_light", 4.4), ("walk_in", 4.2), ("masked_man", 5.0),
         ("ceiling", 1.4), ("shove", 2.8), ("ice_wall", 3.0), ("hands", 9.6), ("wolves", 2.8), ("stand", 4.6)]
T, S = ("Ana", "Ash") if A.trapped == "ana" else ("Ash", "Ana")   # T is caught, S is shoved clear
HER = "her" if T == "Ana" else "him"
LINES = [  # shot, start, end, who, words
    ("camp_two", 0.5, 4.2, T, "When this is over, let's come back here. Just chai and this fire."),
    ("camp_two", 4.6, 7.3, S, "Just the two of us. Promise."),
    ("green_light", 1.3, 4.2, T, "That green light in the cave... it's him."),
    ("masked_man", 0.8, 4.4, "Man", "Two of you. How sweet. I only need one."),
    ("shove", 0.15, 1.1, T, f"{S.upper()}, MOVE!"),
    ("ice_wall", 1.2, 2.9, S, f"{T.upper()}!"),
    ("hands", 0.8, 3.5, T, "I'm okay. I just... can't get out."),
    ("hands", 3.9, 6.3, S, "Then I'm not leaving."),
    ("hands", 6.7, 9.3, T, "You or me, remember? It was my turn."),
    ("stand", 1.3, 4.2, S, f"You want {HER}? You go through me."),
]
START = {}
_t = 0.0
for n, d in SHOTS:
    START[n] = (_t, d)
    _t += d
TOTAL = int(round(_t * F.FPS))

# ------------------------------------------------------------------ build
T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cam = F.setup((int(1280 * A.scale), int(720 * A.scale)), A.samples)
CLIPS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sitting_Idle_Loop", "Hit_Knockback", "Punch_Cross", "Pistol_Idle_Loop", "Hit_Chest"]
ana = F.Actor("characters/ana_manali.glb", CLIPS, "Ana")
ash = F.Actor("characters/ash_manali.glb", CLIPS, "Ash")
man = F.Actor("characters/villain.glb", ["Idle_Loop", "Spell_Simple_Shoot", "Walk_Loop"], "Man")
wolves = [F.Actor("characters/wolf.gltf", ["Walk", "Idle_2_HeadLow"], f"Wolf{i}") for i in range(3)]
F.dress(ana, ash, man)
for w in wolves:
    for o in w.meshes:
        for i, m in enumerate(o.data.materials):
            if m.name.startswith("Eyes"):
                o.data.materials[i] = F.mat("WolfEye", (0, 0, 0), 1, emit=(0.75, 0.25, 1.0), strength=5)
            elif m.name.startswith("Main"):
                o.data.materials[i] = F.mat("WolfFur", (0.035, 0.035, 0.05), 0.9)
WHO = {"Ana": ana, "Ash": ash, "Man": man}
tr, sv = WHO[T], WHO[S]
R = random.Random(4)

M = {
    "snow": F.mat("SnowGround", (0.78, 0.84, 0.94), 0.75, bump=0.35, bump_scale=3.0, sss=0.0),
    "rock": F.mat("Rock", (0.17, 0.18, 0.22), 0.9, bump=0.7, bump_scale=2.2, vary=0.35),
    "wood": F.mat("Wood", (0.20, 0.11, 0.055), 0.9, bump=0.6, bump_scale=14, vary=0.4),
    "char": F.mat("Char", (0.02, 0.016, 0.014), 1.0),
    "stone": F.mat("Stone", (0.24, 0.23, 0.24), 0.95, bump=0.5, bump_scale=8, vary=0.25),
    "steel": F.mat("Steel", (0.6, 0.6, 0.62), 0.3, 1.0),
    "bulb": F.mat("Bulb", (0, 0, 0), 1, emit=(1.0, 0.62, 0.25), strength=16),
    "star": F.mat("Star", (0, 0, 0), 1, emit=(0.8, 0.88, 1.0), strength=3.0),
    "cavefloor": F.mat("CaveFloor", (0.42, 0.52, 0.66), 0.35, bump=0.35, bump_scale=2.5, vary=0.2),
    "powder": F.mat("Powder", (0.86, 0.92, 1.0), 0.9),
}
M["star"]["film_nofog"] = True
ICE, ICE_CLEAR = F.ice_mat("Ice", 0.55), F.ice_mat("IceClear", 0.88)
CAMP, CAVE = [], []


def keep(lst, *os_):
    lst += os_
    return os_[0]


# ---- the camp, a clearing at the origin
def ground_h(x, y):
    d = max(0.0, math.hypot(x, y) - 3.6)
    return 0.10 * noise.noise(Vector((x * .5, y * .5, 0))) * min(1, d) + min(d, 30) * 0.035 * (1 + noise.noise(Vector((x * .11, y * .11, 4))))


bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=150, y_segments=150, size=42)
for v in bm.verts:
    v.co.z = ground_h(v.co.x, v.co.y)
keep(CAMP, F.obj("Snowfield", bm, M["snow"], True))

bm = bmesh.new()  # the log they sit on
F.tube(bm, [(-0.95 + i * 0.19, 0.20 + 0.02 * math.sin(i), 0.23 + 0.01 * math.cos(i * 2)) for i in range(11)], [0.17 + 0.012 * math.sin(i * 1.7) for i in range(11)], 14)
keep(CAMP, F.obj("Log", bm, M["wood"], True))
FIRE = Vector((0.0, -1.55, 0.06))
for i in range(11):
    a = i / 11 * math.tau
    keep(CAMP, F.rock(f"RingStone{i}", i + 3, (0.12, 0.10, 0.085), M["stone"], 2, 0.3, False, (math.cos(a) * 0.46, FIRE.y + math.sin(a) * 0.46, 0.05)))
bm = bmesh.new()
for i in range(6):
    a = i / 6 * math.tau + 0.3
    F.tube(bm, [(math.cos(a) * 0.32, FIRE.y + math.sin(a) * 0.32, 0.05), (math.cos(a) * -0.04, FIRE.y - math.sin(a) * 0.04, 0.30)], 0.035, 7)
keep(CAMP, F.obj("FireLogs", bm, M["char"]))
fire = F.Fire("CampFire", 0.42, 22, 2, 170)
CAMP += [o[0] for o in fire.o + fire.sparks] + [fire.light]


def dome_tent(x, y, rot, col, r=1.15, lit=1.0):
    m = F.mat(f"Tent{x}", col, 0.7, emit=[c * 0.9 for c in col], strength=0.55 * lit, bump=0.1)
    d = F.mat(f"TentDoor{x}", (0.9, 0.6, 0.3), 0.8, emit=(1.0, 0.55, 0.2), strength=1.6 * lit)
    seam = F.mat(f"TentPole{x}", (0.1, 0.1, 0.12), 0.5)
    bm = bmesh.new()
    n, k = 48, 14
    rings = []
    for j in range(k + 1):
        a = j / k * math.pi / 2
        ring = []
        for i in range(n):
            b = i / n * math.tau
            sag = 1 - 0.045 * abs(math.sin(b * 2)) ** 0.7 * math.sin(a * 2)
            ring.append(bm.verts.new((math.cos(b) * math.cos(a) * r * 1.12 * sag, math.sin(b) * math.cos(a) * r * sag, math.sin(a) * r * 0.92 * sag)))
        rings.append(ring)
    for j, (u, w) in enumerate(zip(rings, rings[1:])):
        for i in range(n):
            bm.faces.new((u[i], u[(i + 1) % n], w[(i + 1) % n], w[i]))
    door = []
    for j in range(17):  # the lit doorway, a patch just proud of the shell
        h = math.sin(j / 16 * math.pi / 2)
        row = []
        for i in range(17):
            b, a = -math.pi / 2 + (i / 8 - 1) * 0.60 * math.sqrt(max(0, 1 - h * h)), h * 0.92
            sag = (1 - 0.045 * abs(math.sin(b * 2)) ** 0.7 * math.sin(a * 2)) * 1.012
            row.append(bm.verts.new((math.cos(b) * math.cos(a) * r * 1.12 * sag, math.sin(b) * math.cos(a) * r * sag, math.sin(a) * r * 0.92 * sag)))
        door.append(row)
    for u, w in zip(door, door[1:]):
        for i in range(16):
            bm.faces.new((u[i], u[i + 1], w[i + 1], w[i])).material_index = 1
    for q in (math.pi / 4, 3 * math.pi / 4):
        F.tube(bm, [(math.cos(q) * r * 1.12 * math.cos(i / 14 * math.pi) * 1.01, math.sin(q) * r * math.cos(i / 14 * math.pi) * 1.01, math.sin(i / 14 * math.pi) * r * 0.93) for i in range(15)], 0.014, 5, 2)
    o = keep(CAMP, F.obj("Tent", bm, [m, d, seam], True, (x, y, ground_h(x, y) - 0.03)))
    o.rotation_euler.z = rot
    return m, d


TENTS = [dome_tent(-2.5, 2.3, 0.35, (0.95, 0.30, 0.04)), dome_tent(2.7, 3.0, -0.45, (0.92, 0.62, 0.06)), dome_tent(0.5, 6.4, 0.1, (0.10, 0.32, 0.72), 1.2, 0.8),
         dome_tent(-6.4, 5.4, 0.5, (0.75, 0.1, 0.12), 1.2, 0.7)]
TENT_GLOW = [(d, m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value) for p in TENTS for m, d in ((p[0], 0), (p[1], 1))]
TENT_MATS = [(m, m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value) for p in TENTS for m in p]

POLES = [Vector((-3.9, 0.9, 2.75)), Vector((-0.9, 3.6, 3.1)), Vector((3.9, 1.2, 2.8)), Vector((6.8, 5.5, 3.6)), Vector((-7.5, 4.0, 3.4))]
bm = bmesh.new()
for p in POLES:
    F.tube(bm, [(p.x, p.y, -0.2), (p.x + 0.02, p.y, p.z + 0.1)], 0.035, 7)
keep(CAMP, F.obj("Poles", bm, M["wood"]))


def sagline(a, b, sag, n):
    return [a.lerp(b, i / n) - Vector((0, 0, math.sin(i / n * math.pi) * sag)) for i in range(n + 1)]


bm, bl = bmesh.new(), bmesh.new()
for a, b in ((0, 1), (1, 2)):
    pts = sagline(POLES[a], POLES[b], 0.55, 16)
    F.tube(bm, pts, 0.006, 4)
    for p in pts[1:-1]:
        bmesh.ops.create_icosphere(bl, subdivisions=2, radius=0.034, matrix=Matrix.Translation(p - Vector((0, 0, 0.04))))
keep(CAMP, F.obj("Wires", bm, M["char"]), F.obj("Bulbs", bl, M["bulb"], True))
FLAG_COL = [(0.06, 0.2, 0.75), (0.9, 0.9, 0.9), (0.75, 0.04, 0.05), (0.05, 0.45, 0.14), (0.9, 0.66, 0.05)]
FLAGS = []
fm = [F.mat(f"Flag{i}", c, 0.85, emit=c, strength=0.04) for i, c in enumerate(FLAG_COL)]
for a, b in ((Vector((-7.5, 4.0, 3.5)), Vector((-0.9, 3.6, 3.3))), (Vector((-0.9, 3.6, 3.3)), Vector((6.8, 5.5, 3.8)))):
    pts = sagline(a, b, 0.5, 20)
    for i, p in enumerate(pts[:-1]):
        me = bpy.data.meshes.new("Flag")
        me.from_pydata([(0, 0, 0)] * 8, [], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6)])
        me.materials.append(fm[i % 5])
        o = bpy.data.objects.new("Flag", me)
        bpy.context.scene.collection.objects.link(o)
        FLAGS.append((o, p, pts[i + 1], R.uniform(0, 6)))
        CAMP.append(o)

for i, (x, y, c) in enumerate(((1.25, 0.55, (0.55, 0.12, 0.05)), (-1.35, 0.5, (0.07, 0.22, 0.24)))):  # packs by the log
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.22, segments=4, affect="EDGES")
    for v in bm.verts:
        v.co = Vector((v.co.x * 0.40, v.co.y * 0.27, v.co.z * 0.58 + 0.27))
    pm = F.mat(f"Pack{i}", c, 0.8, bump=0.2, bump_scale=20)
    F.tube(bm, [(-0.24, 0, 0.60), (0.24, 0, 0.60)], 0.085, 12)
    o = keep(CAMP, F.obj("Pack", bm, pm, True, (x, y, 0)))
    o.rotation_euler = (-0.18, 0, 0.3 - i * 0.7)
bm = bmesh.new()
for dx in (0, 0.09):
    F.tube(bm, [(1.62 + dx, 0.62, 0), (1.45 + dx * 2, 0.55, 1.05)], 0.011, 6)
keep(CAMP, F.obj("TrekPoles", bm, M["steel"]))
for i, (x, y) in enumerate(((0.62, -0.62), (-0.66, -0.55))):  # two steel cups of chai
    c = keep(CAMP, F._lathe("Cup", [(0.001, 0.0), (0.03, 0.0), (0.038, 0.085), (0.034, 0.085), (0.028, 0.06), (0.001, 0.06)], M["steel"], 1, 1, 24))
    c.location = (x, y, 0.02)
keep(CAMP, F._lathe("Kettle", [(0.001, 0), (0.085, 0.0), (0.10, 0.05), (0.075, 0.12), (0.03, 0.14), (0.012, 0.165), (0.001, 0.17)], M["steel"], 1, 1, 28)).location = (0.52, -1.25, 0.06)

# pines, rocks and peaks round the clearing, from the game's own Manali map
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(F.ASSETS, "places/manali.glb"))
PINES = []
for o in [o for o in bpy.data.objects if o not in before]:
    if o.type == "MESH" and o.name.startswith("Pine") and o.data.name not in [m.name for m in PINES] and len(PINES) < 5:
        PINES.append(o.data)
for me in PINES:
    me.use_fake_user = True
for o in [o for o in bpy.data.objects if o not in before]:
    bpy.data.objects.remove(o)
for me in PINES:
    for m in me.materials:
        if m and "Leaf" in m.name and not m.get("snowy"):  # snow lying on the branches
            m["snowy"] = True
            nt = m.node_tree
            b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            geo, sep, ramp, mx = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeTexNoise", "ShaderNodeValToRGB", "ShaderNodeMixRGB"))
            sep.inputs["Scale"].default_value = 1.6
            ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.45, 0.62
            nt.links.new(geo.outputs["Position"], sep.inputs["Vector"])
            nt.links.new(sep.outputs[0], ramp.inputs[0])
            nt.links.new(ramp.outputs[0], mx.inputs[0])
            src = b.inputs["Base Color"].links[0].from_socket if b.inputs["Base Color"].links else None
            if src:
                nt.links.new(src, mx.inputs[1])
            mx.inputs[2].default_value = (0.75, 0.82, 0.92, 1)
            nt.links.new(mx.outputs[0], b.inputs["Base Color"])
spots = []
while len(spots) < 46:
    a, d = R.uniform(0, math.tau), R.uniform(8.5, 30)
    x, y = math.cos(a) * d, math.sin(a) * d
    if (abs(x) < 7.5 and y < 0) or any(math.hypot(x - p[0], y - p[1]) < 2.2 for p in spots) or (-9 < x - y * 0.12 < 6 and y > 0 and d < 26):
        continue
    spots.append((x, y))
for x, y in spots:
    o = bpy.data.objects.new("Pine", R.choice(PINES))
    o.location, o.rotation_euler = (x, y, ground_h(x, y) - 0.2), (math.pi / 2 if False else 0, 0, R.uniform(0, 6))
    s = R.uniform(0.75, 1.25)
    o.scale = (s, s, s)
    bpy.context.scene.collection.objects.link(o)
    CAMP.append(o)
pk = F.mat("Peak", (0.36, 0.44, 0.60), 0.9, vary=0.45, bump_scale=0.10, emit=(0.05, 0.10, 0.25), strength=0.35)
pk["film_nofog"] = True
PEAKS = []
for i, (a, d, w, h) in enumerate(((62, 95, 34, 40), (84, 120, 42, 58), (108, 100, 36, 44), (130, 115, 40, 50), (40, 118, 44, 46), (150, 90, 30, 34), (20, 100, 34, 36))):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=28, radius1=1, radius2=0.0, depth=1)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=5, use_grid_fill=True)
    for v in bm.verts:
        k = 0.5 - v.co.z
        n = noise.noise(Vector((v.co.x * 2.6 + i * 9, v.co.y * 2.6, v.co.z * 2.4))) + 0.5 * noise.noise(Vector((v.co.x * 6 + i, v.co.y * 6, v.co.z * 5)))
        v.co = Vector((v.co.x * w * (1 + .35 * n), v.co.y * w * (1 + .35 * n), (0.5 + v.co.z) * h * (1 + 0.12 * n * k) - 3))
    PEAKS.append(keep(CAMP, F.obj("Peak", bm, pk, False, (math.cos(math.radians(a)) * d, math.sin(math.radians(a)) * d, 0))))
bm = bmesh.new()
for i in range(260):
    a, e = R.uniform(0, math.tau), R.uniform(0.12, 1.3)
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=R.uniform(0.10, 0.26),
                               matrix=Matrix.Translation((math.cos(a) * math.cos(e) * 200, math.sin(a) * math.cos(e) * 200, math.sin(e) * 200)))
STARS = keep(CAMP, F.obj("Stars", bm, M["star"]))

# the cliff with the cave mouth, straight ahead of the log
for i, (x, z, s) in enumerate(((-4.4, 1.2, 2.7), (4.5, 1.4, 2.8), (-7.6, 2.4, 3.8), (7.8, 2.4, 3.9), (-3.2, 4.8, 2.5), (3.2, 5.0, 2.6), (0.1, 5.9, 2.6), (-6.5, 7.4, 4.2), (6.4, 7.6, 4.4),
                               (0, 9.6, 5.0), (-12, 4, 5.5), (12.5, 4, 5.5), (-10.5, 10, 6), (10.5, 10, 6))):
    keep(CAMP, F.rock(f"Cliff{i}", i + 20, (s, s * 0.8, s * 0.95), M["rock"], 4, 0.42, True, (x, -15.5 - (z > 3) * 0.8 - (z > 7) * 2.4, z)))
gm = F.mat("CaveGlow", (0, 0, 0), 1, emit=(0.12, 1.0, 0.42), strength=1.0)
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=4.0, matrix=Matrix.Translation((0, -19.5, 2.5)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
keep(CAMP, F.obj("CaveGlow", bm, gm))
GLOW = keep(CAMP, F.light("AREA", (0, -15.2, 2.0), 0, (0.15, 1.0, 0.45), 3.0, (0, -8, 0.4)))
moon = keep(CAMP, F.light("SUN", (0, 0, 10), 0.55, (0.55, 0.7, 1.0), 0.05, (0.55, -0.5, 9)))
moon.rotation_euler = (math.radians(48), 0, math.radians(35))
warm = keep(CAMP, F.light("POINT", (-1.0, 1.9, 2.4), 28, (1.0, 0.62, 0.3), 0.5))
warm2 = keep(CAMP, F.light("POINT", (2.4, 1.6, 2.2), 20, (1.0, 0.62, 0.3), 0.5))
key = keep(CAMP, F.light("AREA", (0.9, -2.4, 1.75), 20, (1.0, 0.66, 0.38), 1.3, (0, 0.1, 0.9)))
rim = keep(CAMP, F.light("AREA", (-2.6, 1.6, 2.2), 0, (0.5, 0.7, 1.0), 1.2, (0, 0, 1)))

# ---- the cave, far away from the camp so neither lights the other
CX = 200.0
C = Vector((CX, 0, 0))
bm = bmesh.new()
nv, nu = 70, 54
rows = []
for j in range(nv + 1):
    y = -9 + 18.5 * j / nv
    row = []
    for i in range(nu + 1):
        a = -0.12 + (math.pi + 0.24) * i / nu
        w, h = 3.3 + 0.5 * math.sin(y * 0.6), 4.3 + 0.5 * math.sin(y * 0.45 + 1)
        if y > 6:
            w, h = w - (y - 6) * 0.28, h - (y - 6) * 0.35
        p = Vector((math.cos(a) * w, y, math.sin(a) * h))
        n = noise.noise(p * 0.55 + Vector((3, 1, 7))) * 0.95 + noise.noise(p * 1.5) * 0.40 + abs(noise.noise(p * 3.1)) * 0.22
        p.x *= 1 - n * 0.24
        p.z *= 1 - n * 0.24
        row.append(bm.verts.new(p))
    rows.append(row)
for u, w in zip(rows, rows[1:]):
    for i in range(nu):
        bm.faces.new((u[i], w[i], w[i + 1], u[i + 1]))
bm.faces.new(rows[0])
keep(CAVE, F.obj("CaveShell", bm, F.mat("CaveRock", (0.20, 0.25, 0.34), 0.55, bump=0.8, bump_scale=2.6, vary=0.45), False, C))
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=60, y_segments=110, size=1)
for v in bm.verts:
    v.co = Vector((v.co.x * 5, v.co.y * 13 + 3, 0))
    v.co.z = 0.05 * noise.noise(v.co * 0.9) * min(1, abs(v.co.x) + 0.2) + max(0, abs(v.co.x) - 1.7) * 0.22
keep(CAVE, F.obj("CaveFloor", bm, M["cavefloor"], True, C))
bm = bmesh.new()
for i in range(120):
    x, y = R.uniform(-2.4, 2.4), R.uniform(-7, 7.5)
    icicle(bm, x, y, 4.0 - 0.33 * x * x + R.uniform(0, 0.3), R.uniform(0.04, 0.12), R.uniform(0.3, 1.25), i) if False else F.icicle(bm, x, y, 4.05 - 0.33 * x * x, R.uniform(0.04, 0.12), R.uniform(0.35, 1.3), i)
keep(CAVE, F.obj("Icicles", bm, ICE, False, C))
for i, (x, y, s) in enumerate(((-2.5, 2.8, .7), (2.6, 3.6, .8), (-2.3, -2.4, .9), (2.5, -1.9, .8), (-2.6, 6.0, .9), (2.4, 6.6, .7), (1.9, -4.2, .7), (-1.9, -4.6, .8))):
    keep(CAVE, F.rock(f"CaveRock{i}", 60 + i, (s, s, s * .8), M["rock"], 3, .45, True, C + Vector((x, y, 0.1))))
for i, (x, y, z, s) in enumerate(((0, -6.1, 0.35, 1.5), (-1.2, -6.8, 0.6, 1.3), (1.3, -6.9, 0.55, 1.4))):  # his ledge
    keep(CAVE, F.rock(f"Ledge{i}", 80 + i, (s, s * .8, s * .75), M["rock"], 3, .25, True, C + Vector((x, y, z))))
LEDGE = C + Vector((0.0, -6.0, 1.42))
for i, (x, y, h) in enumerate(((-2.0, -5.2, 1.6), (2.1, -5.3, 1.9), (-1.5, 4.6, .8), (-2.4, 0.4, 1.2))):  # ice spikes from the floor
    for k in range(3):
        o = keep(CAVE, F.shard(f"Spike{i}{k}", i * 5 + k, (0.28, 0.24, h * (1 - k * .25)), ICE, C + Vector((x + k * .25 - .2, y + k * .15, h * .3))))
        o.rotation_euler = (R.uniform(-.3, .3), R.uniform(-.4, .4), R.uniform(0, 3))
bd = F.mat("Outside", (0, 0, 0), 1, emit=(0.32, 0.50, 0.80), strength=0.9)
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=14, matrix=Matrix.Translation((0, 17, 3)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
keep(CAVE, F.obj("Outside", bm, bd, False, C))
day = keep(CAVE, F.light("AREA", C + Vector((0, 10.5, 2.6)), 420, (0.5, 0.7, 1.0), 4.0, C + Vector((0, 0, 0.6))))
top = keep(CAVE, F.light("AREA", C + Vector((0.6, 0.0, 3.3)), 26, (0.45, 0.7, 1.0), 1.6, C + Vector((0, 0.3, 0))))
gl = keep(CAVE, F.light("POINT", LEDGE + Vector((-1.5, -0.6, 0.9)), 120, (0.1, 1.0, 0.4), 0.35))
pu = keep(CAVE, F.light("POINT", LEDGE + Vector((1.6, -0.3, 1.8)), 150, (0.55, 0.15, 1.0), 0.35))
front = keep(CAVE, F.light("AREA", C + Vector((1.6, -2.6, 2.4)), 0, (0.55, 0.75, 1.0), 1.4, C + Vector((0, 0.6, 1.0))))
torch_fire = F.Fire("Torch", 0.17, 8, 6, 46)
CAVE += [o[0] for o in torch_fire.o + torch_fire.sparks] + [torch_fire.light]
bm = bmesh.new()
F.tube(bm, [(0, 0, -0.32), (0, 0, 0.1), (0, 0, 0.34)], [0.017, 0.02, 0.024], 8)
F.tube(bm, [(0, 0, 0.26), (0, 0, 0.40)], [0.034, 0.03], 8, 1)
TORCH = keep(CAVE, F.obj("TorchStick", bm, [M["wood"], M["char"]], True))

# the ice that falls: a clear front slab between them, more round the back and sides
TRAP = C.copy()
FRONT_Y = 0.66
SLABS = []
for i, (ang, rad, size, tilt, when) in enumerate((
        (90, FRONT_Y, (1.15, 0.17, 1.95), 2, 0.00), (8, 0.92, (0.75, 0.16, 0.95), 9, 0.07), (158, 0.78, (0.80, 0.18, 1.75), 8, 0.05), (270, 0.78, (1.2, 0.2, 2.1), 7, 0.10),
        (215, 0.86, (0.75, 0.2, 1.9), 13, 0.16), (325, 0.86, (0.7, 0.2, 1.5), 12, 0.13), (128, 1.10, (0.55, 0.3, 0.8), 24, 0.22), (50, 1.12, (0.5, 0.3, 0.55), 26, 0.2))):
    a = math.radians(ang)
    o = keep(CAVE, F.shard(f"Slab{i}", 100 + i, size, ICE_CLEAR if i in (0, 1) else ICE))
    SLABS.append((o, Vector((math.cos(a) * rad, math.sin(a) * rad, size[2] * 0.46)), a + math.pi / 2, math.radians(tilt), when, R.uniform(-2, 2)))
IMPACT = START["shove"][0] + 1.05
B1 = F.Burst("Chunk", 46, TRAP + Vector((0, 0, 0.3)), IMPACT, ICE, 3.6, 3.4, 0.075, 5, 0.7)
B2 = F.Burst("Puff", 120, TRAP + Vector((0, 0, 0.2)), IMPACT, M["powder"], 4.2, 2.8, 0.06, 9, 0.9)
B3 = F.Burst("Dust", 34, C + Vector((0, 0, 3.6)), START["ceiling"][0] + 0.35, M["powder"], 0.7, 0.2, 0.03, 12, 0.9)
CAVE += B1.o + B2.o + B3.o
snow = F.Snow(1100, (13, 13, 8), 0.013, 3)

F.fog_all()
F.cheap_light()
print("built", round(time.time() - T0, 1), "s", TOTAL, "frames")


# ------------------------------------------------------------------ acting helpers
def sit(who, t, x, lean=0.0, to=0.0, nod=0.0):
    who.hide(False)
    who.place(x, 0.12, 0.0, (0, -1))
    who.play("Sitting_Idle_Loop", t + x * 3)
    who.turn("spine_01", (0, 1, 0), lean)
    who.turn("spine_03", (0, 1, 0), lean * 0.7)
    who.turn("neck_01", (0, 0, 1), to * 0.4)
    who.turn("Head", (0, 0, 1), to * 0.6)
    who.turn("Head", (1, 0, 0), nod)


def put_torch(at, up):
    q = Vector(up).normalized().to_track_quat("Z", "Y")
    TORCH.matrix_world = Matrix.Translation(at) @ q.to_matrix().to_4x4()
    return Vector(at) + Vector(up).normalized() * 0.34


def hold_torch(who, t, side="r", at=None, up=(0, 0, 1)):
    """who lifts the burning stick; at is where the fist goes, in world space."""
    who.reach(side, at, 1.0)
    who.fist(side, 48)
    P = who.arm.pose.bones
    palm = who.arm.matrix_world @ ((P[f"hand_{side}"].head + P[f"middle_01_{side}"].head * 2) / 3)
    torch_fire.update(t, put_torch(palm, up), 1.0, (0, 0.15))


def talk(who, t, on, amp=2.2):
    """No mouths: a speaking hero moves the head a little with the words."""
    if on:
        who.turn("Head", (1, 0, 0), amp * math.sin(t * 7.5) * (0.6 + 0.4 * math.sin(t * 2.3)))
        who.turn("Head", (0, 1, 0), amp * 0.6 * math.sin(t * 3.7))


def speaking(name, shot, u):
    return any(s == shot and w == name and a <= u <= b for s, a, b, w, _ in LINES)


def show(lst, on):
    for o in lst:
        o.hide_render = not on


def slabs(t, drop=True):
    for o, p, yaw, tilt, when, spin in SLABS:
        t0 = IMPACT + when
        fall = 0.42
        k = min(1.0, max(0.0, (t - (t0 - fall)) / fall))
        if t < t0 - fall:
            o.hide_render = True
            continue
        o.hide_render = False
        z = (1 - k * k) * 3.6
        o.location = TRAP + p + Vector((0, 0, z))
        o.rotation_euler = (tilt + (1 - k) * spin * .4, (1 - k) * spin * .3, yaw + (1 - k) * spin)


L = 1 if T == "Ana" else 1


# ------------------------------------------------------------------ the scene as a function of time
def stage(t):
    name, u = SHOTS[-1][0], 0.0
    for n, d in SHOTS:
        if t < START[n][0] + d - 1e-6:
            name, u = n, t - START[n][0]
            break
    camp = name in ("camp_wide", "camp_two", "fire_out", "green_light")
    show(CAMP, camp)
    show(CAVE, not camp)
    for w in [ana, ash, man] + wolves:
        w.hide(True)
    torch_fire.light.hide_render = camp
    ana.face.set(t, seed=0.0)
    ash.face.set(t, seed=1.4)
    if camp:
        gust = smooth(START["fire_out"][0] + 0.3, START["fire_out"][0] + 1.5, t)
        out = smooth(START["fire_out"][0] + 1.0, START["fire_out"][0] + 2.0, t)
        green = smooth(START["fire_out"][0] + 1.9, START["green_light"][0] + 1.2, t)
        fire.update(t, FIRE, 1 - out * 0.995, (0.10 * math.sin(t) + gust * 0.9, gust * -0.35))
        F.sky(tuple(mix(a, b, gust) for a, b in zip((0.035, 0.075, 0.20), (0.055, 0.095, 0.16))), 1.0)
        F.set_fog(tuple(mix(a, b, gust) for a, b in zip((0.045, 0.09, 0.21), (0.11, 0.17, 0.27))), mix(0.010, 0.055, gust), 3.0)
        STARS.hide_render = gust > 0.25
        moon.data.energy = mix(0.55, 0.8, gust)
        lamps = 1 - out * 0.86 * (0.75 + 0.25 * math.sin(t * 40))
        warm.data.energy, warm2.data.energy = 28 * lamps, 20 * lamps
        M["bulb"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 16 * lamps
        for m, e in TENT_MATS:
            m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = e * (1 - out * 0.8)
        pulse = green * (0.75 + 0.25 * math.sin(t * 3.2))
        gm.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 3.2 * pulse
        GLOW.data.energy = 900 * pulse
        rim.data.energy = 50 * out
        key.data.energy = mix(20, 7, out)
        for p in PEAKS:
            p.hide_render = gust > 0.25
        for o, a, b, ph in FLAGS:
            d = (b - a) * 0.86
            wnd = mix(0.15, 1.2, gust)
            co = []
            for r_ in range(4):
                k = r_ / 3
                off = Vector((wnd * 0.18 * k + 0.04 * k * math.sin(t * (3 + 6 * gust) + ph + k * 3), -0.12 * wnd * k + 0.05 * k * math.sin(t * (4 + 5 * gust) + ph + k * 4), -0.36 * k * (1 - 0.35 * gust)))
                co += list(a + off) + list(a + d + off)
            o.data.vertices.foreach_set("co", co)
            o.data.update()
        # they sit close; T leans on S's shoulder. T on the left of the picture
        if name in ("camp_wide", "camp_two"):
            s1, s2 = speaking(T, name, u), speaking(S, name, u)
            lk = smooth(4.2, 5.0, u) if name == "camp_two" else 0.0
            cl = smooth(5.6, 7.0, u) if name == "camp_two" else 0.0
            sit(tr, t, -0.215, 5 + 5 * cl, 8 + 16 * (1 - lk) * (name == "camp_two") + 6 * cl, -7)
            sit(sv, t, 0.215, -3 - 3 * cl, -6 - 26 * lk + 8 * cl, -8)
            talk(tr, t, s1)
            talk(sv, t, s2)
            tr.face.set(t, worry=0.35, look=(12 if s1 else 4, 0), seed=0.3)
            sv.face.set(t, worry=0.3, look=(-14 * (0.4 + lk), -2), seed=1.6)
            # hold hands between them
            hand = Vector((0.0, -0.16, 0.50))
            tr.reach("l", hand + Vector((-0.045, 0.03, 0)), 1.0, fingers=(0.75, -0.6, -0.15), palm=(0.1, 0.1, -1))
            sv.reach("r", hand + Vector((0.055, 0.03, 0.028)), 1.0, fingers=(-0.8, -0.55, -0.2), palm=(-0.1, -0.1, -1))
        if name == "camp_wide":
            k = smooth(0, 5.4, u)
            F.aim(cam, (mix(2.7, 1.9, k), mix(-7.4, -6.2, k), mix(1.75, 1.45, k)), (mix(-0.1, 0.05, k), 0.8, mix(1.55, 1.25, k)), 30, (0, 0, 0.9), 5.6, t=t)
        elif name == "camp_two":
            k = u / 7.6
            F.aim(cam, (mix(0.55, 0.35, k), mix(-2.75, -2.55, k), 1.02), (0.02, 0.1, 0.83), 44, (0, 0, 0.9), 1.8, t=t)
        elif name == "fire_out":
            sit(tr, t, -0.215, 3, 0)
            sit(sv, t, 0.215, -2, 0)
            k = smooth(0, 3, u)
            F.aim(cam, (mix(1.2, 0.95, k), -3.25, 0.50), (0.02, -1.3, 0.42), 40, FIRE + Vector((0, 0, 0.2)), 2.4, shake=0.006 * gust, t=t)
        elif name == "green_light":
            for who, x, lk in ((tr, -0.30, -6), (sv, 0.30, 5)):
                who.hide(False)
                who.place(x, -0.35, 0.0, (0, -1))
                who.play("Idle_Loop", t * 0.8 + x)
                who.turn("Head", (0, 0, 1), lk + (24 if who is tr else 0) * smooth(1.2, 1.8, u) * (1 - smooth(2.6, 3.2, u)))
            hand = Vector((0.0, -0.33, 0.66))
            tr.reach("l", hand + Vector((-0.03, 0, 0.03)), 1.0, fingers=(0.2, -0.2, -1), palm=(1, 0, 0))
            sv.reach("r", hand + Vector((0.03, 0, 0.03)), 1.0, fingers=(-0.2, -0.2, -1), palm=(-1, 0, 0))
            k = smooth(0, 4.6, u)
            F.aim(cam, (mix(0.75, 0.45, k), mix(2.7, 2.25, k), mix(1.35, 1.45, k)), (0.0, -6, mix(1.35, 1.5, k)), 33, (0, -0.35, 1.0), 4.0, shake=0.008, t=t)
        sp = mix(0.0, 1.0, gust)
        snow.update(t, (cam.location.x, cam.location.y - (3 if name == "green_light" else -3), 2.5), (mix(0.25, 4.2, sp), mix(-0.1, 1.0, sp), mix(-0.55, -1.5, sp)), 0.012 * sp)
    else:
        F.sky((0.03, 0.05, 0.09), 0.8)
        F.set_fog((0.045, 0.085, 0.15), 0.035, 3.0)
        day.data.energy, top.data.energy, front.data.energy = 420, 26, 0
        gl.data.energy, pu.data.energy = 120 * (0.85 + 0.15 * math.sin(t * 3)), 150 * (0.85 + 0.15 * math.sin(t * 2.3 + 1))
        slabs(t)
        for b in (B1, B2, B3):
            b.update(t)
        torch_fire.update(t, put_torch(C + Vector((1.15, 1.75, 0.10)), (0.8, 0.55, 0.16)), 0.9, (0, 0.05))  # where it lies after the shove
        side = C + Vector((0, 0, 0))
        if name in ("walk_in", "masked_man", "ceiling", "shove"):
            man.hide(False)
            man.place(LEDGE.x, LEDGE.y, LEDGE.z, (0, 1), 1.0)
        if name == "walk_in":
            y = 6.6 - u * 0.85
            for who, x, ph in ((tr, -0.34, 0.0), (sv, 0.34, 0.45)):
                who.hide(False)
                who.place(CX + x, y + (0.12 if who is tr else 0), 0.0, (0, -1))
                who.play("Walk_Loop", (t + ph) * 0.82)
                who.turn("Head", (0, 0, 1), 16 * math.sin(u * 1.2 + x * 4))
                who.face.set(t, worry=0.8, look=(8 * math.sin(u * 1.4), 6), seed=x)
            hold_torch(sv, t, "r" if False else "l", Vector((CX + 0.62, y - 0.34, 1.16)), (0.08, -0.12, 1))
            man.play("Idle_Loop", t)
            k = smooth(0, 4.4, u)
            day.data.energy = 520
            front.location = C + Vector((0.6, y - 3.2, 1.5))
            front.rotation_euler = (C + Vector((0, y, 1.0)) - front.location).to_track_quat("-Z", "Y").to_euler()
            front.data.energy = 16
            F.aim(cam, C + Vector((mix(-1.0, -0.7, k), mix(-1.4, -0.9, k), 0.75)), C + Vector((0.05, 5, mix(1.35, 1.15, k))), 27, C + Vector((0, y, 1)), 4.0, t=t)
        elif name == "masked_man":
            lift = smooth(3.0, 3.7, u)
            man.play("Idle_Loop", t * 0.7)
            man.turn("Head", (0, 1, 0), 7 * math.sin(u * 1.1))
            man.turn("Head", (1, 0, 0), 10 - 6 * lift)
            talk(man, t, speaking("Man", name, u), 1.6)
            if lift > 0:
                h = LEDGE + Vector((0.50, 0.40, 1.46))
                man.reach("r", h, lift, fingers=(0, 0.35, 1), palm=(0, 1, 0))
                man.open_hand("r", lift * 0.8)
            pu.data.energy *= 1 + 2.5 * lift
            front.location = LEDGE + Vector((1.0, 2.4, 1.6))
            front.rotation_euler = (LEDGE + Vector((0, 0, 1.2)) - front.location).to_track_quat("-Z", "Y").to_euler()
            front.data.energy = 26
            k = smooth(0, 5.2, u)
            F.aim(cam, LEDGE + Vector((mix(0.75, 0.40, k), mix(2.3, 1.75, k), mix(0.75, 0.95, k))), LEDGE + Vector((0.08, 0, mix(1.20, 1.33, k))), 34, LEDGE + Vector((0, 0.1, 1.4)), 2.0, shake=0.006 * lift, t=t)
        elif name == "ceiling":
            man.play("Idle_Loop", t)
            sh = smooth(0.2, 0.5, u)
            top.data.energy = 60
            top.location = C + Vector((1.2, 1.0, 1.6))
            top.rotation_euler = (C + Vector((0, 0, 4)) - top.location).to_track_quat("-Z", "Y").to_euler()
            F.aim(cam, C + Vector((0.3, 1.9, 0.9)), C + Vector((0, 0.1, 3.6)), 28, None, shake=0.035 * sh, t=t)
        elif name == "shove":
            # T sees it first, lunges and shoves S clear, towards the mouth of the cave
            man.play("Idle_Loop", t)
            hit = 0.62
            tr.hide(False)
            sv.hide(False)
            k = smooth(0.1, hit, u)
            tr.place(CX + mix(-0.55, 0.0, k), mix(-0.25, 0.0, k), 0.0, (mix(0.0, 0.25, k), mix(-1, 1, k) or 0.1))
            tr.play("Idle_Loop", t, True, "Jog_Fwd_Loop", k * (1 - smooth(hit, hit + .3, u)) * .8, u)
            ext = smooth(hit - 0.28, hit, u) * (1 - 0.55 * smooth(hit + 0.2, hit + 0.6, u))
            for sd, dx in (("l", -0.12), ("r", 0.12)):
                tr.reach(sd, C + Vector((dx + 0.05, 0.52, 1.05)), ext, fingers=(0, 0.4, 1), palm=(0, 1, 0))
                tr.open_hand(sd, ext)
            tr.turn("spine_01", (1, 0, 0), 16 * ext)
            tr.face.set(t, worry=1.0, seed=0.9)
            fly = max(0.0, u - hit)
            p = 1 - math.exp(-3.2 * fly)
            sv.place(CX + 0.15 + 0.35 * p, 0.55 + 1.0 * p, 0.35 * math.sin(min(1, fly / 0.55) * math.pi) * (fly < 0.55), (-0.1, -1))
            sv.play("Idle_Loop", t, True, "Hit_Knockback", smooth(0, 0.08, fly), fly * 0.95, False)
            sv.turn("spine_01", (1, 0, 0), -22 * smooth(0, 0.25, fly) * (1 - smooth(0.6, 1.1, fly)))
            sv.face.set(t, worry=0.9, seed=0.8)
            if u < hit:
                hold_torch(sv, t, "r", Vector((CX - 0.16, 0.22, 1.18)), (-0.1, -0.1, 1))
            else:
                q = min(1, fly / 0.6)
                torch_fire.update(t, put_torch(C + Vector((mix(-0.1, 1.15, q), mix(0.3, 1.75, q), mix(1.3, 0.10, q * q))), (math.sin(q * 7) * (1 - q) + 0.8 * q, 0.55 * q, math.cos(q * 7) * (1 - q) + 0.16)), 0.9)
            front.location = C + Vector((2.2, 2.6, 2.6))
            front.rotation_euler = (C + Vector((0, 0.8, 0.8)) - front.location).to_track_quat("-Z", "Y").to_euler()
            front.data.energy = 42
            boom = smooth(1.0, 1.06, u) * (1 - smooth(1.2, 2.3, u))
            top.data.energy = 60
            F.aim(cam, C + Vector((2.75, 2.1 - 0.15 * u, 0.95)), C + Vector((0.05, 1.12, 0.80)), 23, None, shake=0.07 * boom + 0.008, t=t)
        else:
            # after the fall: T behind the clear slab, S comes back to it
            pal = C + Vector((0.13, FRONT_Y, 1.10))
            tr.hide(False)
            tr.place(CX - 0.02, 0.12, 0.0, (0, 1))
            tr.play("Idle_Loop", t * 0.8)
            up = smooth(0.3, 1.0, u) if name == "ice_wall" else 1.0
            far = name in ("wolves", "stand")
            for sd, dx in (("r", 0.16), ("l", -0.22)):
                if sd == "r" or name != "hands":
                    tr.reach(sd, C + Vector((dx if name == "hands" else dx * 1.35, FRONT_Y - 0.125, 1.04 if name == "hands" else 0.90)), up, fingers=(0, 0.12, 1), palm=(0, 1, 0))
                    tr.open_hand(sd, up)
            tr.turn("spine_01", (1, 0, 0), 5)
            s1, s2 = speaking(T, name, u), speaking(S, name, u)
            sv.hide(False)
            top.data.energy = 48
            if name == "ice_wall":
                run = smooth(0, 0.85, u)
                y = mix(2.6, 1.17, run)
                sv.place(CX, y, 0.0, (0, -1))
                sv.play("Jog_Fwd_Loop", u, True, "Idle_Loop", smooth(0.6, 0.95, u), t)
                pound = abs(math.sin(u * 7)) * (u > 1.1) * (1 - smooth(2.2, 2.6, u))
                for sd, dx in (("l", 0.16), ("r", -0.17)):
                    b = pound if sd == "r" else 0
                    sv.reach(sd, C + Vector((dx, FRONT_Y + 0.125 + 0.14 * b, 1.10 + 0.05 * b)), smooth(0.7, 1.0, u), fingers=(0, -0.12, 1), palm=(0, -1, 0))
                    sv.open_hand(sd, smooth(0.7, 1.0, u))
                talk(sv, t, s2, 3)
                sv.face.set(t, worry=1.0, seed=0.7)
                tr.face.set(t, worry=1.0, look=(0, 3), seed=1.1)
                front.location = C + Vector((0.9, 0.55, 2.3))
                front.rotation_euler = (C + Vector((0, 0.15, 1.15)) - front.location).to_track_quat("-Z", "Y").to_euler()
                front.data.energy = 14
                F.aim(cam, C + Vector((mix(1.55, 1.30, smooth(0, 3, u)), 2.55, 1.38)), C + Vector((-0.02, 0.62, 1.06)), 35, C + Vector((0, 0.6, 1.1)), 3.2, shake=0.012 * pound + 0.003, t=t)
            elif name == "hands":
                sv.place(CX + 0.0, 1.20, 0.0, (0, -1))
                sv.play("Idle_Loop", t * 0.8 + 1)
                sv.reach("l", C + Vector((0.16, FRONT_Y + 0.125, 1.045)), 1.0, fingers=(0, -0.12, 1), palm=(0, -1, 0))
                sv.open_hand("l", 1)
                down = smooth(5.8, 6.8, u)
                sv.turn("spine_01", (1, 0, 0), 5 + 3 * down)
                sv.turn("Head", (1, 0, 0), 4 + 6 * down)   # foreheads come closer to the ice
                tr.turn("Head", (1, 0, 0), 3 * down - 3)
                talk(tr, t, s1, 1.6)
                talk(sv, t, s2, 1.6)
                tr.face.set(t, worry=1.0, look=(0, 3), seed=1.0)
                sv.face.set(t, worry=1.0, look=(0, -3), seed=0.2)
                k = smooth(0, 9.8, u)
                front.location = C + Vector((2.4, 0.75, 1.7))
                front.rotation_euler = (C + Vector((0, 0.6, 1.1)) - front.location).to_track_quat("-Z", "Y").to_euler()
                front.data.energy = 38
                F.aim(cam, C + Vector((mix(2.05, 1.72, k), mix(1.0, 0.86, k), 1.16)), C + Vector((0, 0.64, 1.10)), 38, C + Vector((0.1, 0.66, 1.1)), 2.8, t=t)
            elif name == "wolves":
                sv.place(CX, 1.2, 0, (0, -1))
                sv.play("Idle_Loop", t)
                for w, x, y, z0 in zip(wolves, (-0.9, 0.35, 1.35), (8.2, 7.6, 8.8), (0, 0.4, 0.9)):
                    w.hide(False)
                    w.place(CX + x, y - 0.45 * u, 0.0, (0.0 - x * .1, -1), 0.33)
                    w.play("Walk", (t + z0) * 0.7)
                sv.hide(True)
                F.aim(cam, C + Vector((0.15, mix(4.1, 3.8, u / 2.8), 0.55)), C + Vector((0.1, 8.0, 0.80)), 34, C + Vector((0, 7.4, 0.6)), 2.2, shake=0.004, t=t)
            elif name == "stand":
                k = smooth(0.0, 0.7, u)
                sv.place(CX + 0.12, 1.55, 0.0, (0, 1))
                sv.play("Idle_Loop", t, True, "Pistol_Idle_Loop", 0.25, t, True, True)
                sv.turn("spine_02", (0, 0, 1), -10)
                sv.turn("Head", (1, 0, 0), 5 - 4 * k)
                sv.turn("Head", (0, 0, 1), 8)
                sv.reach("l", C + Vector((-0.30, 1.72, 0.78)), 1.0)
                sv.fist("l", 45)
                hold_torch(sv, t, "r", C + Vector((0.50, 1.92, mix(0.72, 1.06, k))), (0.15, 0.22, 1))
                talk(sv, t, s2, 1.6)
                sv.face.set(t, anger=1.0, look=(0, -7), seed=0.5)
                tr.face.set(t, worry=1.0, seed=1.7)
                for w, x, y in zip(wolves[:2], (-0.95, 1.0), (4.0, 4.3)):
                    w.hide(False)
                    w.place(CX + x, y - 0.08 * u, 0.0, (-x * .3, -1), 0.33)
                    w.play("Idle_2_HeadLow", t + x)
                front.location = C + Vector((-1.8, 3.4, 2.2))
                front.rotation_euler = (C + Vector((0, 1.5, 1.1)) - front.location).to_track_quat("-Z", "Y").to_euler()
                front.data.energy = 22
                q = smooth(0, 4.8, u)
                F.aim(cam, C + Vector((mix(-0.55, -0.35, q), mix(4.5, 3.75, q), mix(0.70, 0.92, q))), C + Vector((0.08, 1.4, mix(0.98, 1.08, q))), 36, C + Vector((0.1, 1.55, 1.2)), 2.4, t=t)
        snow.update(t, C + Vector((0, 11, 3)), (2.2, -1.6, -1.6), 0.012, keep=lambda x, y, z: y > 7.2)
    for w in (ana, ash, man):
        F.sync(w)
    return name, u


# ------------------------------------------------------------------ render
os.makedirs(A.out, exist_ok=True)
meta_path = os.path.join(A.out, "meta.json")
json.dump({"fps": F.FPS, "total": TOTAL, "shots": SHOTS, "lines": LINES, "start": {k: v[0] for k, v in START.items()}, "impact": IMPACT, "trapped": A.trapped}, open(meta_path, "w"))
frames = [int(x) for x in A.frames.split(",")] if A.frames else range(A.f0, min(A.f1, TOTAL), A.step)
sc = bpy.context.scene
for f in frames:
    dst = os.path.join(A.out, f"f{f:05d}.jpg")
    if os.path.exists(dst):
        continue
    t1 = time.time()
    stage(f / F.FPS)
    bpy.context.view_layer.update()
    heads = {}
    for n, w in WHO.items():
        p = world_to_camera_view(sc, cam, w.head("Head", 0.12))
        heads[n] = [round(p.x, 4), round(1 - p.y, 4), round(p.z, 3)]
    json.dump(heads, open(dst[:-4] + ".json", "w"))
    sc.render.filepath = dst + ".tmp.jpg"
    bpy.ops.render.render(write_still=True)
    os.replace(dst + ".tmp.jpg", dst)
    print(f"FRAME {f} {time.time() - t1:.1f}s", flush=True)
