"""Cubbon Park arena (Level 1, stages 1-3): a 60 x 60 m play area of lawns, laterite paths, a paved
plaza with a bronze stag statue, lamps, benches, flower beds and hedges inside an iron fence, the
glasshouse to the north and woods all round. Ground colour and soft shade under trees are painted
and baked into the ground textures. Run: python -I places/cubbon.py <out.glb>

Trees and bushes are stand-ins from the Ultimate Modular Ruins Pack until the Stylized Nature
MegaKit is staged; swap them in TREES / BUSHES below."""
import json
import math
import os
import random
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import bpy  # noqa: E402,F401  (loads mathutils)
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import places as P  # noqa: E402
from places import G  # noqa: E402

OUT = sys.argv[-1] if sys.argv[-1].endswith(".glb") else "/tmp/cubbon.glb"
PACKS = os.environ.get("YOM_PACKS", "/home/claude/packs")
RUINS = f"{PACKS}/ruins/Ultimate Modular Ruins Pack - Aug 2021"
PROPS = f"{PACKS}/props/Exports/glTF"
FAST = os.environ.get("YOM_FAST") == "1"     # low-res bake for quick looks
T0 = time.time()
rng = random.Random(7)

PLAY = 30.0          # play area half-size (matches the server sim)
FENCE = 31.0
OUTER = 96.0

bpy.ops.wm.read_factory_settings(use_empty=True)
root = P.scene_root("Cubbon")

# ------------------------------------------------------------------ materials
bark = P.principled("MI_Bark", image=P.load_image(f"{RUINS}/Textures/Bark_Texture.jpg"), rough=1.0)
leaf_img = P.load_image(f"{RUINS}/Textures/Leaf_Texture.png")
leaves = P.principled("MI_Leaves", image=leaf_img, alpha_clip=True, rough=0.9, cull=False)
iron = P.principled("MI_Iron", (0.035, 0.06, 0.045), rough=0.45, metal=0.6)
stone = P.principled("MI_Stone", (0.2, 0.18, 0.15), rough=0.85)
bronze = P.principled("MI_Bronze", (0.16, 0.26, 0.2), rough=0.4, metal=0.75)
hedge_m = P.principled("MI_Hedge", (0.045, 0.1, 0.028), rough=0.95)
lamp_glass = P.principled("MI_Lamp_Glow", (1.0, 0.86, 0.6), rough=0.3,
                          emission=(1.0, 0.72, 0.38), strength=1.0)
gh_frame = P.principled("MI_Glasshouse_Frame", (0.82, 0.83, 0.8), rough=0.5, metal=0.3)
gh_glass = P.principled("MI_Glasshouse_Glass", (0.7, 0.86, 0.9), rough=0.05, alpha=0.22, cull=False)


def rebind(template, mapping):
    for i, m in enumerate(template.data.materials):
        for prefix, new in mapping.items():
            if m and m.name.startswith(prefix):
                template.data.materials[i] = new
    return template


TREE_MATS = {"Bark": bark, "Texture_Leaves": leaves}
TREES = [rebind(P.load_blend(f"{RUINS}/Blends/{n}.blend", n), TREE_MATS) for n in ("Tree_1", "Tree_2", "Tree_3")]
BUSHES = [rebind(P.load_blend(f"{RUINS}/Blends/{n}.blend", n), TREE_MATS) for n in ("Bush_Large", "Bush_Round")]
stag = rebind(P.load_blend(f"{RUINS}/Blends/Statue_Stag.blend", "Statue_Stag"), {"Stone": bronze})
bench = P.load_gltf(f"{PROPS}/Bench.gltf", "Bench")
import cubbon_landmarks as LM  # noqa: E402  (build 18: library, Vidhana Soudha, pink trees, picnic mats)
LMK = LM.templates(bark, leaf_img, TREES[1:])
TEX_OUT = os.environ.get("YOM_TEX_OUT", "/tmp/yom_textures")
os.makedirs(TEX_OUT, exist_ok=True)
FAR = []
for t in TREES[1:]:
    img, S_, cy = P.render_impostor(t, f"{TEX_OUT}/T_Impostor_{t.name}.png", res=256 if FAST else 512, samples=8 if FAST else 24)
    FAR.append(P.card_template("Far_" + t.name, img, S_, cy, "MI_Impostor_" + t.name))
