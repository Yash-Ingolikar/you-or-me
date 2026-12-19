"""Frozen zombie trekker (Manali): a hiker turned in the blizzard. Ice-blue skin, frost-white glowing
eyes, a torn orange puffer jacket, a beanie, trek pants and boots. Run: python -I characters/trekker.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import ZOMBIE

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Trekker_Skin", mult=(0.66, 0.78, 0.9), blotch=0.7, seed=12)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Frost_Eyes", (0.7, 0.95, 1.0), rough=0.3, emission=(0.6, 0.9, 1.0), strength=4.0)
jacket_c = g.material("MI_Trekker_Puffer", (0.85, 0.35, 0.08), rough=0.7)
pants_c = g.material("MI_Trekker_Pants", (0.16, 0.17, 0.2), rough=0.85)
beanie_c = g.material("MI_Trekker_Beanie", (0.12, 0.25, 0.55), rough=0.9)
boot_c = g.material("MI_Trekker_Boots", (0.22, 0.14, 0.08), rough=0.7)
frost_c = g.material("MI_Trekker_Frost", (0.9, 0.95, 1.0), rough=0.4)

t_bottom, t_top, t_sleeve = m.waist - 0.12, m.neck + 0.02, m.wrist_x - 0.01
jacket = c.top(body, m, "Trekker_Puffer", jacket_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.042, smooth=10)
g.tear_holes(jacket, 0.04, seed=5, region=lambda co: co.z < m.waist + 0.15)
pants = c.pants(body, m, "Trekker_Pants", pants_c, top_z=m.waist - 0.08, offset=0.016, smooth=6)
boots = c.sneakers(body, arm, "Trekker_Boots", boot_c, sole=frost_c)
beanie = g.shell(body, "Trekker_Beanie", lambda co: co.z > m.head + 0.1 and abs(co.x) < 0.2, 0.03, beanie_c,
                 cuts=[(Vector((0, 0, m.head + 0.1)), c.UP)], smooth_iter=8)
g.smooth(beanie)
c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, t_sleeve, t_bottom, t_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.1 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, eyes, ex["Eyebrows"], jacket, pants, *boots, beanie]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, ZOMBIE, sys.argv[-1])
print("WROTE", sys.argv[-1])
