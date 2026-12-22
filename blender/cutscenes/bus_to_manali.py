"""Mumbai to Manali, "The last bus": the story scene between level 2 and level 3.

A painted hill bus climbs into a storm. Chai, the masked man's notebook, trekkers who stand too still, and then a
figure in the headlights. The driver is gone, so Ash and Ana walk the last stretch, into the blizzard (level 3).

  python cutscenes/bus_to_manali.py --out DIR [--frames 60,200] [--from F] [--to F] [--step N] [--scale 1.0] [--samples 24]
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
from mathutils import Matrix, Vector, kdtree, noise  # noqa: E402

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

SHOTS = [("road", 5.6), ("chai", 7.8), ("page", 3.4), ("who", 5.0), ("frost", 3.6), ("trekkers", 4.4), ("figure", 4.8), ("driver", 3.8), ("walk", 7.2)]
LINES = [
    ("chai", 0.6, 3.3, "Ash", "Chai, as promised. Only half frozen."),
    ("chai", 3.8, 7.4, "Ana", "He drew this mountain on every page, Ash. And her."),
    ("who", 0.4, 1.9, "Ash", "Who is she?"),
    ("who", 2.3, 4.7, "Ana", "Someone he lost, I think."),
    ("frost", 1.7, 3.5, "Ana", "Ash. Look outside."),
    ("driver", 0.7, 3.5, "Ash", "The driver... he's gone."),
    ("walk", 0.8, 3.2, "Ana", "Then we walk."),
    ("walk", 3.6, 6.3, "Ash", "Hold my hand. Don't let go."),
]
START, _t = {}, 0.0
for n, d in SHOTS:
    START[n] = (_t, d)
    _t += d
TOTAL = int(round(_t * F.FPS))
TURN = START["trekkers"][0] + 1.5     # the trekkers' heads turn
BRAKE = START["figure"][0] + 1.0      # the bus stops for the figure on the road
GONE = START["figure"][0] + 4.0       # the headlights fail, and he is not there any more
EYES_ON = START["walk"][0] + 3.9      # eyes open in the storm behind them

T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cam = F.setup((int(1280 * A.scale), int(720 * A.scale)), A.samples)
CLIPS = ["Idle_Loop", "Walk_Loop", "Sitting_Idle_Loop"]
ana = F.Actor("characters/ana_manali.glb", CLIPS, "Ana")
ash = F.Actor("characters/ash_manali.glb", CLIPS, "Ash")
man = F.Actor("characters/villain.glb", ["Idle_Loop"], "Man")
trek = [F.Actor("characters/trekker.glb", ["Zombie_Idle_Loop"], f"Trekker{i}") for i in range(5)]
F.dress(ana, ash, man)
EYES = F.mat("TrekEye", (0.02, 0.03, 0.03), 0.3, emit=(0.25, 1.0, 0.45), strength=0.0)
PUFF = [(0.32, 0.06, 0.05), (0.05, 0.14, 0.24), (0.34, 0.22, 0.04), (0.06, 0.20, 0.13), (0.22, 0.07, 0.20)]
for i, z in enumerate(trek):
    z.clips["Stand"] = ash.clips["Idle_Loop"]     # same skeleton: they stand like people, only too still
    pm = F.mat(f"TrekPuffer{i}", PUFF[i], 0.85, vary=0.35, bump_scale=5)
    for o in z.meshes:
        for k, m in enumerate(o.data.materials):
            if "Eyes" in m.name:
                o.data.materials[k] = EYES
            elif "Puffer" in m.name:
                o.data.materials[k] = pm
    F.round_off(F.find(z, "Trekker_Puffer")[0], 0.014, 13)
    hat = F.find(z, "Trekker_Beanie")[0]            # the game hat covers their eyes: push it up the forehead
    for v in hat.data.vertices:
        v.co.z = mix(1.734, 1.852, (v.co.z - 1.67) / .16)
    hat.data.materials[0] = F.mat(f"TrekHat{i}", PUFF[(i + 2) % 5], 0.95, vary=.3, bump_scale=30)
WHO = {"Ana": ana, "Ash": ash, "Man": man}
R = random.Random(12)
EXT, INT, WALK, PAGE = [], [], [], []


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


def text(lst, s, size, material, m, parent=None):
    """Raised letters. m places them (they read along x, up along y)."""
    c = bpy.data.curves.new("Text", "FONT")
    c.body, c.size, c.extrude, c.align_x, c.align_y = s, size, 0.006, "CENTER", "CENTER"
    t = bpy.data.objects.new("Text", c)
    me = bpy.data.meshes.new_from_object(t)
    bpy.data.objects.remove(t)
    me.materials.clear()
    me.materials.append(material)
    o = bpy.data.objects.new("Text", me)
    bpy.context.scene.collection.objects.link(o)
    o.matrix_world = m
    if parent:
        o.parent = parent
    return keep(lst, o)


M = {
    "snow": F.mat("SnowGround", (0.76, 0.82, 0.92), 0.75, bump=0.35, bump_scale=2.2),
    "track": F.mat("SnowRoad", (0.40, 0.45, 0.54), 0.6, bump=0.45, bump_scale=2.6, vary=0.30),
    "rock": F.mat("Rock", (0.17, 0.18, 0.22), 0.9, bump=0.7, bump_scale=1.2, vary=0.35),
    "white": F.mat("KerbYellow", (0.80, 0.50, 0.05), 0.8),
    "black": F.mat("KerbBlack", (0.03, 0.03, 0.035), 0.8),
    "teal": F.mat("BusTeal", (0.015, 0.23, 0.25), 0.35),
    "cream": F.mat("BusCream", (0.80, 0.68, 0.44), 0.45),
    "red": F.mat("BusRed", (0.50, 0.04, 0.03), 0.4),
    "pane": F.mat("BusWindow", (0.1, 0.08, 0.05), 0.2, emit=(1.0, 0.60, 0.26), strength=1.7),
    "iron": F.mat("Iron", (0.035, 0.035, 0.04), 0.6, 0.4),
    "head": F.mat("HeadLamp", (0, 0, 0), 1, emit=(1.0, 0.86, 0.58), strength=22),
    "tail": F.mat("TailLamp", (0, 0, 0), 1, emit=(1.0, 0.05, 0.02), strength=6),
    "sign": F.mat("SignText", (0, 0, 0), 1, emit=(1.0, 0.62, 0.15), strength=6),
    "mari": F.mat("Marigold", (0.95, 0.33, 0.02), 0.9, emit=(0.95, 0.30, 0.02), strength=0.12),
    "mari2": F.mat("MarigoldYellow", (0.95, 0.62, 0.04), 0.9, emit=(0.95, 0.55, 0.02), strength=0.12),
    "tarp": F.mat("Tarp", (0.10, 0.17, 0.34), 0.85, bump=0.4, bump_scale=5),
    "bag": F.mat("Bag", (0.42, 0.13, 0.07), 0.85, bump=0.2, bump_scale=14),
    "bag2": F.mat("Bag2", (0.12, 0.26, 0.20), 0.85, bump=0.2, bump_scale=14),
    "wall": F.mat("CabinWall", (0.52, 0.46, 0.34), 0.65),
    "lower": F.mat("CabinLower", (0.03, 0.22, 0.24), 0.5),
    "seat": F.mat("SeatRexine", (0.30, 0.045, 0.05), 0.45, bump=0.15, bump_scale=9),
    "steel": F.mat("Steel", (0.55, 0.56, 0.58), 0.3, 1.0),
    "floor": F.mat("CabinFloor", (0.13, 0.12, 0.12), 0.7, vary=0.2, bump_scale=9),
    "bulb": F.mat("Bulb", (0, 0, 0), 1, emit=(1.0, 0.68, 0.32), strength=11),
    "chai": F.mat("Chai", (0.40, 0.17, 0.06), 0.25),
}


# ------------------------------------------------------------------ the bus, front towards -y, wheels on z = 0
def garland(bm, pts, r=0.045, seed=0):
    rr = random.Random(seed)
    for i, p in enumerate(pts):
        n = len(bm.faces)
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r * rr.uniform(.85, 1.15), matrix=Matrix.Translation(p))
        bm.faces.ensure_lookup_table()
        for f in bm.faces[n:]:
            f.material_index = (i // 3) % 2


def sag(a, b, drop, n):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 0, math.sin(i / n * math.pi) * drop)) for i in range(n + 1)]


def bus(lst):
    root = bpy.data.objects.new("BusRoot", None)
    bpy.context.scene.collection.objects.link(root)
    mine = []
    L = 7.4
    bm = bmesh.new()
    box(bm, (0, 0, 1.02), (2.30, L, 1.05), 0, 0.10)              # lower body
    box(bm, (0, 0, 2.05), (2.26, L - .06, 1.30), 1, 0.16)        # cabin
    box(bm, (0, 0, 2.74), (2.10, L - .3, 0.16), 1, 0.07)
    box(bm, (0, 0, 1.50), (2.34, L + .03, 0.10), 2)              # the red band
    box(bm, (0, 0, 0.60), (2.32, L + .02, 0.05), 2)
    for sx in (-1, 1):
        for i in range(6):
            box(bm, (sx * 1.13, -2.35 + i * 1.02, 2.10), (.03, .84, .66), 3)
        for y in (-2.45, 2.25):
            box(bm, (sx * 1.10, y, .62), (.16, 1.12, .70), 4, 0.05)
            bmesh.ops.create_cone(bm, cap_ends=True, segments=22, radius1=.44, radius2=.44, depth=.26,
                                  matrix=Matrix.Translation((sx * 1.06, y, .44)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    box(bm, (0, -L / 2 - .005, 2.06), (1.92, .04, .74), 3)       # windscreen
    box(bm, (0, -L / 2 - .02, 2.06), (.05, .05, .76), 1)
    box(bm, (0, -L / 2 - .01, 2.60), (1.30, .06, .24), 4)        # destination board
    box(bm, (0, -L / 2 - .02, 1.02), (1.05, .06, .42), 4)        # grille
    for k in range(5):
        box(bm, (0, -L / 2 - .055, .87 + k * .075), (1.0, .02, .022), 5)
    box(bm, (0, -L / 2 - .07, .58), (2.24, .14, .18), 5, 0.04)   # bumper
    box(bm, (0, L / 2 + .005, 2.1), (1.5, .03, .6), 3)
    for sx in (-1, 1):
        F.tube(bm, [(sx * 1.10, -L / 2 + .1, 2.3), (sx * 1.38, -L / 2 - .15, 2.35), (sx * 1.38, -L / 2 - .15, 2.05)], .018, 6, 4)
        box(bm, (sx * 1.38, -L / 2 - .17, 1.98), (.17, .05, .30), 4)
    for sx in (-1, 1):                                          # roof rack
        F.tube(bm, [(sx * .92, -2.9, 2.98), (sx * .92, 3.2, 2.98)], .02, 6, 5)
        for y in (-2.9, -1.4, .1, 1.6, 3.2):
            F.tube(bm, [(sx * .92, y, 2.78), (sx * .92, y, 2.98)], .016, 5, 5)
    for y in (-2.9, -1.4, .1, 1.6, 3.2):
        F.tube(bm, [(-.92, y, 2.98), (.92, y, 2.98)], .014, 5, 5)
    for f in [f for f in bm.faces if len(f.verts) > 8]:
        f.material_index = 4
    mine.append(F.obj("Bus", bm, [M["teal"], M["cream"], M["red"], M["pane"], M["iron"], M["steel"]]))
    bm = bmesh.new()
    for x, y, s, mi in ((-.35, -1.9, (.9, 1.1, .42), 0), (.42, -1.2, (.7, .8, .5), 1), (-.1, .2, (1.5, 1.5, .55), 2), (.3, 2.0, (.9, 1.3, .40), 0), (-.5, 2.2, (.6, .7, .5), 1)):
        box(bm, (x, y, 2.86 + s[2] / 2), s, mi, 0.13)
        box(bm, (x, y, 2.88 + s[2]), (s[0] * .75, s[1] * .75, .07), 3, .03)          # snow on the luggage
    box(bm, (0, 0, 2.835), (1.7, 6.6, .03), 3)
    mine.append(F.obj("RoofLoad", bm, [M["bag"], M["bag2"], M["tarp"], M["snow"]], True))
    bm = bmesh.new()
    garland(bm, sag((-1.02, -L / 2 - .08, 1.66), (0, -L / 2 - .08, 1.66), .20, 17), seed=1)
    garland(bm, sag((0, -L / 2 - .08, 1.66), (1.02, -L / 2 - .08, 1.66), .20, 17), seed=2)
    mine.append(F.obj("Garland", bm, [M["mari"], M["mari2"]], True))
    bm = bmesh.new()
    for sx in (-1, 1):
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=.135, matrix=Matrix.Translation((sx * .80, -L / 2 - .03, 1.02)) @ Matrix.Diagonal((1, .45, 1, 1)))
    lamp_m = M["head"].copy()
    mine.append(F.obj("HeadLamps", bm, lamp_m, True))
    bm = bmesh.new()
    for sx in (-1, 1):
        box(bm, (sx * .95, L / 2 + .02, 1.05), (.16, .03, .26))
    mine.append(F.obj("TailLamps", bm, M["tail"]))
    front = Matrix.Translation((0, -L / 2 - .045, 2.60)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    text(mine, "MANALI", .21, M["sign"], front)
    beams = []
    for sx in (-1, 1):
        s = F.light("SPOT", (sx * .80, -L / 2 - .15, 1.02), 900, (1.0, .82, .55), .08, (sx * 1.0, -L / 2 - 12, .2), 62)
        beams.append(s)
        mine.append(s)
    for o in mine:
        m = o.matrix_world.copy() if o.type != "LIGHT" else None
        o.parent = root
        if m is not None:
            o.matrix_world = m
    lst += mine
    return root, beams, lamp_m


# ------------------------------------------------------------------ pines and peaks, from the game's Manali map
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
        if m and "Leaf" in m.name and not m.get("snowy"):   # snow lying on the branches
            m["snowy"] = True
            nt = m.node_tree
            b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            geo, nz, ramp, mx = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeTexNoise", "ShaderNodeValToRGB", "ShaderNodeMixRGB"))
            nz.inputs["Scale"].default_value = 1.6
            ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.42, 0.60
            nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
            nt.links.new(nz.outputs[0], ramp.inputs[0])
            nt.links.new(ramp.outputs[0], mx.inputs[0])
            if b.inputs["Base Color"].links:
                nt.links.new(b.inputs["Base Color"].links[0].from_socket, mx.inputs[1])
            mx.inputs[2].default_value = (0.72, 0.79, 0.90, 1)
            nt.links.new(mx.outputs[0], b.inputs["Base Color"])


def pine(lst, x, y, z, s=1.0):
    o = bpy.data.objects.new("Pine", R.choice(PINES))
    o.location, o.rotation_euler, o.scale = (x, y, z), (0, 0, R.uniform(0, 6)), (s, s, s)
    bpy.context.scene.collection.objects.link(o)
    return keep(lst, o)


PEAK = F.mat("Peak", (0.50, 0.58, 0.72), 0.9, vary=0.45, bump_scale=0.08)


def peak(lst, seed, at, w, h):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=28, radius1=1, radius2=0.0, depth=1)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=5, use_grid_fill=True)
    for v in bm.verts:
        k = 0.5 - v.co.z
        n = noise.noise(Vector((v.co.x * 2.6 + seed * 9, v.co.y * 2.6, v.co.z * 2.4))) + 0.5 * noise.noise(Vector((v.co.x * 6 + seed, v.co.y * 6, v.co.z * 5)))
        v.co = Vector((v.co.x * w * (1 + .35 * n), v.co.y * w * (1 + .35 * n), (0.5 + v.co.z) * h * (1 + 0.12 * n * k) - 3))
    return keep(lst, F.obj("Peak", bm, PEAK, False, at))


# ------------------------------------------------------------------ outside: hairpin bends up the mountain
def slope(x, y):
    return 0.50 * y + 2.2 * noise.noise(Vector((x * .045, y * .045, 2))) + 0.7 * noise.noise(Vector((x * .15, y * .15, 7)))


PATH = []
N = 1500
for i in range(N + 1):
    a = mix(-1.5 * math.pi, 4.5 * math.pi, i / N)
    x, y = 27 * math.sin(a), 4.6 * a + 6
    PATH.append(Vector((x, y, 0.50 * y + .3)))
KD = kdtree.KDTree(len(PATH))
for i, p in enumerate(PATH):
    KD.insert((p.x, p.y, 0), i)
KD.balance()
LEN = [0.0]
for p, q in zip(PATH, PATH[1:]):
    LEN.append(LEN[-1] + (q - p).length)


def on_path(s):
    import bisect
    i = min(max(bisect.bisect(LEN, s) - 1, 0), N - 1)
    k = (s - LEN[i]) / (LEN[i + 1] - LEN[i])
    return PATH[i].lerp(PATH[i + 1], k)


def land(x, y):
    _, i, d = KD.find((x, y, 0))
    return mix(PATH[i].z, slope(x, y), smooth(2.3, 5.2, d)), d


bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=230, y_segments=230, size=1)
road_d = {}
for v in bm.verts:
    x, y = v.co.x * 75, v.co.y * 70 + 30
    z, d = land(x, y)
    v.co = Vector((x, y, z))
    road_d[v] = d
for f in bm.faces:
    if sum(road_d[v] for v in f.verts) / len(f.verts) < 2.15:
        f.material_index = 1
    elif f.normal.z < 0.80:
        f.material_index = 2
keep(EXT, F.obj("Mountain", bm, [M["snow"], M["track"], M["rock"]], True))
bm = bmesh.new()                                  # painted kerb stones on the outer edge
s, k = 0.0, 0
while s < LEN[-1] - 1:
    p, q = on_path(s), on_path(s + .4)
    d = (q - p).normalized()
    side = Vector((d.y, -d.x, 0)).normalized()
    side = side if side.y < 0 or abs(d.x) < .35 else -side
    m = Matrix.Translation(p + side * 2.25 + Vector((0, 0, .22))) @ Matrix.Rotation(math.atan2(d.y, d.x), 4, "Z") @ Matrix.Diagonal((.86, .26, .52, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = k % 2
    s, k = s + 1.12, k + 1
keep(EXT, F.obj("Kerbs", bm, [M["white"], M["black"]]))
n = 0
while n < 210:
    x, y = R.uniform(-72, 72), R.uniform(-34, 95)
    z, d = land(x, y)
    if d < 4.2:
        continue
    pine(EXT, x, y, z - .25, R.uniform(.55, 1.05))
    n += 1
for i in range(26):
    x, y = R.uniform(-55, 55), R.uniform(-20, 80)
    z, d = land(x, y)
    if d > 4.4:
        sz = R.uniform(.7, 2.0)
        keep(EXT, F.rock(f"Crag{i}", i + 5, (sz, sz, sz * .9), M["rock"], 3, .4, True, (x, y, z)))
for i, (x, y, w, h) in enumerate(((-120, 190, 70, 120), (-40, 230, 75, 165), (50, 210, 70, 135), (130, 200, 70, 125), (-200, 210, 80, 110), (210, 220, 80, 115))):
    peak(EXT, i, (x, y, 10), w, h)
BUS_A, BEAM_A, LAMP_A = bus(EXT)
sun = keep(EXT, F.light("SUN", (0, 0, 10), 1.0, (0.70, 0.80, 1.0), 0.25))
sun.rotation_euler = (math.radians(50), 0, math.radians(-35))

# ------------------------------------------------------------------ inside: the bus drives towards -y, Ana by the window (x < 0)
IX = 500.0
O = Vector((IX, 0, 0))
WX, EX, FY, BY, TOP = -0.74, 2.02, -4.6, 3.6, 2.06      # window wall, far wall, windscreen, back, ceiling
GZ = -1.0                                             # the ground outside
WINS = [-4.0 + 1.22 * i for i in range(7)]            # window centres along y; WINS[3] is Ana's
bm = bmesh.new()
for sx, wx in ((-1, WX), (1, EX)):
    for lo, hi, mi in ((-.03, .52, 1), (.52, .74, 0), (1.52, TOP, 0)):
        box(bm, (wx, (FY + BY) / 2, (lo + hi) / 2), (.06, BY - FY, hi - lo), mi)
    for a, b in zip([FY] + [w + .53 for w in WINS], [w - .53 for w in WINS] + [BY]):
        if b > a:
            box(bm, (wx, (a + b) / 2, 1.13), (.055, b - a, .80), 0)
    for w in WINS:
        for z in (.75, 1.51):
            box(bm, (wx - .02 * sx, w, z), (.09, 1.08, .035), 2)
        for dy in ((-.53, .53) if w == WINS[3] and sx < 0 else (-.53, 0, .53)):
            box(bm, (wx - .02 * sx, w + dy, 1.13), (.07 if dy else .045, .035, .76), 2)
box(bm, ((WX + EX) / 2, (FY + BY) / 2, -.03), (EX - WX, BY - FY, .06), 3)
box(bm, ((WX + EX) / 2, (FY + BY) / 2, TOP + .03), (EX - WX, BY - FY, .06), 0)
box(bm, ((WX + EX) / 2, BY, 1.0), (EX - WX, .06, 2.1), 0)
keep(INT, F.obj("Cabin", bm, [M["wall"], M["lower"], M["steel"], M["floor"]], False, O))


def bench(x, y, w=.98):
    bm = bmesh.new()
    box(bm, (x, y + .15, .34), (w, .50, .13), 0, .045)
    box(bm, (x, y + .43, .74), (w, .11, .72), 0, .045)
    box(bm, (x, y + .16, .14), (w * .8, .30, .28), 1)
    F.tube(bm, [(x - w / 2 + .05, y + .47, 1.06), (x - w / 2 + .05, y + .47, 1.16), (x + w / 2 - .05, y + .47, 1.16), (x + w / 2 - .05, y + .47, 1.06)], .016, 7, 2)
    return keep(INT, F.obj("Seat", bm, [M["seat"], M["iron"], M["steel"]], True, O))


for y in (0, .98, 1.96, 2.9):
    bench(-.02, y, 1.10)
    bench(1.52, y, .92)
FRONT_ROWS = [bench(-.02, -1.5, 1.10), bench(-.02, -2.5, 1.10), bench(1.52, -.98, .92), bench(1.52, -1.96, .92)]
bm = bmesh.new()                                   # luggage racks and the grab rail
for x0, x1 in ((WX + .02, WX + .34), (EX - .34, EX - .02)):
    for k in range(4):
        F.tube(bm, [(mix(x0, x1, k / 3), FY + .5, 1.66), (mix(x0, x1, k / 3), BY, 1.66)], .010, 6)
    for i in range(7):
        F.tube(bm, [(x0, FY + .6 + i * 1.2, 1.66), (x1, FY + .6 + i * 1.2, 1.66)], .012, 6)
F.tube(bm, [(.72, FY + .5, 1.88), (.72, BY, 1.88)], .015, 7)
keep(INT, F.obj("Racks", bm, M["steel"], True, O))
for x, y, w, m in ((WX + .19, 1.3, .55, "bag"), (WX + .19, 2.2, .7, "bag2"), (EX - .19, .4, .6, "bag2"), (EX - .19, 1.6, .5, "bag"), (WX + .19, .55, .42, "tarp")):
    bm = bmesh.new()
    box(bm, (0, 0, 0), (.30, w, .24), 0, .08)
    keep(INT, F.obj("Luggage", bm, M[m], True, O + Vector((x, y, 1.80))))
bm = bmesh.new()                                   # little curtains, tied at the posts
for i, w in enumerate(WINS):
    for side_ in (-1, 1):
        rows = []
        for j in range(9):
            q = j / 8
            wd = .16 - .09 * math.sin(min(1, q * 1.25) * math.pi) ** 2
            rows.append([bm.verts.new((WX + .055 + .014 * math.sin(k * 1.9), w + side_ * (.52 - wd * k / 8), 1.50 - .70 * q)) for k in range(9)])
        for a, b in zip(rows, rows[1:]):
            for k in range(8):
                bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
keep(INT, F.obj("Curtains", bm, F.mat("Curtain", (0.62, 0.30, 0.05), 0.9), True, O))
bm = bmesh.new()
for y in (-3.2, -1.2, .7, 2.6):
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=.05, matrix=Matrix.Translation((.66, y, TOP - .05)) @ Matrix.Diagonal((1, 1, .7, 1)))
keep(INT, F.obj("CabinBulbs", bm, M["bulb"], True, O))
lamps = [keep(INT, F.light("POINT", O + Vector((.66, y, TOP - .16)), 11, (1.0, 0.66, 0.34), .09)) for y in (-3.2, -1.2, .7, 2.6)]
key = keep(INT, F.light("AREA", O + Vector((.7, -1.7, 1.6)), 9, (1.0, 0.76, 0.52), .8, O + Vector((0, .1, .9))))
cold = keep(INT, F.light("AREA", O + Vector((WX - 1.3, -.6, 1.7)), 42, (0.55, 0.72, 1.0), 1.6, O + Vector((0, 0, .8))))
cold2 = keep(INT, F.light("AREA", O + Vector((EX + 1.4, -.6, 1.7)), 34, (0.55, 0.72, 1.0), 1.6, O + Vector((.6, 0, .8))))

# ---- the front: windscreen, dashboard, the driver's place on the right of the bus (x < 0), the door on the left
bm = bmesh.new()
box(bm, ((WX + EX) / 2, FY, .40), (EX - WX, .08, .86), 1)
box(bm, ((WX + EX) / 2, FY, TOP - .14), (EX - WX, .08, .30), 0)
for x in (WX + .05, .98, EX - .05):
    box(bm, (x, FY, 1.35), (.07, .07, 1.1), 2)
box(bm, (.05, FY + .24, .78), (1.5, .46, .14), 1, .05)
keep(INT, F.obj("Front", bm, [M["wall"], M["lower"], M["steel"]], False, O))
bm = bmesh.new()
garland(bm, sag((WX + .08, FY + .10, 1.84), (.98, FY + .10, 1.84), .16, 30), .030, 4)
garland(bm, sag((.98, FY + .10, 1.84), (EX - .08, FY + .10, 1.84), .16, 34), .030, 5)
keep(INT, F.obj("CabinGarland", bm, [M["mari"], M["mari2"]], True, O))
WHEEL_AT = O + Vector((-.22, FY + .62, 1.00))
bm = bmesh.new()
ring = [(math.cos(a / 28 * math.tau) * .235, math.sin(a / 28 * math.tau) * .235, 0) for a in range(29)]
F.tube(bm, ring, .017, 8)
for a in (0.5, 2.6, 4.7):
    F.tube(bm, [(0, 0, -.03), (math.cos(a) * .23, math.sin(a) * .23, 0)], .013, 6)
bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=.05, matrix=Matrix.Diagonal((1, 1, .5, 1)))
WHEEL = keep(INT, F.obj("SteeringWheel", bm, M["iron"], True))
bm = bmesh.new()
F.tube(bm, [(-.22, FY + .62, .98), (-.22, FY + .30, .70)], .022, 8)
box(bm, (-.22, FY + 1.14, .42), (.50, .46, .12), 1, .045)
box(bm, (-.22, FY + 1.38, .74), (.48, .10, .62), 1, .045)
box(bm, (-.22, FY + 1.14, .18), (.34, .30, .36), 0)
F.tube(bm, [(.28, FY + .75, 0), (.32, FY + .70, .62)], .013, 6)
bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=.035, matrix=Matrix.Translation((.32, FY + .70, .64)))
keep(INT, F.obj("DriverSeat", bm, [M["iron"], M["seat"]], True, O))
CAP = keep(INT, F._lathe("DriverCap", [(.095, 0), (.10, .03), (.085, .075), (.05, .095), (.001, .10)], F.mat("Khaki", (.30, .22, .10), .9), 1, 1.12, 32))
CAP.location = O + Vector((-.20, FY + 1.10, .485))
bm = bmesh.new()                                   # the open door: a hole of cold light at the front left
box(bm, (0, 0, 0), (.015, .80, 1.55), 0)
DOOR = keep(INT, F.obj("DoorLight", bm, F.mat("DoorSnowLight", (0, 0, 0), 1, emit=(.50, .62, .82), strength=.75), False, O + Vector((EX - .035, FY + .72, .85))))
bm = bmesh.new()
for dy in (-.40, .40):
    box(bm, (0, dy, 0), (.05, .04, 1.60), 0)
box(bm, (0, 0, .80), (.05, .84, .04), 0)
for k, dx in ((0, .0), (1, .30)):                  # the two folded leaves
    box(bm, (-.16, .42 + k * .05, 0), (.32, .025, 1.52), 1)
DOORF = keep(INT, F.obj("DoorFrame", bm, [M["steel"], M["lower"]], False, DOOR.location.copy()))
door_l = keep(INT, F.light("AREA", O + Vector((EX - .15, FY + .72, 1.0)), 0, (0.6, 0.75, 1.0), .9, O + Vector((0, FY + 1.2, .6))))
bm = bmesh.new()                                   # snow blown in over the steps
bmesh.ops.create_grid(bm, x_segments=30, y_segments=30, size=.75)
for v in bm.verts:
    d = v.co.length / .75
    v.co.z = max(-.02, .13 * (1 - d) + .05 * noise.noise(v.co * 5))
DRIFT = keep(INT, F.obj("Drift", bm, M["snow"], True, O + Vector((EX - .35, FY + .80, 0))))


# ---- frost on the glass, with a hole that Ana wipes clear
def frost_mat(name, base):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N_, L_ = nt.nodes.new, nt.links.new
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (.62, .74, .90, 1)
    b.inputs["Roughness"].default_value = .7
    b.inputs["Emission Color"].default_value = (.45, .60, .85, 1)
    b.inputs["Emission Strength"].default_value = .22
    tr, ms, geo, nz, nz2 = N_("ShaderNodeBsdfTransparent"), N_("ShaderNodeMixShader"), N_("ShaderNodeNewGeometry"), N_("ShaderNodeTexNoise"), N_("ShaderNodeTexVoronoi")
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = 7.0, 5.0
    nz2.feature = "DISTANCE_TO_EDGE"
    nz2.inputs["Scale"].default_value = 22
    L_(geo.outputs["Position"], nz.inputs["Vector"])
    L_(geo.outputs["Position"], nz2.inputs["Vector"])

    def math_(op, a, c=None, d=None, clamp=False):
        n = N_("ShaderNodeMath")
        n.operation, n.use_clamp = op, clamp
        for i, v in enumerate((a, c, d)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                L_(v, n.inputs[i])
        return n

    dist = N_("ShaderNodeVectorMath")
    dist.operation = "DISTANCE"
    stretch = N_("ShaderNodeVectorMath")
    stretch.operation = "MULTIPLY"
    stretch.inputs[1].default_value = (1, .72, 1)
    L_(geo.outputs["Position"], stretch.inputs[0])
    L_(stretch.outputs[0], dist.inputs[0])
    edge = math_("MULTIPLY_ADD", nz.outputs[0], .22, dist.outputs["Value"])       # a ragged rim
    rad = math_("SUBTRACT", edge.outputs[0], 0.0)
    hole = math_("MULTIPLY", rad.outputs[0], 14.0, None, True)
    vein = math_("LESS_THAN", nz2.outputs["Distance"], .05)
    body = math_("MULTIPLY_ADD", nz.outputs[0], .55, base - .275)
    full = math_("MULTIPLY_ADD", vein.outputs[0], .14, body.outputs[0], True)
    fac = math_("MULTIPLY", full.outputs[0], hole.outputs[0], None, True)
    L_(fac.outputs[0], ms.inputs[0])
    L_(tr.outputs[0], ms.inputs[1])
    L_(b.outputs[0], ms.inputs[2])
    L_(ms.outputs[0], out.inputs["Surface"])
    m["film_nofog"] = True
    m.cycles.emission_sampling = "NONE"

    def wipe(at, r):
        dist.inputs[1].default_value = (at[0], at[1] * .72, at[2])
        rad.inputs[1].default_value = r + .11
    wipe((0, 0, -99), 0)
    return m, wipe


frost, wipe = frost_mat("Frost", .72)
bm = bmesh.new()
for wx in (WX, EX):
    for w in WINS:
        vs = [bm.verts.new((wx, w + dy, z)) for dy, z in ((-.52, .76), (.52, .76), (.52, 1.50), (-.52, 1.50))]
        bm.faces.new(vs)
PANES = keep(INT, F.obj("Panes", bm, frost, False, O))
PANES.visible_shadow = False
wfrost, wwipe = frost_mat("WindscreenFrost", .55)
bm = bmesh.new()
bm.faces.new([bm.verts.new(v) for v in ((WX, FY, .84), (EX, FY, .84), (EX, FY, 1.80), (WX, FY, 1.80))])
WS = keep(INT, F.obj("Windscreen", bm, wfrost, False, O))
WS.visible_shadow = False

# ---- the mountain road sliding past the windows
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=90, y_segments=120, size=1)
for v in bm.verts:
    x, y = v.co.x * 45, v.co.y * 60 - 15
    bank = 1.1 * smooth(3.3, 6.0, abs(x - .65)) + max(0, -x - 5.5) * .45 - max(0, x - 9) * .5
    v.co = Vector((x, y, GZ + bank + .10 * noise.noise(Vector((x * .9, y * .9, 0))) * smooth(2.6, 4, abs(x - .65))))
for f in bm.faces:
    f.material_index = 1 if abs(f.calc_center_median().x - .65) < 2.7 else 0
keep(INT, F.obj("RoadSide", bm, [M["snow"], M["track"]], True, O))
SLIDE = []
for i in range(46):
    x = R.choice((-1, -1, 1)) * R.uniform(6.5, 26)
    if x > 0:
        x += 3
    z = GZ + 1.0 + (max(0, -x - 5.5) * .45 if x < 0 else -max(0, x - 9) * .5)
    SLIDE.append((pine(INT, 0, 0, z, R.uniform(.7, 1.15)), x, R.uniform(0, 80), 80))
for i in range(12):
    s = R.uniform(.5, 1.3)
    SLIDE.append((keep(INT, F.rock(f"RoadRock{i}", 60 + i, (s, s, s * .8), M["rock"], 3, .4, True, (0, 0, GZ + .7))), R.choice((-1, 1)) * R.uniform(8, 11), i * 80 / 12, 80))
BEAMS = []
for x in (-.2, 1.5):
    BEAMS.append(keep(INT, F.light("SPOT", O + Vector((x, FY - .2, .0)), 1500, (1.0, .84, .60), .08, O + Vector((mix(x, .65, .3), FY - 11, -.25)), 58)))
visor_l = keep(INT, F.light("POINT", O, 0, (.15, 1.0, .4), .2))

# ---- the notebook: a mountain on one page, a woman's locket on the other
PH = Vector((IX + 60, 0, 0))
BOOK = []
paper = F.mat("Paper", (0.72, 0.62, 0.44), 0.9, vary=0.18, bump_scale=30)
ink = F.mat("Ink", (0.05, 0.045, 0.09), 0.7)
violet = F.mat("InkViolet", (0.22, 0.05, 0.36), 0.7)
gold = F.mat("InkGold", (0.62, 0.36, 0.06), 0.45, 0.4)


def page_z(x):
    q = abs(x) / .105
    return .010 + .010 * math.sin(min(1, q * 1.15) * math.pi) * (1 - q * .55)


def stroke(bm, pts, r=.0007, mi=0, soft=False):
    """A pen line laid on the curved page. soft rounds its corners."""
    pts, r = [Vector((*p[:2], 0)) for p in pts], r * .62
    for _ in range(3 if soft else 0):
        pts = [pts[0]] + [q for a, b in zip(pts, pts[1:]) for q in (a.lerp(b, .25), a.lerp(b, .75))] + [pts[-1]]
    fine = [a.lerp(b, k / 5) for a, b in zip(pts, pts[1:]) for k in range(5)] + [pts[-1]]
    F.tube(bm, [(p.x, p.y, page_z(p.x) + .0003) for p in fine], r, 5, mi)


bm = bmesh.new()
rows = [[bm.verts.new((mix(-.105, .105, i / 40), y, page_z(mix(-.105, .105, i / 40)))) for i in range(41)] for y in (-.075, .075)]
for i in range(40):
    bm.faces.new((rows[0][i], rows[0][i + 1], rows[1][i + 1], rows[1][i]))
low = [[bm.verts.new((v.co.x, v.co.y, .002)) for v in r] for r in rows]
for a, b, s in ((rows[0], low[0], 1), (rows[1], low[1], -1)):
    for i in range(40):
        bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
for i in (0, 40):
    bm.faces.new((rows[0][i], low[0][i], low[1][i], rows[1][i]))
BOOK.append(F.obj("BookPages", bm, paper, True))
bm = bmesh.new()
box(bm, (0, 0, -.001), (.222, .160, .005), 0, .002)
BOOK.append(F.obj("BookCover", bm, F.mat("BookLeather", (.09, .035, .03), .7), True))
bm = bmesh.new()
rr = random.Random(9)
peaks_ = [(-.098, -.012), (-.086, .010), (-.078, .004), (-.056, .046), (-.049, .037), (-.043, .041), (-.026, .008), (-.019, .015), (-.010, -.010)]
stroke(bm, peaks_, .0011)
for a, b in (((-.056, .046), (-.066, .008)), ((-.056, .046), (-.051, .014)), ((-.056, .046), (-.043, .016)), ((-.066, .008), (-.060, .000)), ((-.051, .014), (-.054, .002)), ((-.086, .010), (-.088, -.004)), ((-.019, .015), (-.021, .000))):
    stroke(bm, [a, b], .0006)
for k in range(8):                                                 # shading
    stroke(bm, [(-.054 + k * .0032, .036 - k * .0042, 0), (-.050 + k * .0030, .022 - k * .0042, 0)], .0004)
stroke(bm, [(-.056 + .013 * math.cos(a / 16 * math.tau), .046 + .013 * math.sin(a / 16 * math.tau), 0) for a in range(17)], .0009, 1)   # the peak, ringed again and again
stroke(bm, [(-.055 + .015 * math.cos(a / 16 * math.tau + 1), .045 + .0145 * math.sin(a / 16 * math.tau + 1), 0) for a in range(16)], .0006, 1)
for j in range(5):                                                 # writing too small to read
    x, y = -.095, -.026 - j * .0085
    while x < -.016 - (j == 4) * .03:
        w = rr.uniform(.004, .011)
        stroke(bm, [(x + w * q / 6, y + .0014 * (-1) ** q * rr.uniform(.4, 1), 0) for q in range(7)], .00045)
        x += w + .003
# her page: a face in a locket
cx, cy = .054, .012
stroke(bm, [(cx + .026 * math.cos(a / 28 * math.tau), cy + .033 * math.sin(a / 28 * math.tau), 0) for a in range(29)], .0014, 2, True)
stroke(bm, [(cx + .0225 * math.cos(a / 28 * math.tau), cy + .029 * math.sin(a / 28 * math.tau), 0) for a in range(29)], .0006, 2, True)
for sx in (-1, 1):                                                 # the chain
    stroke(bm, [(cx + sx * .004, cy + .036, 0), (cx + sx * .016, cy + .050, 0), (cx + sx * .036, cy + .060, 0)], .0009, 2, True)
stroke(bm, [(cx + .0092 * math.cos(math.radians(a)), cy - .001 + .0125 * math.sin(math.radians(a)), 0) for a in range(-200, 21, 20)], .0007, 0, True)   # jaw
for sx in (-1, 1):                                                 # long hair, brows, closed eyes
    for k in range(7):
        stroke(bm, [(cx + sx * (.001 + k * .0007), cy + .0165 + k * .0007, 0), (cx + sx * (.0095 + k * .001), cy + .009, 0), (cx + sx * (.0105 + k * .0010), cy - .006, 0), (cx + sx * (.0085 + k * .0014), cy - .0205 + k * .0015, 0)], .0006, 0, True)
    stroke(bm, [(cx + sx * .0022, cy + .0035, 0), (cx + sx * .0045, cy + .0045, 0), (cx + sx * .0068, cy + .0035, 0)], .00045, 0, True)
    stroke(bm, [(cx + sx * .0024, cy + .0006, 0), (cx + sx * .0045, cy - .0006, 0), (cx + sx * .0066, cy + .0006, 0)], .0006, 0, True)
stroke(bm, [(cx - .0032, cy - .0078, 0), (cx, cy - .0089, 0), (cx + .0032, cy - .0078, 0)], .0006, 0, True)
stroke(bm, [(cx + .0004, cy - .0015, 0), (cx + .0012, cy - .0040, 0), (cx, cy - .0044, 0)], .0004, 0, True)
for j in range(3):                                                 # one line, crossed out
    x, y = .026, -.037 - j * .0085
    while x < .084 - j * .012:
        w = rr.uniform(.004, .011)
        stroke(bm, [(x + w * q / 6, y + .0014 * (-1) ** q * rr.uniform(.4, 1), 0) for q in range(7)], .00045)
        x += w + .003
stroke(bm, [(.024, -.0455, 0), (.074, -.0445, 0)], .0009, 1)
BOOK.append(F.obj("BookInk", bm, [ink, violet, gold], True))
for o in BOOK:
    o.scale = (1.15, 1.15, 1.15)
INT += BOOK
bm = bmesh.new()
box(bm, (0, 0, -.12), (1.2, 1.2, .02))
keep(PAGE, F.obj("PageBack", bm, F.mat("Lap", (.05, .07, .13), .95, bump=.4, bump_scale=30), False, PH))
page_l = keep(PAGE, F.light("AREA", PH + Vector((.35, .25, .5)), 2.4, (1.0, .74, .46), .25, PH))
page_c = keep(PAGE, F.light("AREA", PH + Vector((-.5, .1, .3)), 1.3, (.5, .7, 1.0), .3, PH))
CUPS = []
for i in range(2):
    c = F._lathe("Cup", [(.001, 0), (.026, 0), (.036, .075), (.034, .076), (.026, .058), (.001, .058)], M["steel"], 1, 1, 28)
    d = F._lathe("Tea", [(.029, .060), (.001, .0605)], M["chai"], 1, 1, 28)
    d.parent = c
    CUPS.append(c)
    INT += [c, d]
steam_m = F.mat("Steam", (0, 0, 0), 1, emit=(1.0, .9, .8), strength=.5)
nt = steam_m.node_tree                              # steam: soft-edged and almost not there
lw, inv, tr, ms = (nt.nodes.new(k) for k in ("ShaderNodeLayerWeight", "ShaderNodeMath", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader"))
inv.operation, inv.inputs[1].default_value = "MULTIPLY_ADD", -.16
inv.inputs[2].default_value, inv.use_clamp = .13, True
nt.links.new(lw.outputs["Facing"], inv.inputs[0])
nt.links.new(inv.outputs[0], ms.inputs[0])
nt.links.new(tr.outputs[0], ms.inputs[1])
nt.links.new(nt.nodes["Principled BSDF"].outputs[0], ms.inputs[2])
nt.links.new(ms.outputs[0], next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs["Surface"])
steam_m["film_nofog"] = True
STEAM = []
for i in range(10):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    o = keep(INT, F.obj("Steam", bm, steam_m, True))
    o.visible_shadow = False
    STEAM.append((o, i % 2, i / 10, R.uniform(0, 6)))

# ------------------------------------------------------------------ the walk: the dead bus behind them, the storm ahead
WX0 = 1000.0
W = Vector((WX0, 0, 0))
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=150, y_segments=150, size=1)
for v in bm.verts:
    x, y = v.co.x * 40, v.co.y * 45 + 8
    b = smooth(2.8, 5.5, abs(x))
    v.co = Vector((x, y, b * .8 + max(0, abs(x) - 5) * .22 + .12 * noise.noise(Vector((x * .8, y * .8, 0))) * (.25 + b) - .05 * math.exp(-((abs(x) - .85) / .22) ** 2)))
keep(WALK, F.obj("RoadSnow", bm, M["snow"], True, W))
for i in range(54):
    x = R.choice((-1, 1)) * R.uniform(5.8, 24)
    y = R.uniform(-3, 42)
    pine(WALK, WX0 + x, y, .7 + (abs(x) - 5) * .2, R.uniform(.7, 1.2))
BUS_B, BEAM_B, LAMP_B = bus(WALK)
BUS_B.location = W + Vector((1.75, 9.6, 0))
BUS_B.rotation_euler = (0, math.radians(2), math.radians(-14))
dusk = keep(WALK, F.light("SUN", (0, 0, 10), .75, (0.62, 0.74, 1.0), .4))
dusk.rotation_euler = (math.radians(42), 0, math.radians(28))
wkey = keep(WALK, F.light("AREA", W + Vector((1.6, -3.5, 2.2)), 46, (.70, .82, 1.0), 1.8, W + Vector((0, 0, .9))))

dome_m = F.mat("StormSky", (0, 0, 0), 1, emit=(.4, .5, .66), strength=1)   # the cloud: the colour everything fades to
dome_m["film_nofog"] = True
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=700)
DOME = F.obj("StormSky", bm, dome_m, True)
DOME.visible_diffuse = DOME.visible_glossy = DOME.visible_shadow = False
snow = F.Snow(1300, (15, 15, 9), 0.013, 3)
near = F.Snow(260, (3.2, 3.2, 2.4), 0.006, 9)        # the flakes that blow in through the open door

F.fog_all()
F.cheap_light()
print("built", round(time.time() - T0, 1), "s", TOTAL, "frames")


# ------------------------------------------------------------------ acting
def show(lst, on):
    for o in lst:
        o.hide_render = not on


def emit(m, s):
    m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = s


def fog(color, density, start=0.0, cloud=None):
    F.set_fog(color, density, start)
    dome_m.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*(cloud or color), 1)


def turn_light(o, to):
    o.rotation_euler = (Vector(to) - o.location).to_track_quat("-Z", "Y").to_euler()


def sit(who, t, x, lean=0.0, to=0.0, nod=0.0, bump=0.0):
    who.hide(False)
    who.place(IX + x, 0.0, 0.045 + bump, (0, -1))
    who.play("Sitting_Idle_Loop", t * 0.8 + x * 3)
    who.turn("spine_01", (0, 1, 0), lean + 0.9 * math.sin(t * 1.7))   # the sway of the bends
    who.turn("neck_01", (0, 0, 1), to * 0.4)
    who.turn("Head", (0, 0, 1), to * 0.6)
    who.turn("Head", (1, 0, 0), nod)


def speaking(name, shot, u):
    return any(s == shot and w == name and a <= u <= b for s, a, b, w, _ in LINES)


def talk(who, t, on, amp=1.8):
    if on:
        who.turn("Head", (1, 0, 0), amp * math.sin(t * 7.5) * (0.6 + 0.4 * math.sin(t * 2.3)))
        who.turn("Head", (0, 1, 0), amp * 0.6 * math.sin(t * 3.7))


def put_book(m):
    for o in BOOK:
        o.matrix_world = m @ Matrix.Diagonal((1.15, 1.15, 1.15, 1))


def put_cup(i, at, t):
    CUPS[i].location = at
    for o, c, ph, a in STEAM:
        if c == i:
            k = (t * .45 + ph) % 1.0
            o.location = Vector(at) + Vector((.012 * math.sin(k * 6 + a), .012 * math.cos(k * 5 + a), .07 + .17 * k))
            s = .010 + .022 * k
            o.scale = (s, s, s * 1.7) if k < .93 else (0, 0, 0)


def lit(beams, m, k):
    for b in beams:
        b.data.energy = (1500 if beams is BEAMS else 900) * k
    if m:
        emit(m, 22 * k)


def travel(name, t, u):
    """How far the bus has come: steady, slow past the trekkers, then hard on the brakes."""
    if name == "trekkers":
        return 400 + .55 * u
    if name == "figure":
        b = BRAKE - START["figure"][0]
        return 500 + (7 * u if u < b else 7 * b + 7 * .45 * (1 - math.exp(-(u - b) / .45)))
    return 519.0 if name == "driver" else 380 + .7 * u if name == "frost" else 8.0 * t


def stage(t):
    name, u = SHOTS[-1][0], t - START[SHOTS[-1][0]][0]
    for n, d in SHOTS:
        if t < START[n][0] + d - 1e-6:
            name, u = n, t - START[n][0]
            break
    show(EXT, name == "road")
    show(WALK, name == "walk")
    show(PAGE, name == "page")
    show(INT, name not in ("road", "walk", "page"))
    for w in [ana, ash, man] + trek:
        w.hide(True)
    snow.o.hide_render = name == "page"
    near.o.hide_render = name != "driver"
    emit(EYES, 0)
    ana.face.set(t, worry=.4, seed=.4)
    ash.face.set(t, worry=.3, seed=1.5)
    emit(M["pane"], 1.7)
    if name == "road":
        F.sky((0.40, 0.50, 0.68), 0.55)
        fog((0.34, 0.43, 0.61), 0.0062, 18.0, (0.42, 0.50, 0.66))
        s = LEN[int(N * .397)] + 6.2 * u
        p, q = on_path(s - 1.6), on_path(s + 1.6)
        y_ = (p - q).normalized()
        x_ = y_.cross(Vector((0, 0, 1))).normalized()
        z_ = x_.cross(y_)
        BUS_A.matrix_world = Matrix.Translation((p + q) / 2 + Vector((0, 0, .02 + .012 * math.sin(t * 9)))) @ Matrix((x_, y_, z_)).transposed().to_4x4()
        lit(BEAM_A, LAMP_A, 1)
        k = smooth(-.6, 6.2, u)
        b = BUS_A.matrix_world.translation
        F.aim(cam, (mix(7, -1, k), mix(-9.5, -7.5, k), mix(9.6, 10.6, k)), (mix(b.x - 2, b.x + 5.5, k), 12, mix(11.4, 12.8, k)), 25, None, t=t)
        snow.update(t, (cam.location.x, cam.location.y + 7, cam.location.z), (1.6, -.2, -1.0), 0.006)
    elif name == "page":
        F.sky((0.30, 0.24, 0.18), .35)
        fog((0, 0, 0), 0.0)
        put_book(Matrix.Translation(PH) @ Matrix.Rotation(math.radians(-5 + .8 * math.sin(t * 1.3)), 4, "Z"))
        for o in BOOK:
            o.hide_render = False
        k = smooth(.5, 3.0, u)                       # from his mountain to her face
        F.aim(cam, PH + Vector((mix(-.045, .050, k), mix(-.150, -.115, k), mix(.215, .165, k))), PH + Vector((mix(-.050, .058, k), mix(.004, .012, k), .012)), 40, PH + Vector((mix(-.05, .06, k), .012, .014)), 4.0, t=0)
    elif name == "walk":
        F.sky((0.36, 0.45, 0.62), 0.55)
        fog((0.27, 0.35, 0.51), mix(.036, .060, smooth(2.5, 7, u)), 3.5)
        flick = .55 + .45 * (math.sin(t * 17) * math.sin(t * 7.3) > -.35)
        lit(BEAM_B, LAMP_B, .8 * flick)
        emit(M["pane"], .55)
        y = 1.9 - .62 * u
        for who, x, ph in ((ana, -.27, 0.0), (ash, .27, .45)):
            who.hide(False)
            who.place(WX0 + x, y, 0, (0, -1))
            who.play("Walk_Loop", (t + ph) * .72)
            who.turn("spine_01", (1, 0, 0), 7)       # leaning into the wind
        s1, s2 = speaking("Ana", name, u), speaking("Ash", name, u)
        l1, l2 = smooth(.4, .9, u) * (1 - smooth(2.8, 3.3, u)), smooth(3.3, 3.9, u) * (1 - smooth(6.0, 6.5, u))
        ana.turn("Head", (0, 0, 1), 24 * l1 + 12 * l2)
        ash.turn("Head", (0, 0, 1), -10 * l1 - 26 * l2)
        for w in (ana, ash):
            w.turn("Head", (1, 0, 0), -6)
        talk(ana, t, s1)
        talk(ash, t, s2)
        ana.face.set(t, worry=.5, anger=.3, look=(8 * l1, 0), seed=.4)
        ash.face.set(t, worry=.3, anger=.5, look=(-8 * l2, 0), seed=1.5)
        hand = W + Vector((0, y - .05, .66))
        ana.reach("l", hand + Vector((-.03, 0, .03)), 1.0, fingers=(.2, -.2, -1), palm=(1, 0, 0))
        ash.reach("r", hand + Vector((.03, 0, .03)), 1.0, fingers=(-.2, -.2, -1), palm=(-1, 0, 0))
        e = smooth(EYES_ON, EYES_ON + .5, t)
        emit(EYES, 14 * e)
        for i, z in enumerate(trek):                 # they come out of the white behind the two of them
            zx, zy = ((-2.0, 4.0), (2.5, 3.2), (-3.3, 2.6), (3.5, 4.6), (-1.2, 6.0))[i]
            z.hide(False)
            z.place(WX0 + zx * 1.05, zy + 7 * (1 - smooth(1.2, 5.6, u)), .06 + .35 * smooth(2.8, 4, abs(zx)), (-zx * .25, -1), .82)
            z.play("Stand", t * .15 + i * 1.7, True, "Zombie_Idle_Loop", .22, t * .6 + i)
            z.turn("Head", (1, 0, 0), mix(30, -10, e))
        wkey.location = W + Vector((1.6, y - 3.6, 2.2))
        turn_light(wkey, W + Vector((0, y, .95)))
        k = smooth(0, 7.4, u)
        F.aim(cam, W + Vector((mix(.75, .25, k), y - mix(3.9, 2.55, k), mix(.80, 1.02, k))), W + Vector((.04, y + .3, mix(1.12, 1.03, k))), 33, W + Vector((0, y, 1.1)), 3.4, shake=.006, t=t)
        snow.update(t, (cam.location.x, cam.location.y + 5, 2.4), (mix(3.2, 5.0, k), -1.2, -1.4), 0.014)
    else:
        S = travel(name, t, u)
        F.sky((0.38, 0.47, 0.64), 0.40)
        fog((0.30, 0.38, 0.55), 0.040 if name in ("figure", "driver") else 0.030, 5.0)
        show([DOOR, DOORF, DRIFT, CAP], name in ("figure", "driver"))
        show([DOOR, DRIFT, DOORF], name == "driver")
        show(FRONT_ROWS, name not in ("chai", "who", "frost"))
        for o, x, y0, L in SLIDE:
            o.location.x, o.location.y = IX + x, (y0 + S) % L - 58
        flick = 1.0
        if name in ("chai", "who"):
            flick = 1 - .12 * (math.sin(t * 13) * math.sin(t * 5.1) > .55)
        elif name == "driver":
            flick = .30 + .22 * (math.sin(t * 19) * math.sin(t * 6.1) > 0)
        elif name == "figure":
            flick = mix(1, .16, smooth(GONE - .02, GONE + .02, t)) * (.62 if name == "figure" else 1)
        for l in lamps:
            l.data.energy = 15 * flick
        emit(M["bulb"], 11 * flick)
        lit(BEAMS, None, 0 if name not in ("figure", "driver") else 1)
        key.data.energy, cold.data.energy, cold2.data.energy, door_l.data.energy, visor_l.data.energy = 14 * flick, 42, 34, 0, 0
        key.location = O + Vector((.7, -1.7, 1.6))
        turn_light(key, O + Vector((0, .1, .9)))
        wipe((IX + WX, -.28, -99), 0)
        wwipe((IX, FY, -99), 0)
        for i in range(2):
            put_cup(i, O + Vector((0, 0, -9)), t)
        put_book(Matrix.Translation(O + Vector((0, 0, -9))))
        WHEEL.matrix_world = Matrix.Translation(WHEEL_AT) @ Matrix.Rotation(math.radians(48), 4, "X") @ Matrix.Rotation(.12 * math.sin(t * 1.4), 4, "Z")
        jolt = .006 * math.sin(t * 11) * math.sin(t * 3.1)
        s1, s2 = speaking("Ana", name, u), speaking("Ash", name, u)
        hold = O + Vector((-.22, -.27, .71))
        if name in ("chai", "who"):
            two = name == "who"
            la = smooth(3.5, 4.2, u) if not two else 1.0           # Ana looks up from the book
            sm = (1 - smooth(3.4, 4.2, u)) * smooth(.3, .9, u) if not two else 0
            ca = smooth(.3, .9, u) if two else 0
            sit(ana, t, -.25, 3 + 2 * ca, mix(4, 24, la) if not two else mix(8, 22, smooth(1.9, 2.6, u)), mix(12, 1, la) if not two else mix(12, 0, smooth(1.9, 2.6, u)), jolt)
            sit(ash, t, .25, -3 - 2 * ca, mix(-26, -30, la), mix(-2, 6, la), jolt * .8)
            talk(ana, t, s1)
            talk(ash, t, s2)
            ana.face.set(t, worry=.25 + .6 * la, look=(8 * la, mix(-12, 0, la)), seed=.4, smile=.5 * sm)
            ash.face.set(t, worry=.7 * la, look=(-8, -6 * la), seed=1.6, smile=.9 * sm)
            ana.reach("l", hold + Vector((.118, .02, -.035)), 1.0, fingers=(-.55, -.45, .35), palm=(-.5, .1, .8))
            ana.reach("r", hold + Vector((-.118, .02, -.035)), 1.0, fingers=(.55, -.45, .35), palm=(.5, .1, .8))
            put_book(Matrix.Translation(hold + Vector((0, -.01, .0))) @ Matrix.Rotation(math.radians(44 + 2 * math.sin(t)), 4, "X"))
            off = smooth(.4, 1.1, u) * (1 - smooth(2.6, 3.4, u)) if not two else 0
            cup = O + Vector((mix(.15, .10, off), mix(-.31, -.32, off), mix(.72, .84, off)))
            put_cup(0, cup, t)
            ash.reach("r", cup + Vector((.055, .035, .035)), 1.0, fingers=(-.75, -.6, .05), palm=(-.6, -.6, 0))
            ash.fist("r", 26)
            q = u / 7.8
            if not two:
                F.aim(cam, O + Vector((mix(.62, .34, q), mix(-2.05, -1.82, q), mix(1.16, 1.10, q))), O + Vector((-.02, .05, .93)), 36, O + Vector((0, 0, .95)), 2.0, shake=.0015, t=t)
            else:
                F.aim(cam, O + Vector((mix(-.10, -.16, q), mix(-1.62, -1.45, q), 1.10)), O + Vector((-.01, .05, .97)), 40, O + Vector((-.1, 0, 1.0)), 1.8, shake=.0015, t=t)
        elif name == "frost":
            up, rub = smooth(.1, .5, u), smooth(.45, 1.5, u)
            look = 1 - .75 * smooth(1.6, 2.1, u)
            sit(ana, t, -.33, 3, mix(-20, -62, up) * look - 6, -2, jolt)
            sit(ash, t, .27, -3 - 5 * smooth(2.0, 2.8, u), mix(-22, -48, smooth(1.8, 2.4, u)), 0, jolt)
            talk(ana, t, s1)
            ana.face.set(t, worry=mix(.4, 1, rub), look=(-14 * look, 2), seed=.9)
            ash.face.set(t, worry=.9, look=(-12, 0), seed=1.6)
            a = 6.5 * u
            w = O + Vector((WX + .05, -.17 + .09 * math.cos(a) * rub, 1.09 + .08 * math.sin(a) * rub))
            back = 1 - smooth(1.5, 2.0, u)
            ana.turn("spine_02", (0, 0, 1), -16 * up)
            ana.turn("neck_01", (0, 0, 1), 12 * up)
            ana.reach("r", w + Vector((.03, .02, -.04)), up * mix(.55, 1, back), fingers=(-.25, -.3, 1), palm=(-1, 0, 0))
            ana.open_hand("r", up)
            wipe((IX + WX, -.16, 1.12), .235 * rub)
            cold.data.energy = 60
            for i, z in enumerate(trek):              # shapes beyond the glass, not yet clear
                z.hide(False)
                z.place(IX - 6.2 - .4 * (i % 2), 2.3 + i * 1.15 + .7 * (u - 1.5), -.15, (1, -.5), .86)
                z.play("Stand", t * .12 + i * 1.7)
                z.turn("Head", (1, 0, 0), 30)
            F.aim(cam, O + Vector((mix(.62, .52, u / 3.6), -1.32, 1.20)), O + Vector((-.34, -.02, 1.03)), 32, O + Vector((-.3, 0, 1.05)), 2.2, shake=.0015, t=t)
        elif name == "trekkers":
            wipe((IX + WX, -.30, 1.12), .34)
            for l in lamps:
                l.data.energy = 3
            r = smooth(TURN, TURN + .9, t)
            emit(EYES, 13 * smooth(TURN + .2, TURN + .8, t))
            for i, z in enumerate(trek):
                y = (-3.3, -2.0, -.85, .40, 1.6)[i] + .55 * (u - 2.2)
                x = (-3.7, -4.6, -3.5, -4.4, -3.8)[i]
                z.hide(False)
                z.place(IX + x, y, (-.50, -.32, -.52, -.38, -.50)[i], (3.4, 1.4 - y), .86)
                z.play("Stand", t * .12 + i * 1.7)
                z.turn("spine_03", (1, 0, 0), mix(9, 0, r))
                z.turn("Head", (1, 0, 0), mix(36, -4, r))
                z.turn("Head", (0, 0, 1), (1 - r) * (18, -14, 10, -20, 12)[i])
            cold.data.energy = 0
            F.sky((0.42, 0.52, 0.72), .75)
            F.aim(cam, O + Vector((mix(.06, -.12, u / 4.4), -.30, 1.10)), O + Vector((-4, -.42, .78)), 29, O + Vector((-3.6, -.3, .9)), 5.6, shake=.002, t=t)
        elif name == "figure":
            wwipe((IX + .30, FY, 1.25), .85)
            fail = t > GONE
            stut = .1 if t > GONE and t < GONE + .22 else .75 if t > GONE + .22 and math.sin(t * 40) > -.3 else .0
            lit(BEAMS, None, .45 * (1 if not fail else stut))
            here = t < GONE
            my = -20.5 + (S - 500)
            if here:
                man.hide(False)
                man.place(IX + .42, my, GZ + .02, (0, 1), 1.12)
                man.play("Idle_Loop", t * .6)
                man.turn("Head", (0, 1, 0), 9 * smooth(2.2, 3.2, u))   # he tilts his head at them
                visor_l.location = O + Vector((.42, my + .5, GZ + 1.9))
                visor_l.data.energy = 14
            for i in range(2):
                CAP.hide_render = True
            dip = smooth(0, .25, t - BRAKE) * math.exp(-max(0, t - BRAKE) * 1.6)
            k = smooth(1.0, 4.6, u)
            F.aim(cam, O + Vector((.46, mix(-2.55, -3.05, k), mix(1.42, 1.36, k))), O + Vector((.34, -12, mix(.62, .50, k) - 1.1 * dip)), 42, O + Vector((.5, -11, .3)), 5.6, shake=.012 + .10 * dip, t=t)
        elif name == "driver":
            wwipe((IX + .10, FY, 1.25), .60)
            lit(BEAMS, None, .35)
            door_l.data.energy = 40
            key.location = O + Vector((.9, -1.0, 1.7))
            turn_light(key, O + Vector((-.2, FY + 1, .8)))
            key.data.energy = 7
            CAP.hide_render = False
            # Ash has come forward and looks at the empty seat; Ana is a step behind him
            for who, x, y, f in ((ash, .74, -2.86, (-.35, -1)), (ana, .93, -2.30, (-.2, -1))):
                who.hide(False)
                who.place(IX + x, y, 0, f)
                who.play("Idle_Loop", t * .8 + x * 3)
            look = smooth(2.2, 2.9, u)                 # from the empty seat to the open door
            ash.turn("Head", (0, 0, 1), mix(-10, 26, look))
            ash.turn("Head", (1, 0, 0), mix(14, -2, look))
            ana.turn("Head", (0, 0, 1), mix(-22, 20, smooth(1.6, 2.3, u)))
            ana.turn("Head", (1, 0, 0), 5)
            talk(ash, t, s2)
            ash.face.set(t, worry=1, look=(mix(-10, 8, look), -6 * (1 - look)), seed=.6)
            ana.face.set(t, worry=1, look=(4, 0), seed=2.2)
            ash.reach("r", O + Vector((.12, -3.12, 1.10)), 1.0, fingers=(-.8, -.5, -.3), palm=(0, 0, -1))
            k = smooth(0, 4, u)
            F.aim(cam, O + Vector((mix(1.62, 1.52, k), mix(-4.36, -4.28, k), 1.30)), O + Vector((mix(.22, .34, k), -3.0, mix(.88, .94, k))), 21, O + Vector((.6, -2.9, 1.1)), 4.5, shake=.002, t=t)
            near.update(t, O + Vector((1.1, FY + 1.3, 1.0)), (-1.5, .35, -.35), 0.004, keep=lambda x, y, z: z > .05 and x < IX + EX - .05 and y > FY + .1 and x > IX + .4)
        c = (IX + .6, -9.5, 1.6) if name in ("figure", "driver") else (IX - 4.5, -1.0, 1.4)
        w = (3.0, 3.0 if name == "figure" and t < BRAKE else 1.2, -1.2)
        snow.update(t, c, w, 0.012, keep=lambda x, y, z: not (IX + WX - .1 < x < IX + EX + .1 and FY - .1 < y < BY))
    for w in (ana, ash, man):
        F.sync(w)
    return name, u


# ------------------------------------------------------------------ render
os.makedirs(A.out, exist_ok=True)
json.dump({"scene": "bus_to_manali", "fps": F.FPS, "total": TOTAL, "shots": SHOTS, "lines": LINES, "start": {k: v[0] for k, v in START.items()},
           "caption": "The last bus to Manali", "turn": TURN, "brake": BRAKE, "gone": GONE, "eyes": EYES_ON, "end": "snow"}, open(os.path.join(A.out, "meta.json"), "w"))
F.render_frames(A, TOTAL, stage, cam, WHO)