print(f"impostors {time.time() - T0:.0f}s", flush=True)


# ------------------------------------------------------------------ scripted props

def box(bm, center, size, mat=0, rot=None):
    m = Matrix.Translation(center) @ (rot.to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*size, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = mat


def beam(bm, a, b, t, mat=0):
    a, b = Vector(a), Vector(b)
    d = b - a
    q = d.normalized().to_track_quat("Z", "Y").to_matrix()
    box(bm, (a + b) / 2, (t, t, d.length), mat, q)


def cyl(bm, base, r1, r2, h, segs=8, mat=0):
    m = Matrix.Translation(Vector(base) + Vector((0, 0, h / 2)))
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def build_lamp(bm):          # Victorian park lamp, lantern centre at 3.25 m
    cyl(bm, (0, 0, 0), 0.17, 0.13, 0.45, 8, 0)
    cyl(bm, (0, 0, 0.45), 0.07, 0.055, 2.5, 8, 0)
    cyl(bm, (0, 0, 2.95), 0.06, 0.13, 0.12, 8, 0)
    cyl(bm, (0, 0, 3.07), 0.15, 0.2, 0.36, 4, 1)          # glowing lantern
    cyl(bm, (0, 0, 3.43), 0.24, 0.02, 0.22, 4, 0)          # cap


def build_fence(bm):         # 2.5 m iron fence panel along x, post at x = 0
    box(bm, Vector((0, 0, 0.6)), (0.09, 0.09, 1.2), 0)
    cyl(bm, (0, 0, 1.2), 0.06, 0.0, 0.14, 4, 0)
    for z in (0.15, 0.95):
        box(bm, Vector((1.25, 0, z)), (2.5, 0.035, 0.05), 0)
    for i in range(1, 10):
        box(bm, Vector((i * 0.25, 0, 0.55)), (0.025, 0.025, 1.0), 0)


def build_hedge(bm):         # lumpy clipped hedge block, 2 m x 0.9 m x 1.05 m
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((0, 0, 0.525)) @ Matrix.Diagonal((2.05, 0.9, 1.05, 1)))
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    lr = random.Random(3)
    for v in bm.verts:
        if v.co.z > 0.02:
            v.co += Vector((lr.uniform(-0.05, 0.05), lr.uniform(-0.06, 0.06), lr.uniform(-0.05, 0.06)))
    sharp = [e for e in bm.edges if e.calc_face_angle(0) > 1.2]
    bmesh.ops.bevel(bm, geom=sharp + list({v for e in sharp for v in e.verts}), offset=0.08, segments=1, affect="EDGES")


def build_pillar(bm):        # gate pillar
    box(bm, Vector((0, 0, 0.9)), (0.7, 0.7, 1.8), 0)
    box(bm, Vector((0, 0, 1.86)), (0.85, 0.85, 0.12), 0)
    cyl(bm, (0, 0, 1.92), 0.2, 0.05, 0.4, 4, 0)


def build_pedestal(bm):
    box(bm, Vector((0, 0, 0.2)), (3.4, 2.2, 0.4), 0)
    box(bm, Vector((0, 0, 0.75)), (2.9, 1.7, 0.7), 0)
    box(bm, Vector((0, 0, 1.16)), (3.1, 1.9, 0.12), 0)


lamp = P.mesh_template("Lamp", build_lamp, [iron, lamp_glass])
fence = P.mesh_template("Fence", build_fence, [iron])
hedge = P.mesh_template("Hedge", build_hedge, [hedge_m])
pillar = P.mesh_template("GatePillar", build_pillar, [stone])
pedestal = P.mesh_template("Pedestal", build_pedestal, [stone])


