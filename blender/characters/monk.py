"""Monk of the Hollow Bell (Hampi): a made-up order that serves the curse. Slate-grey hooded robes,
a teal sash and our own ring-and-bar symbol on the chest, wrapped hands, sandals. Not any real order.
They go up in curse dust. Run: python -I characters/monk.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import NINJA

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Monk_Skin", mult=(0.78, 0.7, 0.62))
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Monk_Eyes", (0.6, 1.0, 0.85), rough=0.3, emission=(0.3, 1.0, 0.7), strength=3.0)
robe_c = g.material("MI_Monk_Robe", (0.24, 0.25, 0.27), rough=0.9)
sash_c = g.material("MI_Monk_Sash", (0.05, 0.42, 0.42), rough=0.6)
sign_c = g.material("MI_Monk_Sign", (0.2, 0.95, 0.75), rough=0.4, emission=(0.1, 0.85, 0.6), strength=1.5)


def skirt(name, z0, z1, flare, mat, segs=28):
    """A robe skirt: a ring from z0 (waist) down to z1, flaring out by `flare` metres."""
    cx, cy, rx, ry = g.body_section(body, z0, band=0.02, pred=lambda co: abs(co.x) < 0.3)
    return g.ring_mesh(body, name, [(cx, cy, z0, rx + 0.03, ry + 0.03), (cx, cy, (z0 + z1) / 2, rx + flare * 0.6, ry + flare * 0.6),
                                    (cx, cy, z1, rx + flare, ry + flare)], mat, segs=segs)

t_bottom, t_top, t_sleeve = m.waist - 0.1, m.neck + 0.01, m.wrist_x - 0.04
top = c.top(body, m, "Monk_Top", robe_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.026, smooth=8)
hood = g.shell(body, "Monk_Hood", lambda co: co.z > m.neck - 0.01 and abs(co.x) < 0.21 and not (co.y < -0.05 and abs(co.x) < 0.08 and co.z < m.head + 0.13),
               0.035, robe_c, cuts=[(Vector((0, 0, m.neck - 0.01)), c.UP)], smooth_iter=8)
g.smooth(hood)
robe = skirt("Monk_Skirt", m.waist - 0.02, m.ankle + 0.05, 0.12, robe_c)
cx, cy, rx, ry = g.body_section(body, m.waist + 0.02, band=0.015, pred=lambda co: abs(co.x) < 0.3)
sash = g.ring_mesh(body, "Monk_Sash", [(cx, cy, m.waist + 0.05, rx + 0.04, ry + 0.04), (cx, cy, m.waist - 0.01, rx + 0.045, ry + 0.045)], sash_c, segs=28)
ring = g.box(body, "Monk_Sign", (0.0, -0.14, m.waist + 0.24), (0.11, 0.012, 0.11), sign_c, bevel=0.04, only=["spine_03"])
bar = g.box(body, "Monk_SignBar", (0.0, -0.15, m.waist + 0.24), (0.025, 0.012, 0.17), sash_c, only=["spine_03"])
c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, t_sleeve, t_bottom, t_top),
    lambda co: m.ankle + 0.1 < co.z < m.waist - 0.1 and abs(co.x) < 0.35,
])
meshes = [body, eyes, ex["Eyebrows"], top, hood, robe, sash, ring, bar]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, NINJA, sys.argv[-1])
print("WROTE", sys.argv[-1])
