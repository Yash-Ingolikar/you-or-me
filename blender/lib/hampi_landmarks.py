"""Build 19: Hampi's landmarks, as our own simplified models: a stone chariot on a carved plinth (big
stone wheels, a small shrine with a stepped tower, two stone elephants in front, steps between them),
and a tall temple gateway tower in the Virupaksha manner (a granite base with the gateway, then
tapering tiers with niches and cornices, a barrel roof with horned ends and gold finials).
Local coordinates through places.G; fronts face north (-z) like mumbai_props: place with face()."""
import math

import bmesh
from mathutils import Matrix

from places import G
from mumbai_props import box, cyl


def _paint(res, mat):
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def wheel(bm, x, z, y, r, t, mat, dark):
    """A stone wheel on its side, turning about the x axis: a rim, rings of carving, spokes and a hub."""
    cyl(bm, G(x, z, y), r, r, t, 24, mat, axis="x")
    cyl(bm, G(x + (t / 2 + 0.01) * (1 if x > 0 else -1), z, y), r * 0.82, r * 0.82, 0.04, 24, dark, axis="x")
    cyl(bm, G(x, z, y), r * 0.7, r * 0.7, t + 0.06, 20, mat, axis="x")
    cyl(bm, G(x, z, y), r * 0.22, r * 0.22, t + 0.3, 12, mat, axis="x")      # the hub and axle
    for k in range(8):
        a = k * math.pi / 8
        box(bm, G(x + (t / 2 + 0.03) * (1 if x > 0 else -1), z, y), (0.05, 2 * r * 0.66, 0.08), mat, rot=("X", a))


def elephant(bm, x, z, mat):
    """A stone elephant facing north, about 1.6 m at the shoulder, on a little pedestal."""
    box(bm, G(x, z, 0.15), (1.0, 2.0, 0.3), mat)
    r = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=7, radius=1.0,
                                  matrix=Matrix.Translation(G(x, z + 0.1, 1.45)) @ Matrix.Diagonal((0.48, 0.85, 0.55, 1)))
    _paint(r, mat)
    for dx in (-0.25, 0.25):
        for dz in (-0.5, 0.6):
            cyl(bm, G(x + dx, z + dz, 0.3), 0.15, 0.17, 0.95, 8, mat)
    r = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=7, radius=1.0,
                                  matrix=Matrix.Translation(G(x, z - 0.8, 1.75)) @ Matrix.Diagonal((0.38, 0.4, 0.42, 1)))
    _paint(r, mat)
    for sx in (-1, 1):  # ears
        box(bm, G(x + sx * 0.36, z - 0.72, 1.72), (0.06, 0.4, 0.55), mat, rot=("Z", sx * 0.35))
    for k in range(4):  # the trunk, curling down
        cyl(bm, G(x, z - 1.08 - k * 0.06, 1.55 - k * 0.34), 0.11 - k * 0.015, 0.1 - k * 0.015, 0.36, 8, mat)


# 0 granite, 1 dark granite (carving shadows), 2 gold
def build_chariot(bm):
    box(bm, G(0, 0, 0.45), (6.2, 8.4, 0.9), 0)                                # the plinth
    for y in (0.25, 0.65):
        box(bm, G(0, 0, y), (6.4, 8.6, 0.12), 1)                              # carved bands
    for k in range(9):                                                         # frieze panels on the long sides
        for sx in (-1, 1):
            box(bm, G(sx * 3.12, -3.6 + k * 0.9, 0.45), (0.06, 0.6, 0.25), 1)
    box(bm, G(0, 0.6, 1.55), (3.2, 4.2, 1.3), 0)                               # chariot base, carved
    for y in (1.05, 1.5, 1.95):
        box(bm, G(0, 0.6, y), (3.35, 4.35, 0.12), 1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box(bm, G(sx * 1.35, 0.6 + sz * 1.85, 3.0), (0.32, 0.32, 1.7), 0)  # corner pillars of the shrine
    box(bm, G(0, 0.6, 2.95), (2.2, 3.2, 1.6), 1)                               # the shrine's dark inner room
    box(bm, G(0, -0.95, 2.9), (0.9, 0.06, 1.3), 1)
    box(bm, G(0, 0.6, 3.95), (3.4, 4.4, 0.3), 0)                               # roof slab with a cornice
    for k, (w, d) in enumerate(((2.9, 3.8), (2.3, 3.0), (1.6, 2.1))):         # the stepped tower
        box(bm, G(0, 0.6, 4.3 + k * 0.5), (w, d, 0.45), 0 if k % 2 == 0 else 1)
    r = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=0.6,
                                  matrix=Matrix.Translation(G(0, 0.6, 5.85)) @ Matrix.Diagonal((1.0, 1.0, 0.7, 1)))
    _paint(r, 0)
    cyl(bm, G(0, 0.6, 6.2), 0.12, 0.05, 0.5, 8, 2)                             # the gold finial
    for sx in (-1, 1):                                                         # the big wheels
        wheel(bm, sx * 1.85, 0.6, 1.5, 1.25, 0.34, 0, 1)
    for x in (-0.9, 0.9):                                                      # two elephants pull it
        elephant(bm, x, -2.8, 0)
    for s in range(4):                                                         # a stone ladder up between them
        box(bm, G(0, -1.7 - s * 0.3, 0.95 - s * 0.24), (0.7, 0.3, 0.12), 1)