def grass_card(name, flowers=None, seed=1):
    """Alpha-tested grass tuft texture painted with tapered blades (optionally flower heads)."""
    S = 256
    lr = np.random.default_rng(seed)
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    t = yy / S                                   # 0 at the bottom row (Blender row 0 = bottom)
    for _ in range(34):
        b = lr.uniform(0.18, 0.82) * S
        h = lr.uniform(0.45, 0.98)
        lean = lr.uniform(-0.28, 0.28) * S
        w0 = lr.uniform(0.022, 0.04) * S
        tt = t / h
        cx = b + lean * tt ** 1.6
        width = w0 * (1 - tt)
        m = (tt <= 1) & (np.abs(xx - cx) < width / 2)
        shade = lr.uniform(0.85, 1.15)
        col = P.mix((0.2, 0.34, 0.08), (0.55, 0.7, 0.24), np.clip(tt, 0, 1)) * shade
        rgb[m] = col[m]
        a[m] = 1
    if flowers:
        for _ in range(16):
            cx, cy = lr.uniform(0.15, 0.85) * S, lr.uniform(0.55, 0.9) * S
            r = lr.uniform(0.03, 0.05) * S
            m = (xx - cx) ** 2 + (yy - cy) ** 2 < r * r
            rgb[m] = flowers[lr.integers(len(flowers))]
            a[m] = 1
    img = P.save_image(name, rgb, a)
    return img


def build_tuft(bm, w=0.7, h=0.5):
    uv = bm.loops.layers.uv.new("UVMap")
    for k in range(3):
        ang = k * math.pi / 3
        dx, dy = math.cos(ang) * w / 2, math.sin(ang) * w / 2
        vs = [bm.verts.new(c) for c in ((-dx, -dy, 0), (dx, dy, 0), (dx, dy, h), (-dx, -dy, h))]
        f = bm.faces.new(vs)
        for loop, st in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            loop[uv].uv = st


def tuft_template(name, img):
    t = P.mesh_template(name, build_tuft, [P.principled("MI_" + name, image=img, alpha_clip=True, rough=0.95, cull=False)])
    t.data.normals_split_custom_set_from_vertices([(0, 0, 1)] * len(t.data.vertices))
    return t


grass = tuft_template("GrassTuft", grass_card("T_GrassTuft"))
flower = tuft_template("FlowerTuft", grass_card("T_FlowerTuft", [(0.95, 0.25, 0.3), (1.0, 0.8, 0.2), (0.95, 0.55, 0.75), (1, 1, 0.95)], seed=5))


def glasshouse(cx, cz, L=18.0, D=9.0, wall=3.2):
    """Iron-and-glass house: glazed walls with a south door, barrel-vault roof along x."""
    bm = bmesh.new()
    R, base = D / 2, 0.5
    top = base + wall
    box(bm, Vector((0, 0, base / 2)), (L + 0.8, D + 0.8, base), 2)
    ribs = int(L / 1.5)
    xs = [-L / 2 + i * L / ribs for i in range(ribs + 1)]
    arc = [(math.cos(math.pi * k / 16) * R, math.sin(math.pi * k / 16) * R) for k in range(17)]
    for x in xs:
        for yy, zz in ((-R, 0), (R, 0)):
            beam(bm, (x, yy, base), (x, yy, top), 0.12, 0)
        for (y0, z0), (y1, z1) in zip(arc[:-1], arc[1:]):
            beam(bm, (x, y0, top + z0), (x, y1, top + z1), 0.1, 0)
    for k in (0, 4, 8, 12, 16):
        y, z = arc[k]
        beam(bm, (-L / 2, y, top + z), (L / 2, y, top + z), 0.09, 0)
    for y in (-R, R):
        for z in (base + 0.05, base + 1.1, top):
            beam(bm, (-L / 2, y, z), (L / 2, y, z), 0.08, 0)
    for x in (-L / 2, L / 2):
        for i in range(7):
            y = -R + i * D / 6
            h = math.sqrt(max(R * R - y * y, 0))
            beam(bm, (x, y, base), (x, y, top + h), 0.08, 0)
    # glass
    def quad(a, b, c, d):
        f = bm.faces.new([bm.verts.new(v) for v in (a, b, c, d)])
        f.material_index = 1
    door = 1.2
    for y in (-R, R):
        if y < 0:      # south face (Blender -y is game +z): leave a door gap in the middle
            quad((-L / 2, y, base), (-door, y, base), (-door, y, top), (-L / 2, y, top))
            quad((door, y, base), (L / 2, y, base), (L / 2, y, top), (door, y, top))
            quad((-door, y, base + 2.7), (door, y, base + 2.7), (door, y, top), (-door, y, top))
        else:
            quad((-L / 2, y, base), (L / 2, y, base), (L / 2, y, top), (-L / 2, y, top))
    for x in (-L / 2, L / 2):
        quad((x, -R, base), (x, R, base), (x, R, top), (x, -R, top))
        for (y0, z0), (y1, z1) in zip(arc[:-1], arc[1:]):
            f = bm.faces.new([bm.verts.new((x, 0, top)), bm.verts.new((x, y0, top + z0)), bm.verts.new((x, y1, top + z1))])
            f.material_index = 1
    for (y0, z0), (y1, z1) in zip(arc[:-1], arc[1:]):
        quad((-L / 2, y0, top + z0), (L / 2, y0, top + z0), (L / 2, y1, top + z1), (-L / 2, y1, top + z1))
    me = bpy.data.meshes.new("Glasshouse")
    bm.to_mesh(me)
    bm.free()
    for m in (gh_frame, gh_glass, stone):
        me.materials.append(m)
    t = bpy.data.objects.new("Glasshouse", me)
    return P.place(root, t, "Glasshouse", cx, cz)


