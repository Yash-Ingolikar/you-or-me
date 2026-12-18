"""Zombie commuter (Mumbai): an office worker turned on the evening local train. Grey-green skin,
glowing green eyes, a rumpled pale-blue office shirt with rolled sleeves, a loose red tie, grey
trousers, office shoes, a tech-park ID on a blue lanyard and a laptop backpack.
Run: python -I characters/zombie_commuter.py <out.glb>"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
import yom, garments as g, chars as c
from common_clips import ZOMBIE

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_ZombieCommuter_Skin", mult=(0.74, 0.82, 0.7), blotch=0.8, seed=11)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Zombie_Eyes", (0.5, 1.0, 0.3), rough=0.3, emission=(0.45, 1.0, 0.25), strength=4.0)
hair = yom.attach_rigged(arm, f"{yom.PATHS['hair']}/Hair_SimpleParted.gltf")[0]
hair.data.materials[0] = g.recolor(hair.data.materials[0], "MI_ZombieCommuter_Hair", (0.06, 0.05, 0.04))

shirt_c = g.material("MI_ZombieCommuter_Shirt", (0.62, 0.72, 0.86), rough=0.85)
pants_c = g.material("MI_ZombieCommuter_Trousers", (0.2, 0.21, 0.24), rough=0.8)
shoe_c = g.material("MI_ZombieCommuter_Shoes", (0.1, 0.07, 0.05), rough=0.45)
tie_c = g.material("MI_ZombieCommuter_Tie", (0.55, 0.08, 0.1), rough=0.6)
bag_c = g.material("MI_ZombieCommuter_Bag", (0.09, 0.1, 0.12), rough=0.7)
lanyard_c = g.material("MI_ZombieCommuter_Lanyard", (0.1, 0.32, 0.85), rough=0.6)
card_c = g.material("MI_ZombieCommuter_ID", (0.92, 0.93, 0.96), rough=0.4)

shirt = c.top(body, m, "ZombieCommuter_Shirt", shirt_c, m.elbow_x + 0.02, bottom=m.waist - 0.1, top_z=m.neck - 0.005,
              offset=0.012, smooth=6)
g.tear_holes(shirt, 0.04, seed=5, region=lambda co: co.z < m.waist + 0.12)
pants = c.pants(body, m, "ZombieCommuter_Trousers", pants_c, top_z=m.waist - 0.06, offset=0.014, smooth=6)
shoes = c.sneakers(body, arm, "ZombieCommuter_Shoes", shoe_c, sole=shoe_c)
tie = g.ribbon(body, "ZombieCommuter_Tie", g.drape_path(body, [(0.0, -0.1, m.neck - 0.02), (0.01, -0.13, m.neck - 0.14),
                                                             (0.03, -0.14, m.waist + 0.06)], 0.02), 0.05, tie_c, thickness=0.006)
lanyard = g.ribbon(body, "ZombieCommuter_Lanyard", g.drape_path(body, [(-0.07, -0.06, m.neck), (-0.05, -0.12, m.neck - 0.12),
                                                                     (-0.06, -0.14, m.neck - 0.2)], 0.02), 0.015, lanyard_c, thickness=0.004)
card = g.box(body, "ZombieCommuter_ID", (-0.06, -0.15, m.neck - 0.24), (0.055, 0.01, 0.075), card_c, only=["spine_03"])
bag = g.box(body, "ZombieCommuter_Bag", (0.0, 0.17, m.waist + 0.17), (0.3, 0.13, 0.38), bag_c, only=["spine_02", "spine_03"])
c.hide_clothed(body, [
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.08 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, hair, eyes, ex["Eyebrows"], shirt, pants, *shoes, tie, lanyard, card, bag]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, ZOMBIE, sys.argv[-1])
print("WROTE", sys.argv[-1])
