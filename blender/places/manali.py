"""Manali arena (Level 3): a snowfield on the trail above Manali in a blizzard. A 60 x 60 m play area:
a trekkers' camp (tents, a tin-roof dhaba, lanterns, bunting), a cliff with the cave mouth to the north
(the cave trap, stage 2), pines and boulders all round, frozen puddles, snow peaks behind.
Run: python -I places/manali.py <out.glb>"""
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

OUT = sys.argv[-1] if sys.argv[-1].endswith(".glb") else "/tmp/manali.glb"
NATURE = os.environ.get("YOM_NATURE", "/mnt/user-data/uploads/Claude blender/assets/nature/x/glTF")
T0 = time.time()
PLAY = 30.0
rng = random.Random(31)

bpy.ops.wm.read_factory_settings(use_empty=True)
root = P.scene_root("Manali")
S = P.Scatter(root, chunk=24.0)
colliders = {"circles": [], "boxes": []}

snow = P.principled("MI_Snow", (0.86, 0.9, 0.96), rough=0.55)
ice = P.principled("MI_Ice", (0.55, 0.75, 0.92), rough=0.08, metal=0.1)
cliff = P.principled("MI_Cliff", (0.32, 0.33, 0.37), rough=0.9)
dark = P.principled("MI_Cave_Dark", (0.01, 0.01, 0.015), rough=1.0)
wood = P.principled("MI_Hut_Wood", (0.33, 0.2, 0.11), rough=0.85)
tin = P.principled("MI_Hut_Tin", (0.45, 0.12, 0.1), rough=0.5, metal=0.6)
tent_o = P.principled("MI_Tent_Orange", (0.95, 0.4, 0.06), rough=0.7, cull=False)
tent_y = P.principled("MI_Tent_Yellow", (0.95, 0.75, 0.1), rough=0.7, cull=False)
tent_b = P.principled("MI_Tent_Blue", (0.1, 0.3, 0.75), rough=0.7, cull=False)
lantern = P.principled("MI_Lantern_Lamp_Glow", (1.0, 0.8, 0.5), rough=0.3, emission=(1.0, 0.62, 0.25), strength=1.0)
flags = [P.principled(f"MI_Bunting_{i}", c, rough=0.8, cull=False) for i, c in
         enumerate(((0.1, 0.3, 0.85), (0.95, 0.95, 0.95), (0.85, 0.1, 0.1), (0.1, 0.65, 0.25), (0.95, 0.8, 0.1)))]