# ------------------------------------------------------------------ layout (game space: x right, z south)
PATHS = [  # (control points, width)
    ([(0, 75), (0, 40), (0, 20), (0, 7)], 3.4),                                   # main, from the south gate
    ([(0, -7), (0, -20), (0, -31.5), (0, -33)], 3.0),                              # north, to the glasshouse
    ([(7, 0), (14, 2.5), (22, -2), (31, -6), (48, -9), (80, -10)], 2.6),            # east
    ([(-7, 0), (-14, -2.5), (-22, 2), (-31, 6), (-48, 9), (-80, 10)], 2.6),         # west
    ([(5, -5), (11, -13), (19, -17), (24, -25), (27.5, -31), (30, -37.5)], 1.7),    # north-east walk, to Vidhana Soudha
    ([(-5, -5), (-7.5, -7.5), (-10, -10), (-12.6, -12.6)], 2.4),                    # build 18: to the library door
    ([(-5, 5), (-11, 13), (-19, 17), (-24, 25), (-27.5, 31), (-30, 40)], 1.7),      # south-west walk
]
PATHS = [(P.catmull(pts, 10), w) for pts, w in PATHS]
LINES = [pts for pts, _ in PATHS]
PLAZA = 7.0
BEDS = [(math.cos(a) * 10.6, math.sin(a) * 10.6) for a in (math.pi / 4 * k for k in (1, 3, 5, 7))]
BED_R = 1.9
GLASS = (0.0, -37.5, 19.0, 10.0)      # centre x, z, size x, z (with the plinth)


LIB = (-18.0, -18.0, 11.5)            # build 18: the red library in the north-west corner (centre x, z, radius)
SOUDHA = (40.0, -53.0, 34.0, 13.5)     # Vidhana Soudha beyond the north-east fence (centre x, z, half x, half z)


def near_landmark(x, z, margin=0.0):
    if math.hypot(x - LIB[0], z - LIB[1]) < LIB[2] + margin:
        return True
    return abs(x - SOUDHA[0]) < SOUDHA[2] + margin and abs(z - SOUDHA[1]) < SOUDHA[3] + margin


def path_clear(x, z, margin):
    for pts, w in PATHS:
        if P.min_dist_to_polylines(x, z, [pts]) < w / 2 + margin:
            return False
    return True


def in_glasshouse(x, z, margin=0):
    gx, gz, sx, sz = GLASS
    return abs(x - gx) < sx / 2 + margin and abs(z - gz) < sz / 2 + margin


# ------------------------------------------------------------------ ground painting

