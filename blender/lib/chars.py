"""Garment recipes shared by the character scripts, sized from each body's own skeleton."""
import math
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import garments as g

UP, DOWN, LEFT, RIGHT = Vector((0, 0, 1)), Vector((0, 0, -1)), Vector((1, 0, 0)), Vector((-1, 0, 0))


class Marks:
    def __init__(self, arm):
        b = arm.data.bones
        h = lambda n: b[n].head_local
        self.waist = h("spine_01").z - 0.005
        self.hip = h("pelvis").z
        self.neck = h("neck_01").z - 0.015
        self.head = h("Head").z
        self.shoulder_x = h("upperarm_l").x
        self.elbow_x = h("lowerarm_l").x
        self.wrist_x = h("hand_l").x - 0.015
        self.knee = h("calf_l").z
        self.ankle = h("foot_l").z + 0.03
        self.arm_z = h("upperarm_l").z


NECK_HALF = 0.1  # the neckline cut only applies this close to the centre line; shoulders stay covered


def torso_arms(m, co, sleeve_x, bottom, top):
    return bottom < co.z < m.head - 0.03 and abs(co.x) < sleeve_x and (co.z < top or abs(co.x) > NECK_HALF)


def torso_arms_covered(m, co, sleeve_x, bottom, top, inset=0.018):
    """Skin under a top, a little in from its hems (safe to delete)."""
    return torso_arms(m, co, sleeve_x - inset, bottom + inset, top - inset) and not (
        abs(co.x) < NECK_HALF + inset and co.z > top - inset)


def legs(m, co, top, bottom):
    return bottom < co.z < top and abs(co.x) < 0.35


def cuts_torso(m, sleeve_x, bottom, top):
    return [(Vector((0, 0, bottom)), UP), (Vector((0, 0, top)), UP),
            (Vector((sleeve_x, 0, 0)), LEFT), (Vector((-sleeve_x, 0, 0)), LEFT)]


def top(body, m, name, mat, sleeve_x, bottom=None, top_z=None, offset=0.01, drop=None, smooth=0, extra_cuts=()):
    bottom = m.waist - 0.06 if bottom is None else bottom
    top_z = m.neck if top_z is None else top_z
    ob = g.shell(body, name, lambda c: torso_arms(m, c, sleeve_x, bottom, top_z), offset, mat,
                 cuts=cuts_torso(m, sleeve_x, bottom, top_z) + list(extra_cuts), drop=drop, smooth_iter=smooth)
    g.smooth(ob)
    return ob


def pants(body, m, name, mat, top_z=None, bottom=None, offset=0.009, smooth=0):
    top_z = m.waist if top_z is None else top_z
    bottom = m.ankle if bottom is None else bottom
    ob = g.shell(body, name, lambda c: legs(m, c, top_z, bottom), offset, mat,
                 cuts=[(Vector((0, 0, top_z)), UP), (Vector((0, 0, bottom)), UP)], smooth_iter=smooth)
    g.smooth(ob)
    return ob


def shoes(body, m, name, mat, height=None, offset=0.02, sole=None):
    """Sneakers: the foot surface pushed out and smoothed so the toes disappear, with a sole."""
    hz = (m.ankle + 0.01) if height is None else height
    ob = g.shell(body, name, lambda c: c.z < hz and abs(c.x) < 0.35, offset, mat,
                 cuts=[(Vector((0, 0, hz)), UP)], smooth_iter=30)
    for v in ob.data.vertices:  # flat bottom
        if v.co.z < 0.01:
            v.co.z = -0.004
    if sole is not None:
        g.split_material(ob, sole, lambda p: p.z < 0.026)
    g.smooth(ob)
    return ob


def hide_clothed(body, regions):
    """regions: functions co -> bool for skin that is covered (shrunk a little from the hems)."""
    g.hide_under(body, lambda co: any(r(co) for r in regions))


