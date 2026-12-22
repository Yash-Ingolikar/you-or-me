"""Build 19: a snowy trek camp for Manali in the mood of a Himalayan trek film night (our own models only):
dome tents with rain flies and guy lines, a stone-ring bonfire with log benches, a guitar leaning on a log,
backpacks and trekking poles, a kettle on the fire, a wooden trail sign. Local coordinates through places.G;
fronts face north (-z) like mumbai_props."""
import math

import bmesh
from mathutils import Matrix, Vector

from places import G
from mumbai_props import box, cyl  # same little helpers


def _paint(res, mat):
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def dome(bm, center, rx, rz, h, mat, segs=12, rings=5):
    """Half an ellipsoid sitting on the ground (a dome tent's shell)."""
    m = Matrix.Translation(center) @ Matrix.Diagonal((rx, rz, h, 1))
    res = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings * 2, radius=1.0, matrix=m)
    low = [v for v in res["verts"] if v.co.z < center.z - 0.01]
    bmesh.ops.delete(bm, geom=low, context="VERTS")
    _paint({"verts": [v for v in res["verts"] if v.is_valid]}, mat)


# 0 tent body, 1 rain fly, 2 dark door, 3 rope/pole grey
def build_dome_tent(bm):
    dome(bm, G(0, 0, 0), 1.35, 1.1, 1.15, 0)
    box(bm, G(0, -1.02, 0.45), (0.75, 0.14, 0.85), 2)                     # the door, unzipped
    box(bm, G(0, -1.12, 0.95), (0.95, 0.12, 0.14), 1)                     # porch flap over it
    for a in (-0.5, 0.5):                                                  # the crossing poles over the top
        m = Matrix.Translation(G(0, 0, 1.12)) @ Matrix.Rotation(a, 4, "Z")
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((2.5, 0.06, 0.06, 1)))
        _paint(r, 1)
    for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):                    # guy lines to pegs in the snow
        a = Vector((sx * 0.95, -sz * 0.8, 0.85))
        b = Vector((sx * 1.9, -sz * 1.6, 0.0))
        mid = (a + b) / 2
        d = b - a
        m = Matrix.Translation(mid) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((0.02, 0.02, d.length, 1)))
        _paint(r, 3)


# 0 stone, 1 log, 2 flame glow, 3 ember glow, 4 metal, 5 guitar wood, 6 guitar dark, 7 pack red, 8 pack blue, 9 snow
def build_bonfire(bm):
    for k in range(10):                                                    # the stone ring
        a = k * 2 * math.pi / 10
        r = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.22,
                                       matrix=Matrix.Translation(G(math.sin(a) * 0.85, math.cos(a) * 0.85, 0.1)) @ Matrix.Diagonal((1.2, 1.0, 0.7, 1)))
        _paint(r, 0)
    for a in (0.0, 1.05, 2.1):                                             # logs in a tepee, embers under them
        m = Matrix.Translation(G(0, 0, 0.3)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(0.5, 4, "X")
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.08, radius2=0.06, depth=1.1, matrix=m)
        _paint(r, 1)
    cyl(bm, G(0, 0, 0.02), 0.55, 0.5, 0.08, 10, 3)
    cyl(bm, G(0, 0, 0.1), 0.42, 0.05, 1.05, 7, 2)                          # the flames
    cyl(bm, G(0.12, 0.08, 0.1), 0.25, 0.02, 0.75, 6, 2)
    cyl(bm, G(-0.14, -0.06, 0.1), 0.22, 0.02, 0.62, 6, 2)
    for sx in (-1, 1):                                                     # the kettle stand and kettle
        box(bm, G(sx * 0.62, 0.0, 0.45), (0.04, 0.04, 0.9), 4)
    box(bm, G(0, 0, 0.9), (1.3, 0.04, 0.04), 4)
    cyl(bm, G(0.35, 0, 0.62), 0.13, 0.1, 0.2, 10, 4)
    for k in range(3):                                                     # log benches round the fire
        a = math.radians(-30 + k * 120)
        m = Matrix.Translation(G(math.sin(a) * 2.2, math.cos(a) * 2.2, 0.22)) @ Matrix.Rotation(-a, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.22, radius2=0.22, depth=1.9, matrix=m)
        _paint(r, 1)
    # a guitar leaning on the first log, neck up
    gx, gz = math.sin(math.radians(-30)) * 1.85, math.cos(math.radians(-30)) * 1.85
    tilt = Matrix.Rotation(-0.45, 4, "X")
    for dz, rr in ((0.0, 0.2), (0.27, 0.15)):
        m = Matrix.Translation(G(gx, gz, 0.28)) @ tilt @ Matrix.Translation((0, 0, dz)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=rr, radius2=rr, depth=0.1, matrix=m)
        _paint(r, 5)
    m = Matrix.Translation(G(gx, gz, 0.28)) @ tilt @ Matrix.Translation((0, 0, 0.62))
    _paint(bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((0.06, 0.04, 0.62, 1))), 6)
    # two backpacks and crossed trekking poles by the other logs
    for k, (a, mat) in enumerate(((90, 7), (210, 8))):
        x, z = math.sin(math.radians(a)) * 3.0, math.cos(math.radians(a)) * 3.0
        box(bm, G(x, z, 0.35), (0.42, 0.28, 0.7), mat)
        box(bm, G(x, z, 0.75), (0.4, 0.26, 0.12), mat)
        cyl(bm, G(x, z - 0.17, 0.25), 0.08, 0.08, 0.36, 8, 6, axis="x")   # a rolled mat strapped on
    for s in (-1, 1):
        m = Matrix.Translation(G(-2.9, -1.0, 0.6)) @ Matrix.Rotation(s * 0.3, 4, "Y")
        _paint(bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((0.025, 0.025, 1.25, 1))), 4)
    for k in range(5):                                                     # trampled snow round the fire
        a = k * 2 * math.pi / 5
        r = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.5,
                                       matrix=Matrix.Translation(G(math.sin(a) * 3.6, math.cos(a) * 3.6, -0.18)) @ Matrix.Diagonal((1.6, 1.0, 0.35, 1)))
        _paint(r, 9)


# 0 wood, 1 sign board, 2 carved letters (dark)
def build_signpost(bm):
    box(bm, G(0, 0, 1.1), (0.14, 0.14, 2.2), 0)
    box(bm, G(0.45, 0, 1.75), (1.2, 0.08, 0.34), 1, rot=("Z", 0.08))
    box(bm, G(-0.4, 0.02, 1.25), (1.0, 0.08, 0.3), 1, rot=("Z", -0.12))
    box(bm, G(0, 0, 2.25), (0.22, 0.22, 0.08), 0)
