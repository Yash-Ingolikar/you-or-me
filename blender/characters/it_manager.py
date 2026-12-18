"""The IT manager (Mumbai mini-boss): the villain's old boss, turned. Grey-green skin, green eyes behind
square glasses, neat grey side parting, a navy blazer over a white shirt, a purple tie, charcoal
trousers and shiny office shoes. Shown 1.5x in the game. Run: python -I characters/it_manager.py <out.glb>"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
import yom, garments as g, chars as c
from common_clips import MANAGER

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Manager_Skin", mult=(0.8, 0.86, 0.76), blotch=0.4, seed=31)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Zombie_Eyes", (0.5, 1.0, 0.3), rough=0.3, emission=(0.45, 1.0, 0.25), strength=4.0)
hair = yom.attach_rigged(arm, f"{yom.PATHS['hair']}/Hair_SimpleParted.gltf")[0]
hair.data.materials[0] = g.recolor(hair.data.materials[0], "MI_Manager_Hair", (0.42, 0.42, 0.44))

blazer_c = g.material("MI_Manager_Blazer", (0.05, 0.08, 0.2), rough=0.7)
shirt_c = g.material("MI_Manager_Shirt", (0.92, 0.93, 0.95), rough=0.7)
tie_c = g.material("MI_Manager_Tie", (0.4, 0.1, 0.55), rough=0.45)
pants_c = g.material("MI_Manager_Trousers", (0.11, 0.11, 0.13), rough=0.75)
shoe_c = g.material("MI_Manager_Shoes", (0.04, 0.03, 0.03), rough=0.2)
frame_c = g.material("MI_Manager_Glasses", (0.02, 0.02, 0.02), rough=0.3)

t_bottom, t_top, t_sleeve = m.hip - 0.04, m.neck + 0.005, m.wrist_x - 0.025
blazer = c.top(body, m, "Manager_Blazer", blazer_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.024, smooth=10)
pants = c.pants(body, m, "Manager_Trousers", pants_c, top_z=m.waist - 0.06, offset=0.016, smooth=8)
shoes = c.sneakers(body, arm, "Manager_Shoes", shoe_c, sole=shoe_c)
front = g.ribbon(body, "Manager_Shirt", g.drape_path(body, [(0.0, -0.1, m.neck - 0.005), (0.0, -0.13, m.neck - 0.14),
                                                          (0.0, -0.14, m.waist + 0.02)], 0.032), 0.1, shirt_c, thickness=0.004, taper=0.4)
tie = g.ribbon(body, "Manager_Tie", g.drape_path(body, [(0.0, -0.1, m.neck - 0.01), (0.0, -0.13, m.neck - 0.14),
                                                      (0.0, -0.14, m.waist + 0.04)], 0.04), 0.05, tie_c, thickness=0.006)
# square glasses on the face, sized from where the face actually is
face = [v.co for v in body.data.vertices if abs(v.co.z - (m.head + 0.07)) < 0.012 and abs(v.co.x) < 0.05]
fy = min(p.y for p in face) - 0.012
ez = m.head + 0.072
lens = [g.box(body, f"Manager_Glasses{i}", (sx * 0.034, fy, ez), (0.05, 0.006, 0.032), frame_c, bevel=0.004, only=["Head"])
        for i, sx in enumerate((-1, 1))]
bridge = g.box(body, "Manager_GlassesBridge", (0.0, fy, ez + 0.006), (0.022, 0.005, 0.006), frame_c, bevel=0.001, only=["Head"])
c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, t_sleeve, t_bottom, t_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.08 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, hair, eyes, ex["Eyebrows"], blazer, pants, *shoes, front, tie, *lens, bridge]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, MANAGER, sys.argv[-1])
print("WROTE", sys.argv[-1])
