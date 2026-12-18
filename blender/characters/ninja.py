"""Ninja (Mumbai): the villain's shadow security. A fitted black suit with his purple trim, a hood
and face mask with only the eyes showing, a purple sash and headband tails, split-toe boots.
Ninjas are people, not turned: they go up in curse dust. Run: python -I characters/ninja.py <out.glb>"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c
from common_clips import NINJA

yom.reset()
arm, body, ex = yom.load_base("male")
m = c.Marks(arm)
body.data.materials[0] = g.tint_skin(body.data.materials[0], "MI_Ninja_Skin", mult=(0.82, 0.72, 0.64))

suit_c = g.material("MI_Ninja_Suit", (0.025, 0.025, 0.035), rough=0.85)
trim_c = g.material("MI_Ninja_Trim", (0.42, 0.12, 0.62), rough=0.5, emission=(0.35, 0.08, 0.55), strength=1.2)
boot_c = g.material("MI_Ninja_Boots", (0.05, 0.05, 0.06), rough=0.6)

t_bottom, t_top, t_sleeve = m.waist - 0.1, m.neck + 0.01, m.wrist_x - 0.005
top = c.top(body, m, "Ninja_Top", suit_c, t_sleeve, bottom=t_bottom, top_z=t_top, offset=0.016, smooth=8)
eyes_open = lambda co: co.y < -0.03 and abs(co.x) < 0.08 and m.head + 0.035 < co.z < m.head + 0.085
hood = g.shell(body, "Ninja_Hood", lambda co: co.z > m.neck - 0.01 and abs(co.x) < 0.2 and not eyes_open(co),
               0.014, suit_c, cuts=[(Vector((0, 0, m.neck - 0.01)), c.UP)], smooth_iter=8)
g.smooth(hood)
pants = c.pants(body, m, "Ninja_Pants", suit_c, top_z=m.waist - 0.08, offset=0.014, smooth=8)
shoes = c.sneakers(body, arm, "Ninja_Boots", boot_c, sole=boot_c)
def belt(name, z0, z1, grow, mat, pred=lambda co: abs(co.x) < 0.3):
    """A band hugging the body between z0 (top) and z1 (bottom), `grow` metres proud of the skin."""
    rings = []
    for z in (z0, z1):
        cx, cy, rx, ry = g.body_section(body, z, band=0.015, pred=pred)
        rings.append((cx, cy, z, rx + grow, ry + grow))
    return g.ring_mesh(body, name, rings, mat, segs=28)


sash = belt("Ninja_Sash", m.waist + 0.03, m.waist - 0.03, 0.028, trim_c)
band = belt("Ninja_Band", m.head + 0.125, m.head + 0.1, 0.022, trim_c, pred=lambda co: abs(co.x) < 0.2)
tail = g.ribbon(body, "Ninja_BandTail", [(0.03, 0.1, m.head + 0.11), (0.06, 0.18, m.head + 0.03),
                                        (0.08, 0.22, m.head - 0.07)], 0.035, trim_c, thickness=0.004)
c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, t_sleeve, t_bottom, t_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.1 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, ex["Eyes"], ex["Eyebrows"], top, hood, pants, *shoes, sash, band, tail]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, NINJA, sys.argv[-1])
print("WROTE", sys.argv[-1])
