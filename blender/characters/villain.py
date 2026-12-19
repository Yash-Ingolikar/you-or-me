"""The masked man (Manali boss, later the Hampi giant): the villain in his stolen tech suit. A black
suit with green seams and purple plates, a helmet with a cracked green visor, his wife's gold locket
on a chain. He stays nameless in play. The Hampi giant is this model at x2.2, turned to stone with
glowing cracks (tinted in the game). Run: python -I characters/villain.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import VILLAIN

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Villain_Skin", mult=(0.85, 0.8, 0.76))
suit_c = g.material("MI_Villain_Suit", (0.03, 0.03, 0.035), rough=0.45, metal=0.3)
seam_c = g.material("MI_Villain_Seam", (0.3, 1.0, 0.35), rough=0.4, emission=(0.25, 1.0, 0.3), strength=2.5)
plate_c = g.material("MI_Villain_Plate", (0.3, 0.1, 0.42), rough=0.35, metal=0.5)
visor_c = g.material("MI_Villain_Visor", (0.08, 0.3, 0.12), rough=0.08, metal=0.6, emission=(0.1, 0.5, 0.15), strength=0.8)
crack_c = g.material("MI_Villain_Crack", (0.7, 1.0, 0.6), rough=0.3, emission=(0.6, 1.0, 0.5), strength=4.0)
gold_c = g.material("MI_Villain_Locket", (0.95, 0.7, 0.25), rough=0.25, metal=0.9)

t_bottom, t_top, t_sleeve = m.waist - 0.1, m.neck + 0.03, m.wrist_x + 0.03
top = c.top(body, m, "Villain_Top", suit_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.02, smooth=8)
pants = c.pants(body, m, "Villain_Pants", suit_c, top_z=m.waist - 0.08, offset=0.018, smooth=8)
boots = c.sneakers(body, arm, "Villain_Boots", plate_c, sole=suit_c)
helmet = g.shell(body, "Villain_Helmet", lambda co: co.z > m.neck - 0.01 and abs(co.x) < 0.21, 0.03, suit_c,
                 cuts=[(Vector((0, 0, m.neck - 0.01)), c.UP)], smooth_iter=10)
g.smooth(helmet)
visor = g.shell(body, "Villain_Visor", lambda co: m.head + 0.02 < co.z < m.head + 0.13 and co.y < -0.03 and abs(co.x) < 0.1,
                0.045, visor_c, smooth_iter=4)
g.smooth(visor)
crack = g.ribbon(body, "Villain_VisorCrack", [(-0.06, -0.135, m.head + 0.11), (-0.02, -0.14, m.head + 0.08),
                                              (-0.035, -0.14, m.head + 0.05), (0.01, -0.135, m.head + 0.03)], 0.007, crack_c, thickness=0.003)
chest = g.box(body, "Villain_Chest", (0.0, -0.11, m.waist + 0.22), (0.3, 0.06, 0.22), plate_c, bevel=0.03, only=["spine_02", "spine_03"])
seams = [g.box(body, f"Villain_Seam_{s}", (s * 0.09, -0.145, m.waist + 0.2), (0.012, 0.01, 0.24), seam_c, only=["spine_02", "spine_03"])
         for s in (1, -1)]
belt = g.box(body, "Villain_Belt", (0.0, -0.005, m.waist - 0.04), (0.36, 0.25, 0.05), seam_c, only=["spine_01", "pelvis"])
pads = [g.box(body, f"Villain_Pad_{s}", (s * (m.shoulder_x + 0.04), 0.0, m.arm_z + 0.05), (0.14, 0.18, 0.06), plate_c,
              bevel=0.02, only=["upperarm_l" if s > 0 else "upperarm_r"]) for s in (1, -1)]
chain = g.ribbon(body, "Villain_Chain", [(-0.07, -0.08, m.neck - 0.02), (0.0, -0.15, m.neck - 0.12), (0.07, -0.08, m.neck - 0.02)],
                 0.008, gold_c, thickness=0.004)
locket = g.box(body, "Villain_Locket", (0.0, -0.165, m.neck - 0.15), (0.05, 0.015, 0.06), gold_c, bevel=0.02, only=["spine_03"])
c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, t_sleeve, t_bottom, t_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.1 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
    lambda co: co.z > m.neck + 0.01 and abs(co.x) < 0.2,
])
meshes = [body, top, pants, *boots, helmet, visor, crack, chest, *seams, belt, *pads, chain, locket]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, VILLAIN, sys.argv[-1])
print("WROTE", sys.argv[-1])