def paint(X, Z):
    n_big = P.fbm(X, Z, 0.045, 4, 1)
    n_mid = P.fbm(X, Z, 0.35, 3, 2)
    n_fine = P.noise(X, Z, 9.0, 3)
    n_fine2 = P.noise(X, Z, 23.0, 4)
    col = P.mix((0.2, 0.33, 0.09), (0.37, 0.5, 0.15), P.smoothstep(0.3, 0.75, n_big))
    col = P.mix(col, (0.5, 0.48, 0.24), P.smoothstep(0.62, 0.8, P.fbm(X, Z, 0.08, 3, 9)) * 0.55)
    col *= (0.88 + 0.22 * n_fine)[..., None] * (0.94 + 0.12 * n_fine2)[..., None]
    # worn dirt around paths, then laterite gravel paths
    for pts, w in PATHS:
        d = P.polyline_distance(X, Z, pts, w + 1.5)
        edge = w / 2 + (n_mid - 0.5) * 0.35
        worn = (1 - P.smoothstep(edge, edge + 0.7, d)) * 0.6
        col = P.mix(col, (0.36, 0.29, 0.17), worn)
        gravel = P.mix((0.44, 0.25, 0.16), (0.6, 0.37, 0.24), n_fine) * (0.9 + 0.2 * n_fine2)[..., None]
        gravel = P.mix(gravel, (0.38, 0.22, 0.14), (1 - P.smoothstep(0.0, 0.55, edge - d)) * 0.5)
        col = P.mix(col, gravel, 1 - P.smoothstep(edge - 0.06, edge + 0.06, d))
    # plaza pavers in rings
    r = np.hypot(X, Z)
    th = np.arctan2(Z, X)
    ring = np.floor(r / 0.75)
    joint = (np.abs(r / 0.75 - np.round(r / 0.75)) < 0.035) | \
            (np.abs(((th * np.maximum(ring, 1) * 0.75 / 0.85) + ring * 0.37) % 1 - 0.5) > 0.47)
    paver = P.mix((0.6, 0.56, 0.5), (0.7, 0.66, 0.59), P.noise(np.floor(th * 9), ring, 1.0, 11)) * (0.94 + 0.1 * n_fine)[..., None]
    paver = np.where(joint[..., None], np.float32(0.72) * paver, paver)
    border = (r > PLAZA - 0.45) & (r < PLAZA)
    paver = np.where(border[..., None], P.mix((0.42, 0.38, 0.33), (0.5, 0.45, 0.39), n_fine), paver)
    col = P.mix(col, paver, 1 - P.smoothstep(PLAZA - 0.02, PLAZA + 0.04, r))
    # flower beds
    for bx, bz in BEDS:
        d = np.hypot(X - bx, Z - bz)
        soil = P.mix((0.22, 0.15, 0.09), (0.33, 0.23, 0.14), n_fine)
        col = P.mix(col, soil, 1 - P.smoothstep(BED_R - 0.05, BED_R + 0.05, d))
        col = P.mix(col, (0.5, 0.47, 0.42), ((d > BED_R) & (d < BED_R + 0.22)).astype(np.float32))
    # glasshouse forecourt
    gx, gz, sx, sz = GLASS
    court = (np.abs(X - gx) < sx / 2 + 2.5) & (np.abs(Z - gz) < sz / 2 + 2.5)
    col = P.mix(col, P.mix((0.44, 0.26, 0.17), (0.58, 0.36, 0.23), n_fine), court.astype(np.float32))
    return col


def ground(name, half, step, tex_res, ao_res, hole=None, height=None):
    ob = P.ground_grid(name, half, step, half, hole=hole, height=height)
    ob.parent = root
    X, Z = P.texel_grid(tex_res, half)
    col = paint(X, Z)
    mat = P.principled("MI_" + name, rough=0.95)
    ob.data.materials.append(mat)
    return ob, col


def berm(x, z):
    e = max(abs(x), abs(z))
    return float(P.smoothstep(36, 80, np.float32(e)) * 4.0 + P.fbm(np.float32(x), np.float32(z), 0.05, 2, 21) * P.smoothstep(34, 50, np.float32(e)) * 2.0)


g_in, col_in = ground("Ground_Park", 32.0, 2.0, 1024 if FAST else 2048, 0)
g_out, col_out = ground("Ground_Outer", OUTER, 4.0, 512 if FAST else 1024, 0, hole=32.0, height=berm)
print(f"ground painted {time.time() - T0:.0f}s", flush=True)

# ------------------------------------------------------------------ scatter
S = P.Scatter(root, chunk=16.0)
colliders = {"circles": [], "boxes": []}
lamps = []

# plaza: statue on a pedestal, lamps and benches in a ring
P.place(root, pedestal, "Pedestal", 0, 0)
P.place(root, stag, "Statue_Stag", 0, 0, rot=math.radians(200), scale=0.85, y=1.22)
colliders["boxes"].append([0, 0, 1.7, 1.1, 0])
for k in range(8):
    a = math.pi / 8 + k * math.pi / 4
    x, z = math.cos(a) * (PLAZA + 0.5), math.sin(a) * (PLAZA + 0.5)
    S.add("Lamp", lamp, x, z)
    lamps.append([x, 3.25, z])
    colliders["circles"].append([round(x, 2), round(z, 2), 0.2])
