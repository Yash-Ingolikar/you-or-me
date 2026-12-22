"""Build 18: Cubbon Park's famous sights, as our own simple models (built from primitives, not
copied from anyone's model): the red State Central Library, Vidhana Soudha, pink trumpet trees
(Tabebuia) with fallen petals, and picnic mats on the lawns. Used by places/cubbon.py."""
import math
import random

import bmesh
import numpy as np
from mathutils import Matrix, Vector

import places as P


def _faces_mat(res, mat):
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def box(bm, c, size, mat=0, rot_z=0.0):
    m = Matrix.Translation(c) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Diagonal((*size, 1))
    _faces_mat(bmesh.ops.create_cube(bm, size=1.0, matrix=m), mat)


def cyl(bm, base, r1, r2, h, segs=16, mat=0):
    m = Matrix.Translation(Vector(base) + Vector((0, 0, h / 2)))
    _faces_mat(bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m), mat)


def hip_roof(bm, cx, cy, z, sx, sy, h, mat):
    """A hipped roof over an sx by sy rectangle (ridge along the longer side)."""
    a = [bm.verts.new((cx + dx * sx / 2, cy + dy * sy / 2, z)) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    if sx >= sy:
        r = [bm.verts.new((cx + d * (sx - sy) / 2, cy, z + h)) for d in (-1, 1)]
        faces = [(a[0], a[1], r[1], r[0]), (a[2], a[3], r[0], r[1]), (a[1], a[2], r[1]), (a[3], a[0], r[0])]
    else:
        r = [bm.verts.new((cx, cy + d * (sy - sx) / 2, z + h)) for d in (-1, 1)]
        faces = [(a[1], a[2], r[1], r[0]), (a[3], a[0], r[0], r[1]), (a[0], a[1], r[0]), (a[2], a[3], r[1])]
    for f in faces:
        bm.faces.new(f).material_index = mat


def dome(bm, base, r, h, segs=16, mat=0, steps=4):
    """A rounded dome from stacked frusta."""
    z0 = base[2]
    for k in range(steps):
        a0, a1 = math.pi / 2 * k / steps, math.pi / 2 * (k + 1) / steps
        cyl(bm, (base[0], base[1], z0 + h * math.sin(a0)), r * math.cos(a0), max(r * math.cos(a1), 0.05),
            h * (math.sin(a1) - math.sin(a0)), segs, mat)


# ---------------------------------------------------------------- the red library
# Materials: 0 red walls, 1 white trim, 2 dark windows, 3 roof tiles. Front faces Blender -y.
def build_library(bm):
    box(bm, Vector((0, 0, 0.3)), (23, 15, 0.6), 1)
    cyl(bm, (0, 0, 0.6), 6.0, 6.0, 9.0, 16, 0)                 # the round reading hall
    cyl(bm, (0, 0, 9.6), 6.4, 6.4, 0.45, 16, 1)
    cyl(bm, (0, 0, 10.05), 4.7, 4.7, 2.4, 16, 0)               # clerestory
    cyl(bm, (0, 0, 12.45), 5.0, 5.0, 0.3, 16, 1)
    cyl(bm, (0, 0, 12.75), 5.3, 0.35, 3.6, 16, 3)              # roof
    cyl(bm, (0, 0, 16.35), 0.28, 0.05, 1.5, 6, 1)              # finial
    for k in range(16):
        a = 2 * math.pi * (k + 0.5) / 16
        dx, dy = math.sin(a), -math.cos(a)
        if abs(dx) > 0.75:          # hidden behind the wings
            continue
        for z, hgt in ((2.0, 2.6), (5.9, 2.4)):
            box(bm, Vector((dx * 6.02, dy * 6.02, z + hgt / 2)), (1.15, 0.18, hgt), 2, a)
            box(bm, Vector((dx * 6.06, dy * 6.06, z + hgt + 0.12)), (1.5, 0.14, 0.24), 1, a)
        box(bm, Vector((dx * 4.72, dy * 4.72, 11.2)), (0.8, 0.14, 1.3), 2, a)
        box(bm, Vector((dx * 6.1, dy * 6.1, 5.2)), (0.32, 0.12, 9.0), 1, a)   # pilaster
    for sx in (-1, 1):              # the two wings
        cx = sx * 9.6
        box(bm, Vector((cx, 0.5, 0.6 + 3.8)), (7.0, 9.0, 7.6), 0)
        box(bm, Vector((cx, 0.5, 8.35)), (7.5, 9.5, 0.4), 1)
        hip_roof(bm, cx, 0.5, 8.55, 7.3, 9.3, 2.4, 3)
        for wx in (-2.2, 0.0, 2.2):
            for z in (1.7, 4.8):
                box(bm, Vector((cx + wx, -4.02, z + 1.15)), (1.1, 0.15, 2.3), 2)
                box(bm, Vector((cx + wx, -4.06, z + 2.42)), (1.4, 0.12, 0.22), 1)
        for ex in (-3.5, 3.5):      # corner turrets
            cyl(bm, (cx + ex, -4.0, 0.6), 0.5, 0.5, 8.6, 8, 0)
            cyl(bm, (cx + ex, -4.0, 9.2), 0.62, 0.05, 1.6, 8, 1)
    box(bm, Vector((0, -6.6, 0.6 + 2.6)), (3.6, 1.6, 5.2), 1)  # the entrance porch
    box(bm, Vector((0, -7.42, 0.6 + 1.6)), (1.8, 0.1, 3.2), 2)
    box(bm, Vector((0, -7.44, 4.6)), (2.6, 0.08, 0.7), 1)      # the name board


# ---------------------------------------------------------------- Vidhana Soudha
# Materials: 0 cream stone, 1 shaded stone, 2 dark windows, 3 gold. Front faces Blender -y.
def build_soudha(bm):
    box(bm, Vector((0, 0, 0.8)), (64, 22, 1.6), 1)
    for k in range(4):              # the wide front steps
        box(bm, Vector((0, -11.5 - k * 0.8 - 3.5, 1.6 - 0.4 * k - 0.2)), (22 - k, 0.8, 0.4), 1)
    box(bm, Vector((0, 0, 1.6 + 6.0)), (56, 18, 12.0), 0)       # main block
    box(bm, Vector((0, 0, 13.95)), (57, 19, 0.7), 1)
    for x in [x * 2.6 - 26.0 for x in range(21)]:              # rows of windows
        if abs(x) < 10.5:
            continue
        for z in (3.4, 7.0, 10.6):
            box(bm, Vector((x, -9.05, z + 0.9)), (1.15, 0.2, 1.8), 2)
    for sx in (-1, 1):              # end pavilions, a little taller, each with a dome
        cx = sx * 27.0
        box(bm, Vector((cx, -0.5, 1.6 + 7.2)), (9.0, 19.5, 14.4), 0)
        box(bm, Vector((cx, -0.5, 16.3)), (9.6, 20.0, 0.6), 1)
        cyl(bm, (cx, -6.0, 16.6), 2.6, 2.6, 2.4, 12, 0)
        dome(bm, (cx, -6.0, 19.0), 2.9, 3.0, 12, 0)
        cyl(bm, (cx, -6.0, 22.0), 0.25, 0.05, 1.2, 6, 3)
        for z in (3.4, 7.0, 10.6):
            for wx in (-2.4, 0.0, 2.4):
                box(bm, Vector((cx + wx, -10.3, z + 0.9)), (1.0, 0.2, 1.8), 2)
    box(bm, Vector((0, -12.0, 1.6 + 7.0)), (21, 6.5, 14.0), 0)  # the central portico
    for k in range(12):
        x = -9.0 + k * (18.0 / 11.0)
        cyl(bm, (x, -15.6, 1.6), 0.55, 0.5, 12.0, 10, 0)
    box(bm, Vector((0, -14.2, 14.6)), (21.5, 3.6, 1.8), 1)      # entablature
    box(bm, Vector((0, -12.0, 15.5)), (21.0, 7.0, 0.8), 0)
    for sx in (-1, 1):              # small domes on the portico's corners
        cyl(bm, (sx * 8.8, -13.5, 15.9), 1.7, 1.7, 2.0, 12, 0)
        dome(bm, (sx * 8.8, -13.5, 17.9), 2.0, 2.4, 12, 0)
        cyl(bm, (sx * 8.8, -13.5, 20.3), 0.2, 0.04, 1.0, 6, 3)
    box(bm, Vector((0, -6.0, 15.5)), (14, 10, 2.6), 0)          # tiers under the great dome
    cyl(bm, (0, -6.0, 18.1), 6.2, 6.2, 3.6, 20, 0)
    for k in range(20):
        a = 2 * math.pi * k / 20
        box(bm, Vector((math.sin(a) * 6.22, -6.0 - math.cos(a) * 6.22, 19.9)), (0.7, 0.2, 2.2), 2, a)
    cyl(bm, (0, -6.0, 21.7), 6.6, 6.6, 0.5, 20, 1)
    dome(bm, (0, -6.0, 22.2), 6.4, 6.8, 20, 0, 5)                # the great dome
    cyl(bm, (0, -6.0, 29.0), 0.9, 0.5, 1.2, 8, 3)
    cyl(bm, (0, -6.0, 30.2), 0.45, 0.05, 1.8, 8, 3)              # gold finial


# ---------------------------------------------------------------- picnic mats
def mat_image(name, seed):
    """A patchwork cotton mat: coloured squares on a cream cloth, like the ones on the lawns."""
    S = 256
    lr = np.random.default_rng(seed)
    rgb = np.ones((S, S, 3), np.float32) * np.array((0.93, 0.89, 0.8), np.float32)
    pal = np.array([(0.85, 0.35, 0.55), (0.3, 0.45, 0.85), (0.95, 0.6, 0.2), (0.45, 0.25, 0.65),
                    (0.3, 0.6, 0.45), (0.9, 0.8, 0.35), (0.8, 0.25, 0.2)], np.float32)
    n = 6
    cell = S // n
    for i in range(n):
        for j in range(n):
            if lr.random() < 0.18:
                continue
            c = pal[lr.integers(len(pal))]
            m = cell // 7
            rgb[i * cell + m:(i + 1) * cell - m, j * cell + m:(j + 1) * cell - m] = c * lr.uniform(0.85, 1.05)
    rgb[:6] = rgb[-6:] = rgb[:, :6] = rgb[:, -6:] = (0.75, 0.3, 0.3)
    return P.save_image(name, rgb)


def build_mat(bm, lr):
    uv = bm.loops.layers.uv.new("UVMap")
    w, d = 2.6, 1.9
    vs = [bm.verts.new(c) for c in ((-w / 2, -d / 2, 0.02), (w / 2, -d / 2, 0.02), (w / 2, d / 2, 0.02), (-w / 2, d / 2, 0.02))]
    f = bm.faces.new(vs)
    for loop, st in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop[uv].uv = st
    f.material_index = 0
    for k, (x, y) in enumerate(((-0.75, 0.62), (0.55, 0.7))):   # two bolster cushions
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((x, y, 0.1)) @ Matrix.Rotation(lr.uniform(-0.3, 0.3), 4, "Z")
                                  @ Matrix.Diagonal((0.75, 0.32, 0.16, 1)))
        _faces_mat(r, 1 + k)
    for z, r in ((0.02, 0.13), (0.16, 0.13), (0.3, 0.12)):     # a steel tiffin
        cyl(bm, (0.7, -0.35, z), r, r, 0.13, 10, 3)
    cyl(bm, (0.7, -0.35, 0.43), 0.02, 0.02, 0.1, 4, 3)
    for x in (-0.2, -0.05):                                     # two kulhads
        cyl(bm, (x, -0.45, 0.02), 0.045, 0.06, 0.1, 8, 4)


