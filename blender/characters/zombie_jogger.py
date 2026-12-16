"""Zombie jogger (Cubbon Park): a morning runner turned by the curse. Grey-green decaying skin,
glowing green eyes, torn neon running vest, shorts, running shoes. Run: python -I characters/zombie_jogger.py <out.glb>"""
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
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_ZombieJogger_Skin", mult=(0.72, 0.84, 0.68), blotch=0.8, seed=7)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Zombie_Eyes", (0.5, 1.0, 0.3), rough=0.3, emission=(0.45, 1.0, 0.25), strength=4.0)
hair = yom.attach_rigged(arm, f"{yom.PATHS['hair']}/Hair_Buzzed.gltf")[0]
hair.data.materials[0] = g.recolor(hair.data.materials[0], "MI_ZombieJogger_Hair", (0.12, 0.1, 0.08))

vest_c = g.material("MI_ZombieJogger_Vest", (0.85, 0.42, 0.12), rough=0.8)
shorts_c = g.material("MI_ZombieJogger_Shorts", (0.08, 0.1, 0.16), rough=0.85)
shoe_c = g.material("MI_ZombieJogger_Shoes", (0.25, 0.6, 0.75), rough=0.6)
sole_c = g.material("MI_ZombieJogger_Sole", (0.85, 0.85, 0.82), rough=0.8)

v_bottom, v_top = m.waist - 0.07, m.neck - 0.03
vest = c.top(body, m, "ZombieJogger_Vest", vest_c, 0.16, bottom=v_bottom, top_z=v_top, offset=0.009, smooth=3)
g.tear_holes(vest, 0.05, seed=4, region=lambda co: co.z < m.waist)
shorts = c.pants(body, m, "ZombieJogger_Shorts", shorts_c, top_z=m.waist - 0.04, bottom=m.knee + 0.14, offset=0.012, smooth=4)
shoes = c.sneakers(body, arm, "ZombieJogger_Shoes", shoe_c, sole=sole_c)

c.hide_clothed(body, [
    lambda co: m.knee + 0.16 < co.z < m.waist - 0.06 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, hair, eyes, ex["Eyebrows"], vest, shorts, *shoes]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, ZOMBIE, sys.argv[-1])
print("WROTE", sys.argv[-1])