for k in range(4):      # benches between the paths, facing the statue
    a = math.pi / 4 + k * math.pi / 2
    for da in (-0.18, 0.18):
        x, z = math.cos(a + da) * (PLAZA - 0.9), math.sin(a + da) * (PLAZA - 0.9)
        rot = math.atan2(-z, x) + math.pi / 2
        S.add("Bench", bench, x, z, rot=rot)
        colliders["boxes"].append([round(x, 2), round(z, 2), 0.9, 0.35, round(rot, 3)])

# lamps and benches along the paths
for pts, w in PATHS:
    acc, side = 4.0, 1
    for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
        seg = math.hypot(bx - ax, bz - az)
        acc += seg
        if acc < 11.0:
            continue
        acc = 0.0
        nx, nz = -(bz - az) / seg, (bx - ax) / seg
        x, z = bx + nx * side * (w / 2 + 0.55), bz + nz * side * (w / 2 + 0.55)
        e = max(abs(x), abs(z))
        if math.hypot(x, z) < PLAZA + 2 or e > 62 or abs(e - FENCE) < 1.5 or in_glasshouse(x, z, 2):
            continue
        S.add("Lamp", lamp, x, z)
        lamps.append([round(x, 2), 3.25, round(z, 2)])
        if e < PLAY:
            colliders["circles"].append([round(x, 2), round(z, 2), 0.2])
        bxp, bzp = bx - nx * side * (w / 2 + 0.75), bz - nz * side * (w / 2 + 0.75)
        if e < PLAY - 2 and rng.random() < 0.6:
            rot = math.atan2(nz * side, -nx * side) + math.pi / 2
            S.add("Bench", bench, bxp, bzp, rot=rot)
            colliders["boxes"].append([round(bxp, 2), round(bzp, 2), 0.9, 0.35, round(rot, 3)])
        side = -side

# fence, hedge and gate pillars on the boundary; gaps where paths leave the park
GAPS = []
for pts, w in PATHS:
    for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
        for t in np.linspace(0, 1, 6):
            x, z = ax + (bx - ax) * t, az + (bz - az) * t
            if abs(max(abs(x), abs(z)) - FENCE) < 0.4:
                GAPS.append((x, z, w / 2 + 1.0))


def gap_at(x, z):
    return any(math.hypot(x - gx, z - gz) < r for gx, gz, r in GAPS)


PANELS = 25
PSTEP = 2 * FENCE / PANELS
for side in range(4):
    for i in range(PANELS):
        u = -FENCE + i * PSTEP
        x, z, rot = [(u, -FENCE, 0), (FENCE, u, -math.pi / 2), (u, FENCE, 0), (-FENCE, u, -math.pi / 2)][side]
        ex, ez = x + math.cos(rot) * PSTEP, z - math.sin(rot) * PSTEP
        if gap_at(x, z) or gap_at(ex, ez) or gap_at((x + ex) / 2, (z + ez) / 2):
            continue
        S.add("Fence", fence, x, z, rot=rot, sxyz=(PSTEP / 2.5, 1, 1))
    for i in range(int(2 * (FENCE - 1) / 2.0)):
        u = -(FENCE - 1) + 1.0 + i * 2.0
        x, z, rot = [(u, -(FENCE - 0.9), 0), (FENCE - 0.9, u, math.pi / 2), (u, FENCE - 0.9, 0), (-(FENCE - 0.9), u, math.pi / 2)][side]
        if gap_at(x, z) or gap_at(x + math.cos(rot), z - math.sin(rot)) or gap_at(x - math.cos(rot), z + math.sin(rot)) \
                or near_landmark(x, z, 0.3):
            continue
        S.add("Hedge", hedge, x, z, rot=rot + rng.uniform(-0.02, 0.02), sxyz=(1.0, 1.0, rng.uniform(0.92, 1.1)))
gates = []
for gx, gz, r in GAPS:
    if any(math.hypot(gx - a, gz - b) < 3 for a, b, _ in gates):
        continue
    nx, nz = (1, 0) if abs(abs(gz) - FENCE) < 0.5 else (0, 1)
    for s in (-1, 1):
        S.add("GatePillar", pillar, gx + nx * s * r, gz + nz * s * r)
    gates.append((gx, gz, r))