def sneakers(body, arm, name, mat, sole=None, clearance=0.012, stations=12, ring=14):
    """Clean sneaker shells lofted along each foot (heel to toe), sized from the foot itself."""
    import bmesh, bpy
    out = []
    for side in ("l", "r"):
        b = arm.data.bones
        fh, bt = b[f"foot_{side}"].head_local, b[f"ball_{side}"].tail_local
        heel_y, toe_y, cx0 = fh.y + 0.045, bt.y - 0.02, fh.x
        foot_vs = [v.co for v in body.data.vertices if v.co.z < fh.z + 0.05 and abs(v.co.x - cx0) < 0.09]
        bm = bmesh.new()
        loops = []
        for i in range(stations):
            t = i / (stations - 1)
            y = heel_y + (toe_y - heel_y) * t
            near = [p for p in foot_vs if abs(p.y - y) < 0.02] or foot_vs
            xs = [p.x for p in near]
            cx = (max(xs) + min(xs)) / 2
            hw = (max(xs) - min(xs)) / 2 + clearance
            top = min(max(p.z for p in near) + clearance, fh.z + 0.03)
            taper = math.sin(math.pi * min(1.0, max(0.0, t)) ** 0.9)  # round heel and toe
            hw *= 0.55 + 0.45 * math.sqrt(max(0.0, math.sin(math.pi * min(t * 1.15 + 0.05, 1.0))))
            top = -0.004 + (top + 0.004) * (0.55 + 0.45 * taper ** 0.5) if t > 0.6 else top
            loop = []
            for k in range(ring):
                a = 2 * math.pi * k / ring
                sx, sz = math.cos(a), math.sin(a)
                x = cx + hw * (abs(sx) ** 0.6) * (1 if sx >= 0 else -1)
                z = (top - 0.004) / 2 - 0.004 + (top + 0.004) / 2 * (abs(sz) ** 0.7) * (1 if sz >= 0 else -1)
                z = max(-0.004, z)
                loop.append(bm.verts.new((x, y, z)))
            loops.append(loop)
        for la, lb in zip(loops, loops[1:]):
            for k in range(ring):
                bm.faces.new((la[k], la[(k + 1) % ring], lb[(k + 1) % ring], lb[k]))
        bm.faces.new(loops[0][::-1])
        bm.faces.new(loops[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True, smooth=1.0)
        me = bpy.data.meshes.new(f"{name}_{side}")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(f"{name}_{side}", me)
        g._link_like(body, ob)
        g._set_material(ob, mat)
        g.transfer_weights(ob, body, only=[f"foot_{side}", f"ball_{side}", f"calf_{side}"])
        if sole is not None:
            g.split_material(ob, sole, lambda p: p.z < 0.02)
        g.smooth(ob)
        out.append(ob)
    return out


def beanie(body, hair, eyes, m, name, mat, fold_mat):
    """A knit beanie over the hair: a dome lofted from the head's and the hair's own cross-sections,
    from the crown down to just above the eyebrows, with a folded band at the bottom."""
    pts = [v.co for ob in (body, hair) for v in ob.data.vertices if v.co.z > m.head]
    top = max(p.z for p in pts)
    brow = max(v.co.z for v in eyes.data.vertices) + 0.035

    def sec(z):
        near = [p for p in pts if abs(p.z - z) < 0.012]
        ys = [p.y for p in near]
        return (max(ys) + min(ys)) / 2, max(abs(p.x) for p in near), (max(ys) - min(ys)) / 2

    rings = [(0, sec(top - 0.012)[0], top + 0.03, 0.025, 0.025)]
    n = 6
    for k in range(n):
        z = top - 0.02 - (top - 0.02 - brow) * k / (n - 1)
        cy, rx, ry = sec(z)
        lift = 0.018 + 0.006 * (1 - k / (n - 1))
        rings.append((0, cy, z, rx + lift, ry + lift))
    dome = g.ring_mesh(body, name, rings, mat, segs=28)
    g.smooth(dome)
    cy, rx, ry = rings[-1][1], rings[-1][3], rings[-1][4]
    band = [(0, cy, brow + 0.045 - k * 0.022, rx + 0.012, ry + 0.012) for k in range(3)]
    fold = g.ring_mesh(body, name + "Fold", band, fold_mat, segs=28)
    g.smooth(fold)
    return [dome, fold]
