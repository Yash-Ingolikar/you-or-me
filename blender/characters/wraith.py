"""Ice wraith (Manali): a spirit of the blizzard. A pale, glowing hooded robe that trails to the
ground, an empty dark face with two cold eyes. It floats and throws ice bolts. Run: python -I characters/wraith.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import CASTER

yom.reset()
arm, body, ex = yom.load_base("female")
m = c.Marks(arm)
body.data.materials[0] = g.material("MI_Wraith_Skin", (0.05, 0.07, 0.1), rough=0.9)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Wraith_Eyes", (0.6, 0.95, 1.0), rough=0.3, emission=(0.5, 0.9, 1.0), strength=6.0)
robe_c = g.material("MI_Wraith_Robe", (0.62, 0.8, 0.95), rough=0.5, emission=(0.25, 0.45, 0.7), strength=0.8)


def skirt(name, z0, z1, flare, mat, segs=28):
    """A robe skirt: a ring from z0 (waist) down to z1, flaring out by `flare` metres."""
    cx, cy, rx, ry = g.body_section(body, z0, band=0.02, pred=lambda co: abs(co.x) < 0.3)
    return g.ring_mesh(body, name, [(cx, cy, z0, rx + 0.03, ry + 0.03), (cx, cy, (z0 + z1) / 2, rx + flare * 0.6, ry + flare * 0.6),
                                    (cx, cy, z1, rx + flare, ry + flare)], mat, segs=segs)

t_bottom, t_top, t_sleeve = m.waist - 0.1, m.neck + 0.02, m.wrist_x + 0.02
top = c.top(body, m, "Wraith_Top", robe_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.03, smooth=8)
hood = g.shell(body, "Wraith_Hood", lambda co: co.z > m.neck - 0.02 and abs(co.x) < 0.22 and not (co.y < -0.04 and abs(co.x) < 0.09),
               0.05, robe_c, cuts=[(Vector((0, 0, m.neck - 0.02)), c.UP)], smooth_iter=10)
g.smooth(hood)
robe = skirt("Wraith_Skirt", m.waist - 0.02, m.ankle - 0.12, 0.2, robe_c)
c.hide_clothed(body, [lambda co: co.z < m.waist - 0.1 and abs(co.x) < 0.35])
meshes = [body, eyes, top, hood, robe]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, CASTER, sys.argv[-1])
print("WROTE", sys.argv[-1])