# ---------------------------------------------------------------- pink trumpet trees
def pink_leaf_material(leaf_img):
    px = P.image_pixels(leaf_img)
    lum = px[..., :3].mean(-1, keepdims=True)
    lr = np.random.default_rng(4)
    spot = lr.random(px.shape[:2])[..., None]
    pink = np.where(spot > 0.7, np.array((1.0, 0.62, 0.85), np.float32), np.array((0.93, 0.36, 0.66), np.float32))
    rgb = np.clip(pink * (0.55 + 0.9 * lum), 0, 1)
    img = P.save_image("T_Leaf_Pink", rgb, px[..., 3])
    return P.principled("MI_Leaves_Pink", image=img, alpha_clip=True, rough=0.85, cull=False)


def petal_card():
    """Fallen petals: a soft round scatter of pink flecks (alpha-tested, flat on the lawn)."""
    S = 256
    lr = np.random.default_rng(9)
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    r = np.hypot(xx - S / 2, yy - S / 2) / (S / 2)
    for _ in range(900):
        cx, cy = lr.normal(S / 2, S * 0.2, 2)
        rr = lr.uniform(1.6, 3.4)
        m = (xx - cx) ** 2 + (yy - cy) ** 2 < rr * rr
        rgb[m] = (0.95, lr.uniform(0.35, 0.6), lr.uniform(0.6, 0.8))
        a[m] = 1
    a *= r < 1
    return P.save_image("T_Petals", rgb, a)