def box(bm, center, size, mat=0, rot=0.0):
    m = Matrix.Translation(center) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Diagonal((*size, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = mat


def cone(bm, base, r1, r2, h, segs=8, mat=0, rot=0.0):
    m = Matrix.Translation(Vector(base) + Vector((0, 0, h / 2))) @ Matrix.Rotation(rot, 4, "Z")
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def nat(name):
    return P.load_gltf(f"{NATURE}/{name}.gltf", name)


# ------------------------------------------------------------------ ground: flat snow in the play area, drifts rising outside
def drift(x, z):
    d = max(abs(x), abs(z)) - (PLAY + 3.0)
    if d <= 0:
        return 0.0
    n = P.noise(x, z, 0.06, seed=3) if hasattr(P, "noise") else 0.5
    return min(d, 40.0) * 0.22 + float(n) * 1.6 * min(1.0, d / 6.0)


ground = P.ground_grid("Ground", 96.0, 3.0, 96.0, height=drift)
ground.data.materials.append(snow)
ground.parent = root

# frozen puddles in the play area (slippery look only)
for i, (x, z, r) in enumerate(((-12.0, 8.0, 3.2), (15.0, -6.0, 2.6), (4.0, 18.0, 2.2), (-20.0, -14.0, 2.0))):
    def build_ice(bm, r=r):
        cone(bm, G(0, 0, 0.0), r, r * 0.97, 0.03, 18, 0)
    t = P.mesh_template(f"Ice_{i}", build_ice, [ice])
    P.place(root, t, f"Ice_{i}", x, z, rot=rng.uniform(0, 3))

# ------------------------------------------------------------------ the north cliff and the cave mouth (gate 0)
rock_t = [nat(f"Rock_Medium_{i}") for i in (1, 2, 3)]
for t in rock_t:
    for i, m in enumerate(t.data.materials):
        t.data.materials[i] = cliff
for k in range(-9, 10):
    x = k * 7.0 + rng.uniform(-1.5, 1.5)
    if abs(x) < 4.5:
        continue  # leave the cave mouth open
    s = rng.uniform(3.0, 4.6)
    S.add("Cliff", rock_t[k % 3], x, -38.0 - rng.uniform(0, 4), rot=rng.uniform(0, 6.3), sxyz=(s, s, s * 1.5))
    S.add("Cliff", rock_t[(k + 1) % 3], x + 2.5, -45.0, rot=rng.uniform(0, 6.3), sxyz=(s * 1.3, s * 1.3, s * 2.4))


def build_cave(bm):  # a dark opening with a rock lintel, the cave the masked man sets his trap in
    box(bm, G(0, -40.0, 3.0), (8.0, 4.0, 6.0), 1)
    box(bm, G(-4.6, -38.0, 3.4), (2.0, 4.0, 6.8), 0)
    box(bm, G(4.6, -38.0, 3.4), (2.0, 4.0, 6.8), 0)
    box(bm, G(0, -38.0, 7.2), (11.4, 4.4, 2.0), 0)
cave = P.mesh_template("CaveMouth", build_cave, [cliff, dark])
P.place(root, cave, "CaveMouth", 0, 0)

# ------------------------------------------------------------------ snow peaks behind everything
def build_peaks(bm):
    for a, d, r, h in ((-150, 170, 60, 95), (-120, 150, 45, 70), (-95, 185, 70, 120), (-60, 160, 50, 85),
                       (-30, 175, 55, 100), (-10, 150, 40, 65), (20, 180, 65, 110), (55, 160, 50, 80),
                       (95, 175, 60, 105), (130, 150, 45, 70), (160, 185, 60, 95), (190, 165, 55, 85),
                       (225, 175, 60, 90), (260, 160, 50, 80), (300, 180, 65, 100), (330, 160, 45, 75)):
        th = math.radians(a)
        x, z = math.sin(th) * d, -math.cos(th) * d
        cone(bm, G(x, z, -2.0), r, r * 0.3, h * 0.62, 9, 0, rot=a)
        cone(bm, G(x, z, h * 0.62 - 2.0), r * 0.3 + 1.5, 1.0, h * 0.38, 9, 1, rot=a)
peaks = P.mesh_template("Peaks", build_peaks, [cliff, snow])
P.place(root, peaks, "Peaks", 0, 0)

# ------------------------------------------------------------------ pines and boulders round the clearing
pines = [nat(f"Pine_{i}") for i in (1, 2, 3, 4, 5)]
pts = P.poisson(rng, 40, lambda: (rng.uniform(-75, 75), rng.uniform(-75, 75)),
                lambda x, z: PLAY + 2.0 < max(abs(x), abs(z)) < 75 and not (abs(x) < 10 and z < -30), 7.5)
for i, (x, z) in enumerate(pts):
    S.add("Pine", pines[i % 5], x, z, rot=rng.uniform(0, 6.3), scale=rng.uniform(1.1, 1.7), y=drift(x, z) - 0.2)
for i, (x, z) in enumerate(((-24.0, 20.0), (22.0, 22.0), (26.0, -18.0), (-27.0, -4.0))):  # a few pines inside the edge
    S.add("Pine", pines[(i + 2) % 5], x, z, rot=rng.uniform(0, 6.3), scale=1.2)
    colliders["circles"].append([x, z, 0.6])
for i, (x, z, s) in enumerate(((-17.0, -22.0, 1.4), (19.0, 11.0, 1.2), (-6.0, 24.0, 1.0), (9.0, -19.0, 1.1),
                               (-25.0, 12.0, 1.3), (25.0, -2.0, 1.0))):
    S.add("Boulder", rock_t[i % 3], x, z, rot=rng.uniform(0, 6.3), scale=s)
    colliders["circles"].append([x, z, 1.5 * s])

# ------------------------------------------------------------------ the trekkers' camp: tents, a dhaba, lanterns, bunting
# build 19: a trek camp: dome tents round a stone-ring bonfire with log benches, a guitar, packs and poles
import manali_camp as MC  # noqa: E402
import mumbai_props as MP  # noqa: E402
FIRE = (-15.5, 2.5)
fly = P.principled("MI_Tent_Fly", (0.2, 0.22, 0.25), rough=0.7, cull=False)
door = P.principled("MI_Tent_Door", (0.05, 0.05, 0.07), rough=0.9, cull=False)
rope = P.principled("MI_Tent_Rope", (0.6, 0.6, 0.62), rough=0.8)
tent_g = P.principled("MI_Tent_Green", (0.15, 0.55, 0.3), rough=0.7, cull=False)
tent_r = P.principled("MI_Tent_Red", (0.8, 0.12, 0.1), rough=0.7, cull=False)
for t, x, z, aim in ((tent_o, -14.0, -6.0, FIRE), (tent_y, -9.5, -11.5, FIRE), (tent_g, -22.0, -3.5, FIRE),
                     (tent_b, 13.0, 4.0, (0.0, 0.0)), (tent_o, 9.0, 12.0, (0.0, 0.0)), (tent_r, 16.5, 10.5, (0.0, 0.0))):
    tt = P.mesh_template(f"Tent_{x:.0f}", MC.build_dome_tent, [t, fly, door, rope])
    P.place(root, tt, f"Tent_{x:.0f}_{z:.0f}", x, z, rot=MP.face(aim[0] - x, aim[1] - z))
    colliders["circles"].append([x, z, 1.3])
stone = P.principled("MI_Fire_Stone", (0.3, 0.3, 0.33), rough=0.95)
log = P.principled("MI_Fire_Log", (0.3, 0.18, 0.1), rough=0.9)
flame = P.principled("MI_Bonfire_Lamp_Glow", (1.0, 0.55, 0.12), rough=0.3, emission=(1.0, 0.45, 0.08), strength=1.0)
ember = P.principled("MI_Ember_Lamp_Glow", (0.9, 0.2, 0.05), rough=0.6, emission=(0.8, 0.15, 0.02), strength=1.0)
metal = P.principled("MI_Fire_Metal", (0.2, 0.2, 0.22), rough=0.4, metal=0.8)
gwood = P.principled("MI_Guitar_Wood", (0.6, 0.35, 0.15), rough=0.5)
gdark = P.principled("MI_Guitar_Dark", (0.12, 0.07, 0.04), rough=0.6)
pack_r = P.principled("MI_Pack_Red", (0.7, 0.1, 0.08), rough=0.8)
pack_b = P.principled("MI_Pack_Blue", (0.1, 0.25, 0.6), rough=0.8)
fire = P.mesh_template("Bonfire", MC.build_bonfire, [stone, log, flame, ember, metal, gwood, gdark, pack_r, pack_b, snow])
P.place(root, fire, "Bonfire", *FIRE)
colliders["circles"].append([FIRE[0], FIRE[1], 1.05])
for k in range(3):
    a = math.radians(-30 + k * 120)
    colliders["circles"].append([FIRE[0] + math.sin(a) * 2.2, FIRE[1] + math.cos(a) * 2.2, 0.55])
board = P.principled("MI_Sign_Board", (0.55, 0.38, 0.2), rough=0.85)
post = P.mesh_template("TrailSign", MC.build_signpost, [wood, board])
P.place(root, post, "TrailSign", -6.5, 9.0, rot=MP.face(0.3, 1.0))
colliders["circles"].append([-6.5, 9.0, 0.25])
ink = P.principled("MI_Sign_Ink", (0.12, 0.07, 0.03), rough=0.9)
for text, dx, y, size, tilt in (("BASE CAMP  3200 m", 0.45, 1.75, 0.17, 0.08), ("MANALI  14 km", -0.4, 1.25, 0.16, -0.12)):
    cu = bpy.data.curves.new("SignText", "FONT")
    cu.body = text
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.size = size
    cu.extrude = 0.005
    tob = bpy.data.objects.new("SignText", cu)
    bpy.context.scene.collection.objects.link(tob)
    me = bpy.data.meshes.new_from_object(tob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(tob, do_unlink=True)
    me.materials.clear()
    me.materials.append(ink)
    me.transform(Matrix.Rotation(math.radians(90), 4, "X"))
    me.transform(Matrix.Rotation(tilt, 4, "Y"))
    rot = MP.face(0.3, 1.0)
    ob = bpy.data.objects.new("SignText_" + text, me)
    P.place(root, ob, "SignText_" + text.split()[0], -6.5 + math.cos(rot) * dx + math.sin(rot) * -0.05, 9.0 - math.sin(rot) * dx + math.cos(rot) * -0.05 + 0.0, rot=rot, y=y)


def build_dhaba(bm):  # a tin-roof tea shack with a bench and a lantern
    box(bm, G(0, 0, 1.3), (5.0, 3.4, 2.6), 0)
    box(bm, G(0, 0.2, 2.85), (6.0, 4.6, 0.12), 1, rot=0.0)
    box(bm, G(0, 2.4, 0.45), (3.0, 0.5, 0.12), 0)
    box(bm, G(0, 2.2, 2.3), (0.25, 0.25, 0.3), 2)
dhaba = P.mesh_template("Dhaba", build_dhaba, [wood, tin, lantern])
P.place(root, dhaba, "Dhaba", 21.0, -24.0, rot=-0.5)
colliders["boxes"].append([21.0, -24.0, 2.5, 1.7, -0.5])

posts = [(-20.0, 4.0), (-6.0, -2.0), (6.0, -2.0), (20.0, 4.0), (-8.0, 14.0), (8.0, 20.0)]


def build_posts(bm):
    for x, z in posts:
        box(bm, G(x, z, 1.4), (0.14, 0.14, 2.8), 0)
        box(bm, G(x, z, 2.95), (0.3, 0.3, 0.35), 1)
lamp_posts = P.mesh_template("LanternPosts", build_posts, [wood, lantern])
P.place(root, lamp_posts, "LanternPosts", 0, 0)
for x, z in posts:
    colliders["circles"].append([x, z, 0.2])


def build_bunting(bm):  # strings of little flags between the lantern posts, sagging
    k = 0
    for (ax, az), (bx, bz) in ((posts[0], posts[1]), (posts[1], posts[2]), (posts[2], posts[3]), (posts[4], posts[5]),
                               (posts[0], posts[4]), (posts[3], posts[5]), ((-14.0, -6.0), posts[1])):  # build 19: more flags
        a, b = Vector((ax, -az, 2.7)), Vector((bx, -bz, 2.7))
        n = int((b - a).length / 0.7)
        yaw = math.atan2(b.y - a.y, b.x - a.x)
        for i in range(1, n):
            f = i / n
            p = a.lerp(b, f)
            p.z -= math.sin(f * math.pi) * 0.6
            box(bm, Vector((p.x, p.y, p.z - 0.18)), (0.34, 0.02, 0.34), k % 5, rot=yaw)
            k += 1
bunting = P.mesh_template("Bunting", build_bunting, flags)
P.place(root, bunting, "Bunting", 0, 0)

# ------------------------------------------------------------------ markers for the game
P.marker(root, "SPAWN_Ash", -0.7, 3.0, facing=0)
P.marker(root, "SPAWN_Ana", 0.7, 3.0, facing=0)
gates = [(0.0, -33.5), (-29.0, -24.0), (29.0, -12.0), (-29.0, 22.0), (29.0, 26.0)]
for i, (gx, gz) in enumerate(gates):
    P.marker(root, f"GATE_{i}", gx, gz, width=4.0)
P.marker(root, "PUZZLE", 0.0, -8.0)
P.marker(root, "COLLIDERS", 0, 0, data=colliders)
P.marker(root, "BOUNDS", 0, 0, play=PLAY, fence=PLAY + 1.0)

tris = S.tris + sum(P.tri_count_mesh(o.data) for o in root.children_recursive if o.type == "MESH" and o.parent == root)
P.export_place(OUT, root)
print(f"TRIS {tris}")
print(json.dumps({"counts": S.count, "colliders": {k: len(v) for k, v in colliders.items()}, "gates": len(gates),
                  "seconds": round(time.time() - T0)}))
