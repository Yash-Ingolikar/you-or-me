"""Ash, Cubbon Park look: open denim jacket over a white tee, charcoal chinos, sneakers,
blond side-parted hair. Run: python -I characters/ash.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c, proportions
from common_clips import HERO

yom.reset()
arm, body, ex = yom.load_base("male")
hair = yom.attach_rigged(arm, f"{yom.PATHS['hair']}/Hair_SimpleParted.gltf")[0]
# smaller and cuter than the adult base (YOM_CUTE = adult, A, B or C; B is the default)
proportions.reshape(arm, [body, hair, *ex.values()], os.environ.get("YOM_CUTE", "B"), ground_mesh=body)
m = c.Marks(arm)
hair.data.materials[0] = g.recolor(hair.data.materials[0], "MI_Ash_Hair", (0.78, 0.6, 0.3))
ex["Eyebrows"].data.materials[0] = g.recolor(ex["Eyebrows"].data.materials[0], "MI_Ash_Brows", (0.62, 0.46, 0.26))

tee_c = g.material("MI_Ash_Tee", (0.9, 0.89, 0.86), rough=0.9)
denim_c = g.material("MI_Ash_Jacket", (0.1, 0.2, 0.4), rough=0.85)
cuff_c = g.material("MI_Ash_JacketTrim", (0.16, 0.28, 0.5), rough=0.85)
pants_c = g.material("MI_Ash_Chinos", (0.15, 0.15, 0.17), rough=0.9)
shoe_c = g.material("MI_Ash_Shoes", (0.82, 0.8, 0.76), rough=0.6)
sole_c = g.material("MI_Ash_ShoeSole", (0.25, 0.22, 0.2), rough=0.9)

j_bottom, j_top, j_sleeve = m.waist - 0.11, m.neck + 0.01, m.wrist_x - 0.02
front_open = lambda co: abs(co.x) < 0.06 and co.y < 0 and co.z < m.neck - 0.06
jacket = c.top(body, m, "Ash_Jacket", denim_c, j_sleeve, bottom=j_bottom, top_z=j_top, offset=0.034, drop=front_open, smooth=14,
               extra_cuts=[(Vector((0.06, 0, 0)), c.LEFT), (Vector((-0.06, 0, 0)), c.LEFT), (Vector((0, 0, m.neck - 0.06)), c.UP),
                            (Vector((j_sleeve - 0.05, 0, 0)), c.LEFT), (Vector((-(j_sleeve - 0.05), 0, 0)), c.LEFT), (Vector((0, 0, j_bottom + 0.04)), c.UP)])
g.split_material(jacket, cuff_c, lambda p: abs(p.x) > j_sleeve - 0.05 or p.z < j_bottom + 0.04)
t_bottom, t_top = m.waist - 0.08, m.neck - 0.005
tee = c.top(body, m, "Ash_Tee", tee_c, 0.2, bottom=t_bottom, top_z=t_top, offset=0.009, smooth=4)  # sleeves sit under the jacket
pants = c.pants(body, m, "Ash_Chinos", pants_c, top_z=m.waist - 0.06, offset=0.014, smooth=6)
sneakers = c.sneakers(body, arm, "Ash_Shoes", shoe_c, sole=sole_c)

# stand-up jacket collar round the back and sides of the neck
nz = m.neck + 0.005
cx, cy, rx, ry = g.body_section(body, nz, pred=lambda co: abs(co.x) < 0.11)
collar_rings = [(0, cy + 0.01, nz + 0.05 - k * 0.025, rx + 0.03 + 0.008 * k, ry + 0.03 + 0.008 * k) for k in range(3)]
collar = g.ring_mesh(body, "Ash_Collar", collar_rings, denim_c, segs=24, arc=(math.radians(55), math.radians(305)))
g.smooth(collar)

c.hide_clothed(body, [
    lambda co: c.torso_arms_covered(m, co, j_sleeve, j_bottom, j_top) and not front_open(co),
    lambda co: c.torso_arms_covered(m, co, 0.2, t_bottom, t_top),
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.08 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, hair, ex["Eyes"], ex["Eyebrows"], jacket, tee, pants, *sneakers, collar]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, HERO, sys.argv[-1])
print("WROTE", sys.argv[-1])
