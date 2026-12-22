"""Cubbon Park to Mumbai, "The morning train": the story scene between level 1 and level 2.

A blue train over a stone viaduct at sunrise. Ash and Ana follow the thief's phone to the lab, until the lights
fail in a tunnel and the quiet commuters across the aisle lift their heads.

  python cutscenes/train_to_mumbai.py --out DIR [--frames 60,200] [--from F] [--to F] [--step N] [--scale 1.0] [--samples 24]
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
from mathutils import Matrix, Vector, noise  # noqa: E402

import film as F  # noqa: E402
from film import mix, smooth  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("--out", required=True)
ap.add_argument("--from", dest="f0", type=int, default=0)
ap.add_argument("--to", dest="f1", type=int, default=10 ** 6)
ap.add_argument("--step", type=int, default=1)
ap.add_argument("--frames", default="")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--samples", type=int, default=24)
A = ap.parse_args(F.argv())

SHOTS = [("viaduct", 5.6), ("seat", 8.4), ("phone", 2.6), ("uneasy", 3.6), ("tunnel", 5.0), ("next_stop", 5.0)]
LINES = [
    ("seat", 0.7, 3.9, "Ana", "The thief's phone keeps calling one place. A lab in Mumbai."),
    ("seat", 4.3, 7.9, "Ash", "Then we find who did this, and we're home by Monday."),
    ("uneasy", 0.6, 3.3, "Ana", "Ash... why is nobody else moving?"),
    ("next_stop", 0.9, 4.2, "Ash", "Next stop is ours. When the doors open, run."),
]
START, _t = {}, 0.0
for n, d in SHOTS:
    START[n] = (_t, d)
    _t += d
TOTAL = int(round(_t * F.FPS))
DARK = START["tunnel"][0] + 1.2   # the train enters the tunnel
RISE = DARK + 1.3                 # the commuters look up

T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cam = F.setup((int(1280 * A.scale), int(720 * A.scale)), A.samples)
ana = F.Actor("characters/ana.glb", ["Idle_Loop", "Sitting_Idle_Loop"], "Ana")
ash = F.Actor("characters/ash.glb", ["Idle_Loop", "Sitting_Idle_Loop"], "Ash")
crowd = [F.Actor("characters/zombie_commuter.glb", ["Zombie_Idle_Loop"], f"Commuter{i}") for i in range(4)]
F.dress_cubbon(ana, ash, seated=True, open_jacket=True)
SHIRTS = [(0.50, 0.56, 0.66), (0.62, 0.52, 0.40), (0.36, 0.48, 0.44), (0.55, 0.40, 0.42)]
EYES = []
for i, z in enumerate(crowd):
    z.clips["Sit"] = ash.clips["Sitting_Idle_Loop"]  # same skeleton
    em = F.mat(f"CommuterEye{i}", (0.02, 0.03, 0.02), 0.3, emit=(0.25, 1.0, 0.35), strength=0.0)
    EYES.append(em)
    for o in z.meshes:
        for k, m in enumerate(o.data.materials):
            if m.name.startswith("MI_Zombie_Eyes"):
                o.data.materials[k] = em
            elif "Shirt" in m.name and i:
                o.data.materials[k] = F.mat(f"CommuterShirt{i}", SHIRTS[i], 0.9)
WHO = {"Ana": ana, "Ash": ash, "Man": crowd[1]}
R = random.Random(8)
EXT, INT = [], []


def keep(lst, *os_):
    lst += os_
    return os_[0]


def box(bm, c, s, mi=0, bev=0.0):
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))
    fs = {f for v in r["verts"] for f in v.link_faces}
    for f in fs:
        f.material_index = mi
    if bev:
        bmesh.ops.bevel(bm, geom=list({e for f in fs for e in f.edges}), offset=bev, segments=3, affect="EDGES", material=mi)


M = {
    "grass": F.mat("Grass", (0.10, 0.22, 0.06), 0.95, vary=0.5, bump_scale=0.35),
    "paddy": F.mat("Paddy", (0.22, 0.36, 0.08), 0.9, vary=0.4, bump_scale=0.8),
    "stone": F.mat("ViaductStone", (0.36, 0.27, 0.20), 0.95, bump=0.5, bump_scale=1.6, vary=0.3),
    "water": F.mat("River", (0.10, 0.16, 0.20), 0.08, 0.3),
    "blue": F.mat("CoachBlue", (0.03, 0.12, 0.36), 0.4),
    "band": F.mat("CoachBand", (0.45, 0.62, 0.78), 0.45),
    "roof": F.mat("CoachRoof", (0.35, 0.36, 0.38), 0.7),
    "glow": F.mat("CoachWindow", (0.1, 0.08, 0.05), 0.2, emit=(1.0, 0.66, 0.32), strength=2.2),
    "iron": F.mat("Iron", (0.05, 0.05, 0.055), 0.6, 0.6),
    "trunk": F.mat("PalmTrunk", (0.20, 0.14, 0.09), 0.95),
    "palm": F.mat("PalmLeaf", (0.07, 0.20, 0.05), 0.7),
    "sun": F.mat("SunDisc", (0, 0, 0), 1, emit=(1.0, 0.62, 0.28), strength=9),
    "wall": F.mat("CoachWall", (0.62, 0.70, 0.66), 0.6),
    "trim": F.mat("CoachTrim", (0.30, 0.38, 0.38), 0.5),
    "seat": F.mat("Rexine", (0.05, 0.16, 0.34), 0.42, bump=0.15, bump_scale=9),
    "steel": F.mat("Bar", (0.55, 0.56, 0.58), 0.3, 1.0),
    "floor": F.mat("CoachFloor", (0.16, 0.15, 0.15), 0.6, vary=0.2, bump_scale=9),
    "bag": F.mat("Bag", (0.42, 0.13, 0.07), 0.85, bump=0.2, bump_scale=14),
    "bag2": F.mat("Bag2", (0.12, 0.26, 0.20), 0.85, bump=0.2, bump_scale=14),
}
M["sun"]["film_nofog"] = True
tube_m = F.mat("TubeLight", (0, 0, 0), 1, emit=(0.95, 1.0, 0.92), strength=5)
sky_m = F.sky_wall("DawnSky", (1.0, 0.46, 0.16), (0.95, 0.50, 0.36), (0.20, 0.34, 0.68), -4, 60, 1.0)
sky_far = F.sky_wall("DawnSkyFar", (1.0, 0.42, 0.13), (0.90, 0.42, 0.32), (0.13, 0.25, 0.58), 5, 230, 1.0)


# ---- outside: a palm, fields, hills, the viaduct and the train
def palm_mesh(seed):
    r = random.Random(seed)
    bm = bmesh.new()
    h, lean = r.uniform(5.5, 8), r.uniform(-.9, .9)
    top = Vector((lean, r.uniform(-.4, .4), h))
    F.tube(bm, [(top.x * (i / 8) ** 2, top.y * (i / 8) ** 2, h * i / 8) for i in range(9)], [0.19 - 0.011 * i for i in range(9)], 7)
    for k in range(11):
        a, dr = k / 11 * math.tau + r.uniform(-.2, .2), r.uniform(0.3, 1.0)
        d, s = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        L = r.uniform(2.0, 2.7)
        prev = None
        for j in range(8):
            q = j / 7
            c = top + d * L * q + Vector((0, 0, 0.75 * math.sin(q * 2.2) - 1.5 * dr * q * q))
            w = 0.36 * math.sin(min(1, q * 1.05 + .1) * math.pi) ** .7 * (1 if j < 7 else 0.05)
            row = [bm.verts.new(c - s * w - Vector((0, 0, w * .5))), bm.verts.new(c), bm.verts.new(c + s * w - Vector((0, 0, w * .5)))]
            if prev:
                for u in (0, 1):
                    bm.faces.new((prev[u], prev[u + 1], row[u + 1], row[u])).material_index = 1
            prev = row
    o = F.obj("PalmT", bm, [M["trunk"], M["palm"]], True)
    me = o.data
    bpy.data.objects.remove(o)
    return me


PALMS = [palm_mesh(i) for i in range(5)]


def palm(x, y, z, s=1.0):
    o = bpy.data.objects.new("Palm", R.choice(PALMS))
    o.location, o.rotation_euler, o.scale = (x, y, z), (0, 0, R.uniform(0, 6)), (s, s, s)
    bpy.context.scene.collection.objects.link(o)
    return o


DECK = 9.0


def land(x, y):
    d = abs(y + 2)
    v = 3.4 * smooth(10, 60, abs(x + 2)) * 2.0           # the river valley under the bridge
    h = 1.4 * noise.noise(Vector((x * .05, y * .05, 1)))
    hills = max(0, (y - 45)) * 0.32 * (0.75 + 0.7 * noise.noise(Vector((x * .022, y * .015, 5)))) * (1 - math.exp(-max(0, y - 45) / 40))
    return v + h + min(hills, 60) - 1.2


bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=150, y_segments=110, size=1)
for v in bm.verts:
    x, y = v.co.x * 190, v.co.y * 115 + 80
    v.co = Vector((x, y, land(x, y)))
keep(EXT, F.obj("Land", bm, M["grass"], True))
bm = bmesh.new()
box(bm, (-2, 60, -0.35), (400, 260, 0.02))
keep(EXT, F.obj("River", bm, M["water"]))
bm = bmesh.new()  # the viaduct: piers and round arches
SPAN = 8.0
for k in range(-22, 23):
    x = k * SPAN
    box(bm, (x, 0, DECK / 2 - 3.2), (1.7, 3.0, DECK + 2.0))
    ring = [(math.cos(a / 12 * math.pi) * (SPAN / 2 - .85), math.sin(a / 12 * math.pi) * (SPAN / 2 - .85)) for a in range(13)]
    for yy in (-1.5, 1.5):
        top = DECK - 0.3
        base = top - (SPAN / 2 - .85) - 0.5
        vs = [bm.verts.new((x + SPAN / 2 + px, yy, base + pz)) for px, pz in ring]
        us = [bm.verts.new((x + SPAN / 2 + px, yy, top)) for px, _ in ring]
        for i in range(12):
            bm.faces.new((vs[i], vs[i + 1], us[i + 1], us[i]))
box(bm, (0, 0, DECK - 0.1), (44 * SPAN, 3.5, 0.5))
for yy in (-1.75, 1.75):
    box(bm, (0, yy, DECK + 0.4), (44 * SPAN, 0.22, 0.7))
keep(EXT, F.obj("Viaduct", bm, M["stone"]))
for i in range(120):
    x, y = R.uniform(-90, 90), R.uniform(8, 75)
    if abs(x + 2) < 12:
        continue
    keep(EXT, palm(x, y, land(x, y) - .2, R.uniform(.8, 1.3)))
for x, y in ((-15, -13), (-17.5, -10), (14.5, -14), (17, -9), (20, -12)):
    keep(EXT, palm(x, y, land(x, y) - .2, 1.25))
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=20, radius=13)
SUN_AT = Vector((150, 330, 78))
keep(EXT, F.obj("SunDisc", bm, M["sun"], True, SUN_AT))
bm = bmesh.new()
box(bm, (0, 420, 100), (3200, 1, 520))
keep(EXT, F.obj("SkyFar", bm, sky_far))


def coach(engine=False):
    bm = bmesh.new()
    L = 11.0
    box(bm, (0, 0, 1.75), (L, 2.5, 2.1), 0, 0.12)
    box(bm, (0, 0, 2.86), (L - .1, 2.3, 0.35), 2, 0.15)
    box(bm, (0, 0, 0.55), (L - .6, 2.0, 0.35), 4)
    for sx in (-1, 1):
        for w in (-.75, .75):
            for yy in (-1.0, 1.0):
                bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=.42, radius2=.42, depth=.16,
                                      matrix=Matrix.Translation((sx * 3.6 + w, yy, .42)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for yy in (-1.26, 1.26):
        box(bm, (0, yy, 1.15), (L - .1, .02, .22), 1)
        n = 3 if engine else 9
        for i in range(n):
            box(bm, ((i - (n - 1) / 2) * (3.2 if engine else 1.08), yy, 2.0), (.62, .03, .60), 3)
    if engine:
        box(bm, (5.52, 0, 2.1), (.04, 1.7, .6), 3)
        for yy in (-.7, .7):
            box(bm, (5.54, yy, 1.1), (.06, .28, .2), 3)
    return F.obj("Coach", bm, [M["blue"], M["band"], M["roof"], M["glow"], M["iron"]])


TRAIN = [(keep(EXT, coach(i == 0)), -11.5 * i) for i in range(11)]
sun = keep(EXT, F.light("SUN", (0, 0, 10), 4.2, (1.0, 0.62, 0.32), 0.03))
sun.rotation_euler = (Vector((0, 0, 0)) - Vector((60, 62, 30))).to_track_quat("-Z", "Y").to_euler()
fill = keep(EXT, F.light("SUN", (0, 0, 10), 0.8, (0.55, 0.68, 1.0), 0.4))
fill.rotation_euler = (math.radians(38), 0, math.radians(-15))

# ---- inside: the coach. They sit on the long bench at y = 0, the commuters face them at y = -2.6
IX = 500.0
O = Vector((IX, 0, 0))
AISLE = -1.36                       # the middle of the aisle: the two sides mirror round it
W_IN = 0.52                         # bench wall behind their backs


def side(sign):
    """One side of the coach. sign 1: behind the heroes. -1: behind the commuters."""
    def Y(y):
        return y if sign > 0 else 2 * AISLE - y
    bm = bmesh.new()
    wy = Y(W_IN)
    win = [(-3.45 + 1.38 * i) for i in range(6)]
    box(bm, (0, wy, 0.42), (9, 0.08, 0.96), 0)               # below the windows
    box(bm, (0, wy, 1.98), (9, 0.08, 0.72), 0)               # above
    for i in range(7):
        box(bm, (-4.14 + 1.38 * i, wy, 1.26), (0.36, 0.074, 0.76), 0)
    for x in win:
        for z in (0.89, 1.63):
            box(bm, (x, wy - .03 * sign, z), (1.06, 0.12, 0.05), 1)
        for dx in (-.52, .52):
            box(bm, (x + dx, wy - .03 * sign, 1.26), (0.05, 0.12, 0.78), 1)
        for k in range(1, 5):                                   # the bars of an Indian coach window
            F.tube(bm, [(x - .5, wy, 0.9 + k * 0.145), (x + .5, wy, 0.9 + k * 0.145)], 0.010, 6, 2)
    keep(INT, F.obj("Side", bm, [M["wall"], M["trim"], M["steel"]], False, O))
    bm = bmesh.new()
    for i in range(6):
        x = -3.45 + 1.38 * i
        box(bm, (x, Y(0.16), 0.33), (1.33, 0.52, 0.13), 0, 0.045)
        box(bm, (x, Y(0.42), 0.62), (1.33, 0.10, 0.46), 0, 0.04)
    box(bm, (0, Y(0.20), 0.13), (9, 0.36, 0.26), 1)
    keep(INT, F.obj("Bench", bm, [M["seat"], M["trim"]], True, O))
    bm = bmesh.new()                                            # luggage rack
    for k in range(4):
        F.tube(bm, [(-4.4, Y(0.42 - k * .11), 1.86), (4.4, Y(0.42 - k * .11), 1.86)], 0.011, 6)
    for i in range(7):
        F.tube(bm, [(-4.14 + 1.38 * i, Y(0.5), 1.72), (-4.14 + 1.38 * i, Y(0.08), 1.87)], 0.013, 6)
    keep(INT, F.obj("Rack", bm, M["steel"], True, O))
    for i, (x, w, m) in enumerate(((-1.5, .62, "bag"), (.9, .5, "bag2"), (2.4, .7, "bag"))):
        bm = bmesh.new()
        box(bm, (0, 0, 0), (w, .30, .28), 0, 0.09)
        o = keep(INT, F.obj("Luggage", bm, M[m], True, O + Vector((x * sign + .3, Y(0.26), 2.02))))
        o.rotation_euler.z = R.uniform(-.1, .1)


side(1)
side(-1)
bm = bmesh.new()
box(bm, (0, AISLE, -0.03), (9, 4, 0.06), 0)
box(bm, (0, AISLE, 2.38), (9, 4, 0.06), 1)
for sx in (-4.5, 4.5):
    box(bm, (sx, AISLE, 1.2), (0.08, 4, 2.5), 1)
keep(INT, F.obj("FloorCeiling", bm, [M["floor"], M["wall"]], False, O))
bm = bmesh.new()
F.tube(bm, [(-4.4, AISLE + .5, 1.98), (4.4, AISLE + .5, 1.98)], 0.014, 6)
F.tube(bm, [(-4.4, AISLE - .5, 1.98), (4.4, AISLE - .5, 1.98)], 0.014, 6)
keep(INT, F.obj("Rails", bm, M["steel"], True, O))
HANDLES = []
for i in range(14):                                             # hanging handles that swing with the train
    bm = bmesh.new()
    F.tube(bm, [(0, 0, 0), (0, 0, -.16)], 0.009, 5)
    F.tube(bm, [(math.sin(a / 14 * math.tau) * .055, 0, -.215 + math.cos(a / 14 * math.tau) * .055) for a in range(15)], 0.010, 6)
    o = keep(INT, F.obj("Handle", bm, M["trim"], True, O + Vector((-3.6 + (i // 2) * 1.2, AISLE + (.5 if i % 2 else -.5), 1.98))))
    HANDLES.append((o, R.uniform(0, 6)))
bm = bmesh.new()
for x in (-2.6, 0, 2.6):
    F.tube(bm, [(x - .5, AISLE, 2.31), (x + .5, AISLE, 2.31)], 0.022, 8)
keep(INT, F.obj("Tubes", bm, tube_m, True, O))
lamps = [keep(INT, F.light("AREA", O + Vector((x, AISLE, 2.26)), 14, (0.92, 1.0, 0.94), 0.8)) for x in (-2.6, 0, 2.6)]
dawn = keep(INT, F.light("AREA", O + Vector((1.6, 3.2, 2.5)), 150, (1.0, 0.66, 0.36), 1.4, O + Vector((0, -.6, .7))))
dawn2 = keep(INT, F.light("AREA", O + Vector((-1.0, 2 * AISLE - 3.2, 2.2)), 110, (1.0, 0.76, 0.52), 1.4, O + Vector((0, 0, .8))))
key = keep(INT, F.light("AREA", O + Vector((.7, -1.7, 1.6)), 9, (1.0, 0.84, 0.68), 0.9, O + Vector((0, .1, .9))))
green = keep(INT, F.light("AREA", O + Vector((0, -1.9, 1.15)), 0, (0.25, 1.0, 0.4), 1.4, O + Vector((0, .1, .95))))
# the land sliding past both windows
SLIDE = []
for sgn in (1, -1):
    base = W_IN if sgn > 0 else 2 * AISLE - W_IN
    bm = bmesh.new()
    box(bm, (0, base + sgn * 45, -1.2), (260, 88, 0.05))
    keep(INT, F.obj("Fields", bm, M["paddy"], False, O))
    for i in range(34):
        y = base + sgn * R.uniform(5, 40)
        SLIDE.append((keep(INT, palm(0, y, -1.3, R.uniform(.7, 1.0))), R.uniform(0, 90), y, 90))
    for i in range(16):
        y = base + sgn * R.uniform(45, 70)
        s = R.uniform(7, 14)
        SLIDE.append((keep(INT, F.rock(f"Hill{sgn}{i}", 40 + i, (s * 1.8, s, s * .75), M["grass"], 4, .3, False)), i * 10.0, y, 160))
    bm = bmesh.new()
    box(bm, (0, base + sgn * 90, 20), (420, .1, 90))
    keep(INT, F.obj("Sky", bm, sky_m, False, O))
bm = bmesh.new()
for sgn in (1, -1):
    box(bm, (0, (W_IN if sgn > 0 else 2 * AISLE - W_IN) + sgn * .8, 1), (30, .05, 8))
TUNNEL = keep(INT, F.obj("TunnelWall", bm, F.mat("TunnelStone", (0.03, 0.03, 0.035), 0.95, bump=.6, bump_scale=3), False, O))

# ---- the thief's phone
PH = Vector((IX + 60, 0, 0))
PHONE = []


def phone_mesh():
    bm = bmesh.new()
    box(bm, (0, 0, 0), (0.078, 0.160, 0.009), 0, 0.004)
    box(bm, (0, 0, 0.0050), (0.070, 0.148, 0.0006), 1)
    z = 0.0056
    r = random.Random(3)
    for i in range(5):
        y = -.052 + i * .024 + r.uniform(-.004, .004)
        box(bm, (0, y, z), (0.070, 0.0022 if i != 2 else .0045, .0003), 2)
    for i in range(4):
        x = -.025 + i * .017 + r.uniform(-.003, .003)
        box(bm, (x, 0.0, z), (0.0018 if i != 1 else .004, 0.120, .0003), 2)
    box(bm, (0, .0675, z), (0.070, 0.0125, .0004), 4)
    F.tube(bm, [(-.030, -.055, z + .0006), (-.0085, -.052, z + .0006), (-.0085, -.006, z + .0006), (.012, -.003, z + .0006), (.012, .026, z + .0006)], 0.0013, 6, 3)
    return bm


ph_m = [F.mat("PhoneBody", (0.02, 0.02, 0.025), 0.3, .4), F.mat("PhoneScreen", (0, 0, 0), .2, emit=(0.035, 0.055, 0.10), strength=1.4), F.mat("PhoneRoad", (0, 0, 0), .5, emit=(0.22, 0.33, 0.50), strength=1.2),
        F.mat("PhoneRoute", (0, 0, 0), .5, emit=(0.1, 0.55, 1.0), strength=3.2), F.mat("PhoneBar", (0, 0, 0), .5, emit=(0.16, 0.22, 0.34), strength=1.2)]
phone = keep(INT, F.obj("Phone", phone_mesh(), ph_m, False))
pin_m = F.mat("PhonePin", (0, 0, 0), .5, emit=(0.15, 1.0, 0.4), strength=5)
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=.0042, matrix=Matrix.Translation((.012, .026, .0125)))
bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=0.0002, radius2=.0036, depth=.007, matrix=Matrix.Translation((.012, .026, .0085)))
pin = keep(INT, F.obj("Pin", bm, pin_m, True))
bm = bmesh.new()
F.tube(bm, [(math.cos(a / 24 * math.tau), math.sin(a / 24 * math.tau), 0) for a in range(25)], 0.05, 5)
ripple = keep(INT, F.obj("Ripple", bm, pin_m, True))

F.fog_all()
F.cheap_light()
print("built", round(time.time() - T0, 1), "s", TOTAL, "frames")


# ------------------------------------------------------------------ acting
def show(lst, on):
    for o in lst:
        o.hide_render = not on


def sit(who, t, x, y=0.02, face=-1, lean=0.0, to=0.0, nod=0.0, clip="Sitting_Idle_Loop"):
    who.hide(False)
    who.place(IX + x, y, -0.02, (0, face))
    who.play(clip, t * 0.8 + x * 3)
    who.turn("spine_01", (0, 1, 0), lean + 0.7 * math.sin(t * 2.1))   # the sway of the train
    who.turn("neck_01", (0, 0, 1), to * 0.4)
    who.turn("Head", (0, 0, 1), to * 0.6)
    who.turn("Head", (1, 0, 0), nod)


def speaking(name, shot, u):
    return any(s == shot and w == name and a <= u <= b for s, a, b, w, _ in LINES)


def talk(who, t, on, amp=1.8):
    if on:
        who.turn("Head", (1, 0, 0), amp * math.sin(t * 7.5) * (0.6 + 0.4 * math.sin(t * 2.3)))
        who.turn("Head", (0, 1, 0), amp * 0.6 * math.sin(t * 3.7))


def put_phone(m, t):
    phone.matrix_world = pin.matrix_world = m
    k = (t * 0.9) % 1.0
    ripple.matrix_world = m @ Matrix.Translation((.012, .026, .0064)) @ Matrix.Diagonal((.003 + .016 * k, .003 + .016 * k, .006 * (1 - k), 1))


def emit(m, s):
    m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = s


def stage(t):
    name, u = SHOTS[-1][0], t - START[SHOTS[-1][0]][0]
    for n, d in SHOTS:
        if t < START[n][0] + d - 1e-6:
            name, u = n, t - START[n][0]
            break
    out = name == "viaduct"
    show(EXT, out)
    show(INT, not out)
    for w in [ana, ash] + crowd:
        w.hide(True)
    if out:
        F.sky((0.55, 0.48, 0.62), 0.55)
        F.set_fog((0.80, 0.37, 0.20), 0.0058, 22.0)
        head = -34 + 15.5 * u
        for o, dx in TRAIN:
            o.location = (head + dx, 0, DECK + 0.16)
        k = smooth(-0.6, 6.0, u)
        F.aim(cam, (mix(-19, -13, k), mix(-29, -26, k), mix(6.4, 8.6, k)), (mix(1, 7, k), 6, mix(9.0, 9.6, k)), 27, None, t=t)
    else:
        dark = smooth(DARK - .12, DARK + .12, t)
        F.sky((0.55, 0.48, 0.42), mix(0.35, 0.02, dark))
        F.set_fog(tuple(mix(a, b, dark) for a, b in zip((0.85, 0.42, 0.24), (0.01, 0.015, 0.02))), mix(0.011, 0.03, dark), 3.5)
        for o, x, y, L in SLIDE:
            v = 19.0 if L == 90 else 19.0
            o.location = (IX + (x - v * t) % L - L / 2, y, -1.3 if L == 90 else -2.0)
        TUNNEL.hide_render = dark < 0.5
        # the lamps stutter as the tunnel takes the light, then come back weak and sickly
        d = t - DARK
        fl = 1.0
        if d > 0:
            fl = 0.05 if d < .9 else (0.45 if math.sin(d * 37) * math.sin(d * 11.3) > -0.15 else 0.16) * smooth(.9, 1.6, d)
        emit(tube_m, mix(3.0, 5.0 * fl, dark))
        for l in lamps:
            l.data.energy = mix(13, 44 * fl, dark)
        flick = 0.82 + 0.18 * math.sin(t * 5.3) * math.sin(t * 3.1 + 1)     # trees passing in front of the sun
        dawn.data.energy, dawn2.data.energy = 420 * flick * (1 - dark), 330 * flick * (1 - dark)
        key.data.energy = mix(26, 3.0, dark)
        up = smooth(RISE, RISE + 0.35, t)
        green.data.energy = 7 * up
        for i, (o, ph) in enumerate(HANDLES):
            o.rotation_euler = (0.05 * math.sin(t * 2.3 + ph), 0.16 * math.sin(t * 2.1 + ph * .3), 0)
        for i, m in enumerate(EYES):
            r = smooth(RISE + (0.0, -.25, .18, .32)[i], RISE + (0.0, -.25, .18, .32)[i] + .15, t)
            emit(m, 16 * r)
        cy = 2 * AISLE - 0.02
        for i, z in enumerate(crowd):
            r = smooth(RISE + (0.0, -.25, .18, .32)[i], RISE + (0.0, -.25, .18, .32)[i] + .22, t)
            jerk = r * 5 * math.sin(t * 26 + i) * (1 - smooth(RISE + .4, RISE + 1.0, t))
            sit(z, t + i * 2, (-1.62, -.52, .52, 1.62)[i], cy, 1, (4, -3, 5, -4)[i], jerk, mix(34, -8, r), "Sit")
            z.turn("spine_02", (1, 0, 0), mix(16, 6, r))
        s1, s2 = speaking("Ana", name, u), speaking("Ash", name, u)
        cam_rock = 0.006 * math.sin(t * 2.1)
        if name == "phone":
            m = Matrix.Translation(PH) @ Matrix.Rotation(math.radians(-8 + 1.5 * math.sin(t)), 4, "Z")
            put_phone(m, t)
            key.location = PH + Vector((.3, -.3, .5))
            show(INT, False)
            for o in (phone, pin, ripple, key):
                o.hide_render = False
            F.sky((0.30, 0.22, 0.16), .5)
            k = smooth(0, 2.8, u)
            F.aim(cam, PH + Vector((mix(-.03, .004, k), mix(-.15, -.075, k), mix(.17, .12, k))), PH + Vector((mix(0, .010, k), mix(0, .020, k), 0.004)), 40, PH + Vector((.012, .026, .008)), 5.6, t=0)
            return name, u
        key.location = O + Vector((.7, -1.7, 1.6))
        if name == "seat":
            lk = smooth(4.0, 4.7, u)
            sit(ana, t, -.24, lean=3, to=mix(10, 20, lk), nod=mix(9, -4, lk))
            sit(ash, t, .24, lean=-3, to=mix(-22, -28, lk), nod=mix(7, -4, lk))
            talk(ana, t, s1)
            talk(ash, t, s2)
            hand = O + Vector((-.20, -.27, .67))
            ana.reach("l", hand + Vector((.055, .02, -.03)), 1.0, fingers=(-.5, -.35, .55), palm=(-.6, .5, .5))
            ana.reach("r", hand + Vector((-.065, .02, -.03)), 1.0, fingers=(.5, -.35, .55), palm=(.6, .5, .5))
            m = Matrix.Translation(hand + Vector((0, -.012, .045))) @ Matrix.Rotation(math.radians(62), 4, "X") @ Matrix.Rotation(math.pi, 4, "Y") @ Matrix.Rotation(math.pi, 4, "Z")
            put_phone(m, t)
            ana.face.set(t, worry=.7, look=(8 * lk, mix(-10, 0, lk)), seed=.4)
            ash.face.set(t, worry=.4, look=(-10, mix(-8, 0, lk)), seed=1.5)
            k = u / 8.4
            F.aim(cam, O + Vector((mix(-.35, -.10, k), mix(-2.05, -1.80, k), mix(1.14, 1.10, k))), O + Vector((0, .05, .985 + cam_rock)), 38, O + Vector((0, 0, .95)), 2.0, t=t)
        else:
            put_phone(Matrix.Translation(PH), t)
            a = smooth(.2, .8, u) if name == "uneasy" else 1.0
            sit(ana, t, -.20, lean=4, to=mix(16, -4, a), nod=mix(6, -5, a))
            sit(ash, t, .22, lean=-3, to=mix(-20, 4, smooth(1.8, 2.4, u) if name == "uneasy" else 1.0), nod=-4)
            talk(ana, t, s1)
            talk(ash, t, s2)
            ana.face.set(t, worry=1.0, look=(0, 0), seed=.2)
            ash.face.set(t, worry=.6 if name == "uneasy" else .1, anger=0 if name == "uneasy" else .8, look=(0, 0), seed=2.0)
            hand = O + Vector((.0, -.22, .52))
            ana.reach("l", hand + Vector((-.045, .03, 0)), 1.0, fingers=(.75, -.6, -.15), palm=(.1, .1, -1))
            ash.reach("r", hand + Vector((.055, .03, .028)), 1.0, fingers=(-.8, -.55, -.2), palm=(-.1, -.1, -1))
            if name == "uneasy":
                F.aim(cam, O + Vector((-.32, mix(-1.75, -1.60, u / 3.6), 1.06)), O + Vector((-.04, .05, .98 + cam_rock)), 38, O + Vector((-.2, 0, 1.0)), 1.8, t=t)
            elif name == "tunnel":
                k = smooth(0, 5.2, u)
                F.aim(cam, O + Vector((mix(.75, .35, k), mix(-.42, -.80, k), mix(1.22, 1.10, k))), O + Vector((mix(-.10, 0, k), cy, .95 + cam_rock)), 30, O + Vector((-.5, cy, 1.0)), 3.2, shake=.006 * up, t=t)
                ana.hide(True)
                ash.hide(True)
            else:
                lift = smooth(.2, .9, u)
                ash.reach("l", O + Vector((-.05, -.42, .92)), lift, fingers=(-1, -.1, .1), palm=(0, 1, 0))  # an arm across her
                F.aim(cam, O + Vector((mix(.25, .12, u / 5), mix(-1.72, -1.50, u / 5), 1.02)), O + Vector((.02, .05, .96 + cam_rock)), 36, O + Vector((.1, 0, 1.0)), 2.0, shake=.003, t=t)
    for w in [ana, ash] + crowd:
        F.sync(w)
    return name, u


# ------------------------------------------------------------------ render
os.makedirs(A.out, exist_ok=True)
json.dump({"scene": "train_to_mumbai", "fps": F.FPS, "total": TOTAL, "shots": SHOTS, "lines": LINES, "start": {k: v[0] for k, v in START.items()},
           "caption": "The morning train to Mumbai", "dark": DARK, "rise": RISE, "end": "black"}, open(os.path.join(A.out, "meta.json"), "w"))
F.render_frames(A, TOTAL, stage, cam, WHO)
