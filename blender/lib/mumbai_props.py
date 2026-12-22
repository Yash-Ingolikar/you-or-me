"""Build 19: Mumbai's black-and-yellow autos and a film-city street shoot, all our own primitive models.
Every builder works in local game coordinates (x east, z south, y up) through places.G, with its front
facing north (-z); place it with rot = face(dx, dz) to turn its front toward (dx, dz)."""
import math

import bmesh
from mathutils import Matrix, Vector

import places as P
from places import G


def face(dx, dz):
    """The rot for P.place that turns a builder's front (north, -z) toward the direction (dx, dz)."""
    return math.atan2(-dx, -dz)


def box(bm, center, size, mat=0, rot=None):
    m = Matrix.Translation(center)
    if rot is not None:  # (axis, angle) in Blender axes
        m = m @ Matrix.Rotation(rot[1], 4, rot[0])
    m = m @ Matrix.Diagonal((*size, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = mat


def cyl(bm, base, r1, r2, h, segs=8, mat=0, axis=None):
    """A cylinder standing on `base`; axis="x" or "y" lays it on its side (a wheel)."""
    m = Matrix.Translation(Vector(base))
    if axis == "x":
        m = m @ Matrix.Rotation(math.pi / 2, 4, "Y")
    elif axis == "y":
        m = m @ Matrix.Rotation(math.pi / 2, 4, "X")
    else:
        m = m @ Matrix.Translation((0, 0, h / 2))
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


# ------------------------------------------------------------------ the auto-rickshaw
# Mumbai's three-wheelers: a black body and a sunny yellow canvas hood, one wheel in front, two behind.
# Materials: 0 black body, 1 yellow hood, 2 tyres, 3 steel, 4 headlamp glow, 5 seat, 6 glass.
def build_auto(bm):
    L, W = 2.6, 1.3                       # length (along z) and width
    zf, zb = -L / 2, L / 2                # front (north) and back
    box(bm, G(0, 0.25, 0.42), (W, 1.7, 0.16), 0)                           # floor pan
    box(bm, G(0, 0.62, 0.78), (W, 1.05, 0.62), 0)                          # rear tub under the seat
    box(bm, G(0, 0.75, 1.05), (W - 0.12, 0.62, 0.14), 5)                   # passenger seat
    box(bm, G(0, 1.02, 1.32), (W - 0.12, 0.12, 0.5), 5)                    # seat back
    box(bm, G(0, -0.6, 0.62), (0.7, 0.55, 0.5), 0)                         # driver's footwell
    box(bm, G(0, zf + 0.22, 0.75), (0.62, 0.22, 0.9), 0)                   # the nose (front cowl)
    box(bm, G(0, zf + 0.12, 0.62), (0.18, 0.06, 0.12), 4)                  # headlamp
    box(bm, G(0, -0.32, 0.95), (0.42, 0.28, 0.1), 5)                       # driver's seat
    box(bm, G(0, zf + 0.42, 1.3), (0.62, 0.05, 0.12), 3)                   # handlebar
    box(bm, G(0, zf + 0.28, 1.55), (W - 0.16, 0.04, 0.62), 6)              # windscreen
    for sx in (-1, 1):                                                      # hood posts
        box(bm, G(sx * (W / 2 - 0.05), zf + 0.3, 1.32), (0.05, 0.05, 1.3), 3)
        box(bm, G(sx * (W / 2 - 0.05), zb - 0.08, 1.4), (0.05, 0.05, 1.1), 3)
    box(bm, G(0, 0.1, 1.98), (W + 0.04, L - 0.55, 0.1), 1)                 # the yellow hood: roof
    box(bm, G(0, zb - 0.06, 1.55), (W + 0.02, 0.08, 0.85), 1)              # its back flap
    for sx in (-1, 1):
        box(bm, G(sx * (W / 2 + 0.01), 0.75, 1.72), (0.04, 0.95, 0.42), 1)  # side curtains, rolled half up
        box(bm, G(sx * (W / 2 + 0.01), 0.62, 0.72), (0.03, 1.0, 0.08), 1)   # the yellow stripe on the black body
    box(bm, G(0, zf - 0.005, 1.92), (W - 0.2, 0.06, 0.16), 1)              # hood lip over the windscreen
    cyl(bm, G(0, zf + 0.3, 0.26), 0.26, 0.26, 0.16, 12, 2, axis="x")       # front wheel
    cyl(bm, G(0, zf + 0.3, 0.26), 0.1, 0.1, 0.18, 8, 3, axis="x")
    for sx in (-1, 1):
        cyl(bm, G(sx * (W / 2 - 0.08), zb - 0.42, 0.26), 0.26, 0.26, 0.18, 12, 2, axis="x")
        cyl(bm, G(sx * (W / 2 - 0.08), zb - 0.42, 0.26), 0.1, 0.1, 0.2, 8, 3, axis="x")
    box(bm, G(0, zb + 0.01, 0.62), (0.4, 0.03, 0.14), 3)                   # number plate


def auto_materials():
    return [P.principled("MI_Auto_Black", (0.025, 0.025, 0.03), rough=0.35, metal=0.3),
            P.principled("MI_Auto_Yellow", (0.98, 0.76, 0.04), rough=0.55, cull=False),
            P.principled("MI_Auto_Tyre", (0.04, 0.04, 0.045), rough=0.9),
            P.principled("MI_Auto_Steel", (0.7, 0.7, 0.72), rough=0.3, metal=0.9),
            P.principled("MI_Auto_Head_Lamp_Glow", (1.0, 0.95, 0.8), rough=0.3, emission=(1.0, 0.9, 0.7), strength=1.0),
            P.principled("MI_Auto_Seat", (0.12, 0.08, 0.06), rough=0.8),
            P.principled("MI_Auto_Glass", (0.3, 0.38, 0.42), rough=0.1, metal=0.5)]


# ------------------------------------------------------------------ film city: a street shoot
# 0 set wall, 1 trim, 2 windows, 3 wood, 4 black metal, 5 light glow, 6 red canvas, 7 silver, 8 door
def build_facade(bm):
    """A painted 'old Bombay' chawl front, 9 m wide and 6.5 m tall, propped up by scaffolding at the back."""
    w, h = 9.0, 6.5
    box(bm, G(0, 0, h / 2), (w, 0.22, h), 0)
    box(bm, G(0, -0.16, h - 0.2), (w + 0.3, 0.32, 0.4), 1)                  # cornice
    box(bm, G(0, -0.13, 2.25), (w, 0.08, 0.18), 1)                          # floor band
    box(bm, G(0, -0.14, 0.15), (w, 0.1, 0.3), 1)                            # plinth
    for k in range(4):
        x = -3.3 + k * 2.2
        box(bm, G(x, -0.12, 4.0), (1.0, 0.04, 1.4), 2)                      # upper windows
        box(bm, G(x, -0.16, 4.75), (1.2, 0.12, 0.1), 1)
        box(bm, G(x, -0.45, 3.2), (1.5, 0.7, 0.08), 1)                      # balcony
        for j in range(6):
            box(bm, G(x - 0.7 + j * 0.28, -0.78, 3.45), (0.03, 0.03, 0.5), 4)
        box(bm, G(x, -0.78, 3.72), (1.5, 0.04, 0.04), 4)
        if k in (0, 3):
            box(bm, G(x, -0.12, 1.2), (0.9, 0.04, 1.2), 2)                  # ground floor windows
    box(bm, G(0, -0.13, 1.1), (1.3, 0.05, 2.2), 8)                          # the door, painted shut
    for x in (-4.2, -1.4, 1.4, 4.2):                                         # scaffolding behind
        box(bm, G(x, 1.3, h / 2), (0.12, 0.12, h), 3)
        box(bm, G(x, 0.65, 3.0), (0.08, 1.3, 0.08), 3)
        box(bm, G(x, 0.65, 5.6), (0.08, 1.3, 0.08), 3)
        box(bm, G(x, 0.75, 2.9), (0.08, 0.08, 3.3), 3, rot=("X", 0.42))     # brace
    for y in (1.5, 4.0):
        box(bm, G(0, 1.3, y), (w - 0.4, 0.08, 0.08), 3)
    for x in (-4.0, 4.0):                                                    # sandbags on the feet
        box(bm, G(x, 1.4, 0.15), (0.6, 0.4, 0.3), 6)


def build_studio_light(bm):
    """A tungsten lamp on a stand: three legs, a pole, a black head with barn doors, a warm glowing face."""
    for k in range(3):  # rubber feet
        a = k * 2 * math.pi / 3
        box(bm, G(math.sin(a) * 0.5, math.cos(a) * 0.5, 0.02), (0.06, 0.06, 0.04), 4)
    for k in range(3):
        a = k * 2 * math.pi / 3
        dx, dz = math.sin(a), math.cos(a)
        m = Matrix.Translation(G(dx * 0.25, dz * 0.25, 0.4)) @ Matrix.Rotation(math.atan2(dx, dz), 4, "Z") @ Matrix.Rotation(0.55, 4, "X")
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((0.035, 0.035, 0.9, 1)))
        for f in {f for v in r["verts"] for f in v.link_faces}:
            f.material_index = 4
    cyl(bm, G(0, 0, 0.7), 0.03, 0.03, 1.7, 6, 7)
    box(bm, G(0, 0, 2.45), (0.55, 0.5, 0.45), 4)                             # the head
    box(bm, G(0, -0.26, 2.45), (0.44, 0.03, 0.36), 5)                        # the glowing face
    for sx in (-1, 1):
        box(bm, G(sx * 0.36, -0.36, 2.45), (0.03, 0.28, 0.42), 4, rot=("Z", sx * 0.5))  # barn doors
    box(bm, G(0, -0.36, 2.72), (0.5, 0.28, 0.03), 4, rot=("X", -0.45))
    box(bm, G(0, 0.12, 2.12), (0.1, 0.1, 0.25), 4)                           # yoke


def build_camera(bm):
    """A film camera on a tripod on a dolly: two film reels on top, a long lens, a hood, a seat for the operator."""
    for dz in (-0.45, 0.45):                                                  # the dolly rides two rails, side to side
        box(bm, G(0, dz, 0.04), (6.0, 0.06, 0.06), 7)
    for k in range(10):
        box(bm, G(-2.7 + k * 0.6, 0, 0.02), (0.12, 1.2, 0.04), 3)             # sleepers
    box(bm, G(0, 0, 0.2), (1.1, 1.2, 0.2), 4)                                 # the dolly
    for dx in (-0.45, 0.45):
        for dz in (-0.45, 0.45):
            cyl(bm, G(dx, dz, 0.1), 0.09, 0.09, 0.08, 8, 7, axis="x")
    cyl(bm, G(0, 0, 0.3), 0.08, 0.06, 0.9, 8, 7)                              # column
    box(bm, G(0, 0, 1.3), (0.34, 0.6, 0.36), 4)                               # body
    cyl(bm, G(0, -0.32, 1.32), 0.1, 0.1, 0.45, 12, 4, axis="y")               # lens
    box(bm, G(0, -0.6, 1.32), (0.32, 0.06, 0.28), 4)                          # matte box
    for dz in (-0.12, 0.2):
        cyl(bm, G(0, dz, 1.66), 0.2, 0.2, 0.08, 14, 4, axis="x")              # film reels
    box(bm, G(0.25, 0.3, 1.3), (0.12, 0.25, 0.18), 7)                         # viewfinder
    box(bm, G(0.55, 0.35, 0.65), (0.35, 0.35, 0.08), 6)                       # operator's seat
    cyl(bm, G(0.55, 0.35, 0.3), 0.03, 0.03, 0.35, 6, 7)


def build_crew(bm):
    """A director's chair, a clapperboard on it, a silver reflector and a boom mic on a stand."""
    for dx in (-0.25, 0.25):                                                  # chair: crossed legs and a red seat
        box(bm, G(dx, 0, 0.35), (0.04, 0.6, 0.04), 3, rot=("X", 0.75))
        box(bm, G(dx, 0, 0.35), (0.04, 0.6, 0.04), 3, rot=("X", -0.75))
        box(bm, G(dx, 0.22, 0.85), (0.04, 0.04, 0.8), 3)
        box(bm, G(dx, 0.0, 0.72), (0.04, 0.5, 0.04), 3)
    box(bm, G(0, 0, 0.66), (0.5, 0.45, 0.03), 6)
    box(bm, G(0, 0.22, 1.05), (0.5, 0.03, 0.26), 6)
    box(bm, G(0, -0.05, 0.71), (0.26, 0.2, 0.02), 4)                          # clapperboard
    for k in range(4):
        box(bm, G(-0.09 + k * 0.06, -0.05, 0.725), (0.025, 0.2, 0.01), 1)
    cyl(bm, G(1.6, 0.4, 0.0), 0.03, 0.03, 1.2, 6, 4)                          # reflector on a stand
    cyl(bm, G(1.6, 0.4, 1.55), 0.55, 0.55, 0.03, 18, 7, axis="y")
    cyl(bm, G(-1.4, 0.6, 0.0), 0.03, 0.03, 2.0, 6, 4)                         # boom mic
    box(bm, G(-1.1, 0.0, 2.05), (0.04, 1.6, 0.04), 4, rot=("X", 0.25))
    cyl(bm, G(-1.1, -0.85, 1.8), 0.07, 0.07, 0.4, 8, 6, axis="y")
    for k in range(3):                                                        # cable reel and road cases
        box(bm, G(1.0 + k * 0.55, -0.8, 0.22), (0.5, 0.4, 0.44), 4)
        box(bm, G(1.0 + k * 0.55, -0.8, 0.45), (0.52, 0.42, 0.03), 7)


def film_materials():
    return [P.principled("MI_Set_Wall", (0.5, 0.7, 0.74), rough=0.9),
            P.principled("MI_Set_Trim", (0.94, 0.92, 0.86), rough=0.8),
            P.principled("MI_Set_Window", (0.12, 0.16, 0.2), rough=0.4),
            P.principled("MI_Set_Wood", (0.45, 0.3, 0.16), rough=0.9),
            P.principled("MI_Set_Black", (0.03, 0.03, 0.035), rough=0.5, metal=0.5),
            P.principled("MI_Studio_Lamp_Glow", (1.0, 0.92, 0.75), rough=0.3, emission=(1.0, 0.85, 0.6), strength=1.0),
            P.principled("MI_Set_Red", (0.72, 0.08, 0.06), rough=0.8, cull=False),
            P.principled("MI_Set_Silver", (0.8, 0.82, 0.85), rough=0.2, metal=0.9),
            P.principled("MI_Set_Door", (0.4, 0.15, 0.08), rough=0.8)]
