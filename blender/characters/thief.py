"""Thief (Cubbon Park): dark hoodie with the hood up, face mask, joggers, worn sneakers and a
stolen sling bag. Run: python -I characters/thief.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import THIEF

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Thief_Skin", mult=(0.8, 0.72, 0.66))

hood_c = g.material("MI_Thief_Hoodie", (0.035, 0.04, 0.05), rough=0.95)
mask_c = g.material("MI_Thief_Mask", (0.03, 0.03, 0.035), rough=0.7)
pants_c = g.material("MI_Thief_Joggers", (0.06, 0.065, 0.08), rough=0.95)
shoe_c = g.material("MI_Thief_Shoes", (0.35, 0.33, 0.3), rough=0.8)
sole_c = g.material("MI_Thief_Sole", (0.12, 0.11, 0.1), rough=0.9)
bag_c = g.material("MI_Thief_Bag", (0.42, 0.24, 0.12), rough=0.7)

h_bottom, h_top, h_sleeve = m.waist - 0.12, m.neck + 0.01, m.wrist_x - 0.01
hoodie = c.top(body, m, "Thief_Hoodie", hood_c, h_sleeve, bottom=h_bottom, top_z=h_top, offset=0.03, smooth=14)
face_open = lambda co: co.y < -0.03 and abs(co.x) < 0.075 and co.z < m.head + 0.135
hood = g.shell(body, "Thief_Hood", lambda co: co.z > m.neck - 0.01 and abs(co.x) < 0.2 and not face_open(co),
               0.035, hood_c, cuts=[(Vector((0, 0, m.neck - 0.01)), c.UP)], smooth_iter=12)
g.smooth(hood)
mask = g.shell(body, "Thief_Mask", lambda co: m.head - 0.03 < co.z < m.head + 0.07 and co.y < -0.02 and abs(co.x) < 0.09,
               0.009, mask_c, cuts=[(Vector((0, 0, m.head + 0.07)), c.UP)], smooth_iter=3)
g.smooth(mask)
pants = c.pants(body, m, "Thief_Joggers", pants_c, top_z=m.waist - 0.08, offset=0.016, smooth=8)
shoes = c.sneakers(body, arm, "Thief_Shoes", shoe_c, sole=sole_c)

# sling bag on the left hip, strap from the right shoulder across the chest
bag = g.box(body, "Thief_Bag", (0.15, -0.11, m.hip + 0.02), (0.2, 0.08, 0.15), bag_c, only=["pelvis", "spine_01"])
strap_path = g.drape_path(body, [(-0.13, -0.08, m.neck - 0.04), (-0.06, -0.13, m.neck - 0.15), (0.03, -0.14, m.waist + 0.08),
                                 (0.11, -0.13, m.waist - 0.02), (0.15, -0.12, m.hip + 0.08)], 0.04)
strap = g.ribbon(body, "Thief_BagStrap", strap_path, 0.04, bag_c, thickness=0.006)

c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, h_sleeve, h_bottom, h_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.1 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, ex["Eyes"], ex["Eyebrows"], hoodie, hood, mask, pants, *shoes, bag, strap]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, THIEF, sys.argv[-1])
print("WROTE", sys.argv[-1])