# trees: a few big shade trees inside the play area (colliders), woods outside the fence
inside = P.poisson(rng, 10, lambda: (rng.uniform(-26, 26), rng.uniform(-26, 26)),
                   lambda x, z: math.hypot(x, z) > 12 and path_clear(x, z, 3.5) and not near_landmark(x, z, 2.5)
                   and min(math.hypot(x - bx, z - bz) for bx, bz in BEDS) > 4, 11)
for x, z in inside:
    ti = rng.randrange(len(TREES) - 1)
    s = rng.uniform(2.6, 3.1)
    if rng.random() < 0.6:   # build 18: pink trumpet trees (Tabebuia) in bloom, petals fallen round them
        t = LMK["pinks"][ti]
        S.add("Petals", LMK["petals"], x, z, rot=rng.uniform(0, 6.28), scale=s / 2.6)
    else:
        t = TREES[1 + ti]
    S.add("Tree_" + t.name, t, x, z, rot=rng.uniform(0, 6.28), scale=s)
    colliders["circles"].append([round(x, 2), round(z, 2), round(0.17 * s, 2)])
outside = P.poisson(rng, 170, lambda: (rng.uniform(-54, 54), rng.uniform(-54, 54)),
                    lambda x, z: max(abs(x), abs(z)) > FENCE + 3 and path_clear(x, z, 2.5) and not in_glasshouse(x, z, 4)
                    and not near_landmark(x, z, 4), 5.6)
for x, z in outside:
    e = max(abs(x), abs(z))
    t = TREES[0] if e > 46 and rng.random() < 0.6 else rng.choice(TREES)
    if e < 44 and t is not TREES[0] and rng.random() < 0.4:   # build 18: pink ones along the fence too
        t = LMK["pinks"][TREES.index(t) - 1]
    S.add("Tree_" + t.name, t, x, z, rot=rng.uniform(0, 6.28), scale=rng.uniform(2.3, 3.2), y=berm(x, z) - 0.1)

far = P.poisson(rng, 900, lambda: (rng.uniform(-92, 92), rng.uniform(-92, 92)),
                lambda x, z: max(abs(x), abs(z)) > 50 and path_clear(x, z, 2.0) and not near_landmark(x, z, 6), 4.2)
for x, z in far:
    t = rng.choice(FAR)
    S.add("Far_" + t.name.split("_", 1)[1], t, x, z, rot=rng.uniform(0, 6.28), scale=rng.uniform(2.4, 3.4), y=berm(x, z) - 0.2)

# bushes along the inside of the hedge and by path edges; flower tufts in the beds; grass tufts
for x, z in P.poisson(rng, 70, lambda: (rng.uniform(-29, 29), rng.uniform(-29, 29)),
                      lambda x, z: (max(abs(x), abs(z)) > 26 or not path_clear(x, z, 1.4)) and path_clear(x, z, 0.9)
                      and math.hypot(x, z) > PLAZA + 1.5 and max(abs(x), abs(z)) < 29.2 and not near_landmark(x, z, 1.0), 3.0):
    b = rng.choice(BUSHES)
    S.add(b.name, b, x, z, rot=rng.uniform(0, 6.28), scale=rng.uniform(1.1, 1.6))
for bx, bz in BEDS:
    for k in range(26):
        a, rr = rng.uniform(0, 6.28), BED_R * math.sqrt(rng.random()) * 0.92
        S.add("FlowerTuft", flower, bx + math.cos(a) * rr, bz + math.sin(a) * rr, rot=rng.uniform(0, 6.28), scale=rng.uniform(0.8, 1.2))
    colliders["circles"].append([round(bx, 2), round(bz, 2), BED_R + 0.2])
tree_pts = inside + [p for p in outside if max(abs(p[0]), abs(p[1])) < 44]
for k in range(2200):
    if k % 3 == 0 and tree_pts:     # clumps at tree bases
        tx, tz = rng.choice(tree_pts)
        a, rr = rng.uniform(0, 6.28), rng.uniform(0.8, 3.5)
        x, z = tx + math.cos(a) * rr, tz + math.sin(a) * rr
    else:
        x, z = rng.uniform(-44, 44), rng.uniform(-44, 44)
    if not path_clear(x, z, 0.25) or math.hypot(x, z) < PLAZA + 0.3 or in_glasshouse(x, z, 3) or near_landmark(x, z, 0.5):
        continue
    if any(math.hypot(x - bx, z - bz) < BED_R + 0.3 for bx, bz in BEDS):
        continue
    if max(abs(x), abs(z)) < 24 and rng.random() < 0.55:    # keep the open lawns calmer
        continue
    y = berm(x, z) if max(abs(x), abs(z)) > 32 else 0.0
    S.add("GrassTuft", grass, x, z, rot=rng.uniform(0, 6.28), scale=rng.uniform(0.7, 1.3), y=y)

