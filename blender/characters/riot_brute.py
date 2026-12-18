"""Riot brute (Mumbai): a turned riot policeman, big and slow. Navy riot uniform, padded vest,
helmet with a smoked visor, heavy boots and a riot shield held in front of his chest that soaks
up hits from the front. Run: python -I characters/riot_brute.py <out.glb>"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import ZOMBIE

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Riot_Skin", mult=(0.7, 0.8, 0.66), blotch=0.9, seed=21)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Zombie_Eyes", (0.5, 1.0, 0.3), rough=0.3, emission=(0.45, 1.0, 0.25), strength=4.0)

uni_c = g.material("MI_Riot_Uniform", (0.06, 0.08, 0.16), rough=0.85)
vest_c = g.material("MI_Riot_Vest", (0.03, 0.035, 0.05), rough=0.6)
helm_c = g.material("MI_Riot_Helmet", (0.05, 0.06, 0.1), rough=0.3, metal=0.3)
visor_c = g.material("MI_Riot_Visor", (0.12, 0.16, 0.2), rough=0.08, metal=0.5)
shield_c = g.material("MI_Riot_Shield", (0.22, 0.3, 0.38), rough=0.15, metal=0.35)
band_c = g.material("MI_Riot_Band", (0.95, 0.85, 0.2), rough=0.4, emission=(0.6, 0.5, 0.05), strength=0.6)
boot_c = g.material("MI_Riot_Boots", (0.03, 0.03, 0.03), rough=0.5)

t_bottom, t_top, t_sleeve = m.waist - 0.1, m.neck + 0.005, m.wrist_x - 0.02
top = c.top(body, m, "Riot_Top", uni_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.02, smooth=8)
g.tear_holes(top, 0.03, seed=9, region=lambda co: co.x > m.elbow_x)
pants = c.pants(body, m, "Riot_Pants", uni_c, top_z=m.waist - 0.08, offset=0.018, smooth=8)
boots = c.sneakers(body, arm, "Riot_Boots", boot_c, sole=boot_c)
helmet = g.shell(body, "Riot_Helmet", lambda co: co.z > m.head + 0.09 and abs(co.x) < 0.2, 0.045, helm_c,
                 cuts=[(Vector((0, 0, m.head + 0.09)), c.UP)], smooth_iter=10)
g.smooth(helmet)
visor = g.shell(body, "Riot_Visor", lambda co: m.head + 0.01 < co.z < m.head + 0.11 and co.y < -0.02 and abs(co.x) < 0.1,
                0.05, visor_c, smooth_iter=4)
g.smooth(visor)
vest = g.box(body, "Riot_Vest", (0.0, -0.005, m.waist + 0.2), (0.4, 0.3, 0.36), vest_c, bevel=0.05, only=["spine_02", "spine_03"])
stripe = g.box(body, "Riot_Stripe", (0.0, -0.16, m.waist + 0.24), (0.3, 0.012, 0.05), band_c, only=["spine_03"])
shield = g.box(body, "Riot_Shield", (0.02, -0.36, m.waist + 0.14), (0.56, 0.035, 0.92), shield_c, bevel=0.03, only=["spine_03"])
c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, t_sleeve, t_bottom, t_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.1 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
    lambda co: co.z > m.head + 0.1 and abs(co.x) < 0.2,
])
meshes = [body, eyes, top, pants, *boots, helmet, visor, vest, stripe, shield]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, ZOMBIE, sys.argv[-1])
print("WROTE", sys.argv[-1])
