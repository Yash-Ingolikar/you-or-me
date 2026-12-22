"""Ash. YOM_OUTFIT picks the place's look (plan doc: outfits per place):
cubbon  open denim jacket over a white tee, charcoal chinos, sneakers (the default)
mumbai  white lab tech jacket with teal trim and an ID badge, dark tee, grey trousers
manali  orange quilted puffer jacket, knit beanie, navy trousers, brown boots
hampi   bronze breastplate and shoulder guards over a navy tunic, leather belt, boots
Blond side-parted hair in all of them. Run: python -I characters/ash.py <out.glb>"""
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

OUTFIT = os.environ.get("YOM_OUTFIT", "cubbon")
LOOK = {  # tee, jacket, jacket trim, trousers, shoes, sole
    "cubbon": [(0.9, 0.89, 0.86), (0.1, 0.2, 0.4), (0.16, 0.28, 0.5), (0.15, 0.15, 0.17), (0.82, 0.8, 0.76), (0.25, 0.22, 0.2)],
    "mumbai": [(0.12, 0.13, 0.16), (0.88, 0.9, 0.92), (0.08, 0.55, 0.6), (0.3, 0.32, 0.36), (0.14, 0.14, 0.16), (0.85, 0.85, 0.85)],
    "manali": [(0.2, 0.2, 0.24), (0.86, 0.38, 0.12), (0.76, 0.32, 0.1), (0.12, 0.14, 0.2), (0.36, 0.22, 0.12), (0.12, 0.1, 0.09)],
    "hampi": [(0.12, 0.16, 0.3), (0.55, 0.33, 0.14), (0.4, 0.24, 0.1), (0.26, 0.18, 0.12), (0.3, 0.2, 0.12), (0.12, 0.1, 0.09)],
}[OUTFIT]
tee_c = g.material("MI_Ash_Tee", LOOK[0], rough=0.9)
denim_c = g.material("MI_Ash_Jacket", LOOK[1], rough=0.42 if OUTFIT == "hampi" else 0.85, metal=0.85 if OUTFIT == "hampi" else 0.0)
cuff_c = g.material("MI_Ash_JacketTrim", LOOK[2], rough=0.85, emission=LOOK[2] if OUTFIT == "mumbai" else None, strength=0.6)
pants_c = g.material("MI_Ash_Chinos", LOOK[3], rough=0.9)
shoe_c = g.material("MI_Ash_Shoes", LOOK[4], rough=0.6)
sole_c = g.material("MI_Ash_ShoeSole", LOOK[5], rough=0.9)
extra = []
covered = []

if OUTFIT in ("cubbon", "mumbai"):  # an open jacket over a tee
    j_bottom, j_top, j_sleeve = m.waist - (0.11 if OUTFIT == "cubbon" else 0.16), m.neck + 0.01, m.wrist_x - 0.02
    front_open = lambda co: abs(co.x) < 0.06 and co.y < 0 and co.z < m.neck - 0.06
    jacket = c.top(body, m, "Ash_Jacket", denim_c, j_sleeve, bottom=j_bottom, top_z=j_top, offset=0.034, drop=front_open, smooth=14,
                   extra_cuts=[(Vector((0.06, 0, 0)), c.LEFT), (Vector((-0.06, 0, 0)), c.LEFT), (Vector((0, 0, m.neck - 0.06)), c.UP),
                                (Vector((j_sleeve - 0.05, 0, 0)), c.LEFT), (Vector((-(j_sleeve - 0.05), 0, 0)), c.LEFT), (Vector((0, 0, j_bottom + 0.04)), c.UP)])
    g.split_material(jacket, cuff_c, lambda p: abs(p.x) > j_sleeve - 0.05 or p.z < j_bottom + 0.04)
    covered.append(lambda co: c.torso_arms_covered(m, co, j_sleeve, j_bottom, j_top) and not front_open(co))
    extra.append(jacket)
    if OUTFIT == "mumbai":  # the lab's ID badge on the left chest
        bz = m.neck - 0.13
        bx = 0.085
        by = g.body_section(body, bz, pred=lambda co: abs(co.x - bx) < 0.03 and co.y < 0)[1]
        front_y = min(v.co.y for v in body.data.vertices if abs(v.co.z - bz) < 0.01 and abs(v.co.x - bx) < 0.03)
        extra.append(g.box(body, "Ash_Badge", (bx, front_y - 0.04, bz), (0.035, 0.006, 0.05), cuff_c, bevel=0.004, only=["spine_03"]))