glasshouse(GLASS[0], GLASS[1])

# build 18: the red State Central Library in the north-west corner, its door facing the plaza
LIB_ROT = math.pi / 4


def lib_pt(lx, ly):
    c, s_ = math.cos(LIB_ROT), math.sin(LIB_ROT)
    return LIB[0] + lx * c - ly * s_, LIB[1] - (lx * s_ + ly * c)


P.place(root, LMK["library"], "Library", LIB[0], LIB[1], rot=LIB_ROT)
for lx, ly, r in ((0, 0, 6.4), (9.6, 0.5, 4.7), (-9.6, 0.5, 4.7), (0, -6.6, 1.9)):
    x, z = lib_pt(lx, ly)
    colliders["circles"].append([round(x, 2), round(z, 2), r])
# Vidhana Soudha beyond the north-east fence, its steps where the north-east walk ends
P.place(root, LMK["soudha"], "VidhanaSoudha", SOUDHA[0], SOUDHA[1])
# picnic mats on the open lawns (no colliders: you can walk over them)
trunks = [(c[0], c[1]) for c in colliders["circles"]]
mats = P.poisson(rng, 7, lambda: (rng.uniform(-25, 25), rng.uniform(-25, 25)),
                 lambda x, z: path_clear(x, z, 2.2) and math.hypot(x, z) > PLAZA + 4 and not near_landmark(x, z, 2.0)
                 and min(math.hypot(x - a, z - b) for a, b in trunks) > 3.2
                 and min(math.hypot(x - bx, z - bz) for bx, bz in BEDS) > 3.8, 9)
for k, (x, z) in enumerate(mats):
    P.place(root, LMK["mats"][k % 3], "PicnicMat_%d" % k, x, z, rot=rng.uniform(0, 6.28))
print(f"scattered {S.count}  {time.time() - T0:.0f}s", flush=True)

# ------------------------------------------------------------------ markers for the game
P.marker(root, "SPAWN_Ash", -0.7, 24.0, facing=180)
P.marker(root, "SPAWN_Ana", 0.7, 24.0, facing=180)
for i, (gx, gz, r) in enumerate(gates):
    P.marker(root, f"GATE_{i}", gx * 1.08, gz * 1.08, width=round(2 * r, 2))
P.marker(root, "COLLIDERS", 0, 0, data=colliders)
P.marker(root, "LAMPS", 0, 0, data=lamps)
P.marker(root, "BOUNDS", 0, 0, play=PLAY, fence=FENCE)

# ------------------------------------------------------------------ bake soft shade into the ground
for ob, col, res in ((g_in, col_in, 512 if FAST else 1024), (g_out, col_out, 256 if FAST else 512)):
    ao = P.bake_ao(ob, res, distance=6.0, samples=8 if FAST else 24)
    k = col.shape[0] // res
    ao = np.repeat(np.repeat(ao, k, 0), k, 1)
    pad = np.pad(ao, 1, mode="edge")
    ao = sum(pad[1 + dy:1 + dy + ao.shape[0], 1 + dx:1 + dx + ao.shape[1]] for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9
    shaded = col * (0.35 + 0.65 * np.clip(ao, 0, 1) ** 0.8)[..., None]
    img = P.save_image("T_" + ob.name, shaded)
    mat = ob.data.materials[0]
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    print(f"baked {ob.name} {time.time() - T0:.0f}s", flush=True)

tris = S.tris + sum(P.tri_count_mesh(o.data) for o in root.children_recursive if o.type == "MESH" and o.parent == root)
P.export_place(OUT, root)
print(f"TRIS {tris}")
print(json.dumps({"counts": S.count, "lamps": len(lamps), "colliders": {k: len(v) for k, v in colliders.items()},
                  "gates": len(gates), "seconds": round(time.time() - T0)}))