def build_petals(bm, w=7.0):
    uv = bm.loops.layers.uv.new("UVMap")
    vs = [bm.verts.new(c) for c in ((-w / 2, -w / 2, 0.025), (w / 2, -w / 2, 0.025), (w / 2, w / 2, 0.025), (-w / 2, w / 2, 0.025))]
    f = bm.faces.new(vs)
    for loop, st in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop[uv].uv = st


def templates(bark, leaves_img, trees_src):
    """Everything the park script needs: library, soudha, mat variants, pink trees, petals."""
    red = P.principled("MI_Library_Red", (0.5, 0.075, 0.05), rough=0.8)
    trim = P.principled("MI_Trim_White", (0.86, 0.84, 0.78), rough=0.7)
    dark = P.principled("MI_Window_Dark", (0.05, 0.11, 0.12), rough=0.25, metal=0.2)
    tile = P.principled("MI_Roof_Tile", (0.3, 0.13, 0.08), rough=0.85)
    cream = P.principled("MI_Soudha_Cream", (0.74, 0.64, 0.46), rough=0.85)
    shade = P.principled("MI_Soudha_Shade", (0.56, 0.47, 0.34), rough=0.9)
    gold = P.principled("MI_Finial_Gold", (0.85, 0.62, 0.22), rough=0.35, metal=0.9)
    lib = P.mesh_template("Library", build_library, [red, trim, dark, tile])
    sou = P.mesh_template("VidhanaSoudha", build_soudha, [cream, shade, dark, gold])
    steel = P.principled("MI_Steel", (0.72, 0.74, 0.76), rough=0.25, metal=0.9)
    clay = P.principled("MI_Kulhad", (0.55, 0.27, 0.15), rough=0.9)
    cushions = [P.principled("MI_Cushion_%d" % k, c, rough=0.9) for k, c in enumerate(((0.22, 0.4, 0.3), (0.88, 0.7, 0.25), (0.75, 0.3, 0.45)))]
    mats = []
    for k in range(3):
        cloth = P.principled("MI_PicnicMat_%d" % k, image=mat_image("T_PicnicMat_%d" % k, 20 + k), rough=0.95, cull=False)
        lr = random.Random(30 + k)
        mats.append(P.mesh_template("PicnicMat_%d" % k, lambda bm, lr=lr: build_mat(bm, lr),
                                    [cloth, cushions[k % 3], cushions[(k + 1) % 3], steel, clay]))
    pink_leaves = pink_leaf_material(leaves_img)
    pinks = []
    for t in trees_src:
        me = t.data.copy()
        me.name = t.name + "_Pink"
        for i, m in enumerate(me.materials):
            if m and m.name.startswith("MI_Leaves"):
                me.materials[i] = pink_leaves
        import bpy
        pinks.append(bpy.data.objects.new(t.name + "_Pink", me))
    petals = P.mesh_template("Petals", build_petals, [P.principled("MI_Petals", image=petal_card(), alpha_clip=True, rough=0.9, cull=False)])
    petals.data.normals_split_custom_set_from_vertices([(0, 0, 1)] * len(petals.data.vertices))
    return {"library": lib, "soudha": sou, "mats": mats, "pinks": pinks, "petals": petals}