# 0 granite base, 1 dark (gateway, niches), 2 stucco, 3 stucco shade bands, 4 gold
def build_gopuram(bm, tiers=9):
    """A temple gateway tower, about 38 m tall: base 15 m wide, 9 m deep."""
    W, D, H0 = 15.0, 9.0, 9.0
    box(bm, G(0, 0, H0 / 2), (W, D, H0), 0)
    box(bm, G(0, -D / 2 - 0.02, 3.4), (3.2, 0.3, 6.8), 1)                      # the gateway
    for x in (-5.8, -3.4, 3.4, 5.8):
        box(bm, G(x, -D / 2 - 0.1, H0 / 2), (0.7, 0.3, H0 - 0.6), 0)            # pilasters
    for y in (3.2, 6.4, H0 - 0.25):
        box(bm, G(0, 0, y), (W + 0.4, D + 0.4, 0.3), 1 if y < 8 else 0)
    th = 3.0
    for k in range(tiers):
        f = k / (tiers - 1)
        w = W - 1.0 - f * (W - 5.2)
        d = D - 0.6 - f * (D - 3.6)
        y = H0 + k * th
        box(bm, G(0, 0, y + th / 2), (w, d, th - 0.35), 2)                     # the storey
        box(bm, G(0, 0, y + th - 0.2), (w + 0.7, d + 0.7, 0.35), 3)            # its cornice
        n = max(2, int(w / 1.7))
        for j in range(n):                                                      # niches and little pillars
            x = -w / 2 + (j + 0.5) * w / n
            box(bm, G(x, -d / 2 - 0.03, y + th / 2 - 0.1), (w / n * 0.45, 0.12, th * 0.5), 1)
            box(bm, G(x + w / n * 0.38, -d / 2 - 0.1, y + th / 2 - 0.1), (0.18, 0.2, th * 0.68), 2)
        for j in range(max(2, int(d / 1.7))):                                   # and on the sides
            m = max(2, int(d / 1.7))
            z = -d / 2 + (j + 0.5) * d / m
            for sx in (-1, 1):
                box(bm, G(sx * (w / 2 + 0.03), z, y + th / 2 - 0.1), (0.12, d / m * 0.45, th * 0.5), 1)
        for sx in (-1, 1):                                                      # corner pavilions on each storey
            box(bm, G(sx * (w / 2 - 0.3), -d / 2 + 0.3, y + th - 0.65), (0.9, 0.9, 0.5), 3)
    ytop = H0 + tiers * th
    cyl(bm, G(0, 0, ytop + 1.2), 1.5, 1.5, 6.2, 14, 2, axis="x")                # the barrel roof
    box(bm, G(0, 0, ytop + 0.4), (6.4, 2.6, 0.8), 3)
    for sx in (-1, 1):                                                          # horned ends
        m = Matrix.Translation(G(sx * 3.5, 0, ytop + 2.0)) @ Matrix.Rotation(sx * 0.7, 4, "Y")
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.6, radius2=0.08, depth=1.8, matrix=m)
        _paint(r, 2)
    for k in range(7):                                                          # the row of gold finials
        x = -2.4 + k * 0.8
        cyl(bm, G(x, 0, ytop + 2.6), 0.14, 0.2, 0.35, 8, 4)
        r = bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=5, radius=0.2, matrix=Matrix.Translation(G(x, 0, ytop + 3.1)))
        _paint(r, 4)
        cyl(bm, G(x, 0, ytop + 3.25), 0.05, 0.01, 0.4, 6, 4)