elif OUTFIT == "manali":  # a closed puffer: thick, quilted in bands
    j_bottom, j_top, j_sleeve = m.waist - 0.13, m.neck + 0.02, m.wrist_x - 0.01
    jacket = c.top(body, m, "Ash_Jacket", denim_c, j_sleeve, bottom=j_bottom, top_z=j_top, offset=0.055, smooth=16)
    g.split_material(jacket, cuff_c, lambda p: int((p.z - j_bottom) / 0.055) % 2 == 1 or abs(p.x) > j_sleeve - 0.04)
    covered.append(lambda co: c.torso_arms_covered(m, co, j_sleeve, j_bottom, j_top))
    extra.append(jacket)
else:  # hampi: a tunic, a bronze breastplate, shoulder guards, a belt
    t_sl = m.elbow_x + 0.04
    tunic = c.top(body, m, "Ash_Tunic", tee_c, t_sl, bottom=m.waist - 0.07, top_z=m.neck - 0.01, offset=0.012, smooth=6)
    plate = c.top(body, m, "Ash_Plate", denim_c, 0.16, bottom=m.waist - 0.03, top_z=m.neck - 0.035, offset=0.04, smooth=10)
    g.split_material(plate, cuff_c, lambda p: p.z < m.waist + 0.0 or p.z > m.neck - 0.06)
    covered.append(lambda co: c.torso_arms_covered(m, co, t_sl, m.waist - 0.07, m.neck - 0.01))
    extra += [tunic, plate]
    for sx in (1, -1):
        sec = g.body_section(body, m.arm_z + 0.02, pred=lambda co: abs(co.x - sx * (m.shoulder_x + 0.05)) < 0.03)
        extra.append(g.box(body, "Ash_Pauldron" + ("L" if sx > 0 else "R"), (sx * (m.shoulder_x + 0.06), sec[1], m.arm_z + 0.075),
                           (0.085, 0.085, 0.03), denim_c, bevel=0.012, only=["upperarm_l" if sx > 0 else "upperarm_r", "clavicle_l" if sx > 0 else "clavicle_r"]))
    bz = m.waist - 0.05
    bc = g.body_section(body, bz, pred=lambda co: abs(co.x) < 0.25)
    belt_c = g.material("MI_Ash_Belt", (0.24, 0.14, 0.08), rough=0.7)
    extra.append(g.ring_mesh(body, "Ash_Belt", [(0, bc[1], bz + 0.025, bc[2] + 0.05, bc[3] + 0.05), (0, bc[1], bz - 0.025, bc[2] + 0.05, bc[3] + 0.05)],
                             belt_c, segs=28))
if OUTFIT != "hampi":
    t_bottom, t_top = m.waist - 0.08, m.neck - 0.005
    tee = c.top(body, m, "Ash_Tee", tee_c, 0.2, bottom=t_bottom, top_z=t_top, offset=0.009, smooth=4)  # sleeves sit under the jacket
    covered.append(lambda co: c.torso_arms_covered(m, co, 0.2, t_bottom, t_top))
    extra.append(tee)
pants = c.pants(body, m, "Ash_Chinos", pants_c, top_z=m.waist - 0.06, offset=0.014 if OUTFIT != "manali" else 0.02, smooth=6)
sneakers = c.sneakers(body, arm, "Ash_Shoes", shoe_c, sole=sole_c)

# stand-up collar round the back and sides of the neck (the puffer's is thicker)
nz = m.neck + 0.005
cx, cy, rx, ry = g.body_section(body, nz, pred=lambda co: abs(co.x) < 0.11)
fat = 0.02 if OUTFIT == "manali" else 0.0
collar_rings = [(0, cy + 0.01, nz + 0.05 - k * 0.025, rx + 0.03 + fat + 0.008 * k, ry + 0.03 + fat + 0.008 * k) for k in range(3)]
if OUTFIT != "hampi":
    collar = g.ring_mesh(body, "Ash_Collar", collar_rings, denim_c, segs=24, arc=(math.radians(55), math.radians(305)))
    g.smooth(collar)
    extra.append(collar)
if OUTFIT == "manali":
    extra += c.beanie(body, hair, ex["Eyes"], m, "Ash_Beanie", g.material("MI_Ash_Beanie", (0.16, 0.3, 0.5), rough=0.95),
                      g.material("MI_Ash_BeanieFold", (0.12, 0.22, 0.38), rough=0.95))

c.hide_clothed(body, covered + [
    lambda co: m.ankle + 0.03 < co.z < m.waist - 0.08 and abs(co.x) < 0.35,
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, hair, ex["Eyes"], ex["Eyebrows"], *extra, pants, *sneakers]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, HERO, sys.argv[-1])
print("WROTE", sys.argv[-1])
