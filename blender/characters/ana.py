"""Ana. YOM_OUTFIT picks the place's look (plan doc: outfits per place); the red scarf and the braid stay in all:
cubbon  white kurta with a gold hem, blue jeans, white sneakers (the default)
mumbai  build 19: a navy lab tech jacket to the hips with glowing teal stripes and an ID badge, black slim trousers,
        white sneakers (the old long white coat read too much like the Cubbon kurta)
manali  cream quilted puffer jacket, red knit beanie, jeans, brown boots
hampi   deep red tunic with a bronze hem, bronze breastplate and belt, brown trousers
Run: python -I characters/ana.py <out.glb>"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (loads mathutils)
from mathutils import Vector
import yom, garments as g, chars as c, proportions
from common_clips import HERO

yom.reset()
arm, body, ex = yom.load_base("female")
hair = yom.attach_rigged(arm, f"{yom.PATHS['hair']}/Hair_Long.gltf")[0]
# smaller and cuter than the adult base (YOM_CUTE = adult, A, B or C; B is the default)
proportions.reshape(arm, [body, hair, *ex.values()], os.environ.get("YOM_CUTE", "B"), ground_mesh=body)
m = c.Marks(arm)
hair.data.materials[0] = g.recolor(hair.data.materials[0], "MI_Ana_Hair", (0.36, 0.06, 0.09))
ex["Eyebrows"].data.materials[0] = g.recolor(ex["Eyebrows"].data.materials[0], "MI_Ana_Brows", (0.33, 0.1, 0.09))

OUTFIT = os.environ.get("YOM_OUTFIT", "cubbon")
LOOK = {  # kurta / coat / puffer, its trim, trousers, shoes
    "cubbon": [(0.93, 0.91, 0.86), (0.85, 0.62, 0.2), (0.13, 0.22, 0.4), (0.92, 0.92, 0.94)],
    "mumbai": [(0.1, 0.14, 0.24), (0.1, 0.85, 0.9), (0.05, 0.05, 0.07), (0.92, 0.92, 0.94)],
    "manali": [(0.92, 0.89, 0.83), (0.84, 0.8, 0.74), (0.13, 0.22, 0.4), (0.36, 0.22, 0.12)],
    "hampi": [(0.48, 0.07, 0.08), (0.55, 0.33, 0.14), (0.26, 0.18, 0.12), (0.3, 0.2, 0.12)],
}[OUTFIT]
covered = []
extra = []
kurta_c = g.material("MI_Ana_Kurta", LOOK[0], rough=0.85)
trim_c = g.material("MI_Ana_KurtaTrim", LOOK[1], rough=0.45, metal=0.0 if OUTFIT in ("mumbai", "manali") else (0.85 if OUTFIT == "hampi" else 0.3),
                     emission=LOOK[1] if OUTFIT == "mumbai" else None, strength=1.6)
jeans_c = g.material("MI_Ana_Jeans", LOOK[2], rough=0.9)
scarf_c = g.material("MI_Ana_Scarf", (0.45, 0.015, 0.03), rough=0.9)
shoe_c = g.material("MI_Ana_Shoes", LOOK[3], rough=0.6)

sneakers = c.sneakers(body, arm, "Ana_Shoes", shoe_c, sole=g.material("MI_Ana_ShoeSole", (0.32, 0.3, 0.3), rough=0.9))
if OUTFIT not in ("manali", "mumbai"):  # the kurta (and the Hampi tunic): a top, then a skirt in panels
    sleeve = m.elbow_x + 0.09  # three-quarter sleeves
    k_bottom, k_top = m.hip - 0.03, m.neck - 0.012
    kurta_top = c.top(body, m, "Ana_Kurta", kurta_c, sleeve, bottom=k_bottom, top_z=k_top, offset=0.011)

    # kurta skirt: front and back panels with side slits so the legs can move; each ring is sized
    # from the body's own cross-section at that height, then flared towards the hem
    z0 = m.hip + 0.005
    hem = m.knee - 0.04
    ws = g.WeightSampler(body)
    def skirt_w(co):
        t = max(0.0, min(1.0, (z0 - co.z) / (z0 - hem)))
        # follow the body closely at the top, blend to a pelvis/thigh drape towards the hem
        return g.blend_weights(ws.at(co), drape_w(co, t), min(1.0, t * 1.6))
    def drape_w(co, t):
        side = co.x / 0.16
        k = 0.85 * t ** 0.8
        l, r = k * max(0.0, min(1.0, 0.5 + side)), k * max(0.0, min(1.0, 0.5 - side))
        return {"pelvis": 1 - l - r, "thigh_l": l, "thigh_r": r}
    rings = []
    for k in range(8):
        z = z0 - k * (z0 - hem) / 7
        cx, cy, rx, ry = g.body_section(body, z, band=(z0 - hem) / 7 + 0.01, pred=lambda co: abs(co.x) < 0.3)
        f = (k / 7) ** 1.2
        rings.append((0, cy, z, rx + 0.022 + 0.08 * f ** 0.8, max(ry, 0.8 * rx * min(1, k / 2)) + 0.024 + 0.06 * f ** 0.8))
    arc_f, arc_b = (-math.radians(80), math.radians(80)), (math.radians(100), math.radians(260))
    jeans = c.pants(body, m, "Ana_Jeans", jeans_c, top_z=rings[3][2] + 0.05)  # above this the closed skirt hides the legs
    upper = g.ring_mesh(body, "Ana_KurtaSkirt", rings[:4], kurta_c, segs=44, weights=skirt_w)
    front = g.ring_mesh(body, "Ana_KurtaFront", rings[3:], kurta_c, segs=22, arc=arc_f, weights=skirt_w)
    back = g.ring_mesh(body, "Ana_KurtaBack", rings[3:], kurta_c, segs=22, arc=arc_b, weights=skirt_w)
    lo = rings[-1]
    band = [(0, lo[1], lo[2] + 0.04 - k * 0.0135, lo[3] + 0.002, lo[4] + 0.002) for k in range(4)]
    hemf = g.ring_mesh(body, "Ana_KurtaHemF", band, trim_c, segs=22, arc=arc_f, weights=skirt_w)
    hemb = g.ring_mesh(body, "Ana_KurtaHemB", band, trim_c, segs=22, arc=arc_b, weights=skirt_w)
    for o in (upper, front, back, hemf, hemb):
        g.smooth(o)
    extra += [kurta_top, upper, front, back, hemf, hemb]
    covered.append(lambda co: c.torso_arms_covered(m, co, sleeve, k_bottom, k_top))
    covered.append(lambda co: m.ankle + 0.03 < co.z < m.hip - 0.02 and abs(co.x) < 0.35)
    if OUTFIT == "hampi":  # a bronze breastplate and a belt over the tunic
        plate = c.top(body, m, "Ana_Plate", trim_c, 0.14, bottom=m.waist - 0.02, top_z=m.neck - 0.04, offset=0.032, smooth=10)
        bz = m.waist - 0.04
        bc = g.body_section(body, bz, pred=lambda co: abs(co.x) < 0.25)
        belt = g.ring_mesh(body, "Ana_Belt", [(0, bc[1], bz + 0.02, bc[2] + 0.045, bc[3] + 0.045), (0, bc[1], bz - 0.02, bc[2] + 0.045, bc[3] + 0.045)],
                           g.material("MI_Ana_Belt", (0.24, 0.14, 0.08), rough=0.7), segs=28)
        extra += [plate, belt]
elif OUTFIT == "mumbai":  # build 19: a short navy tech jacket, glowing teal stripes, an ID badge, slim black trousers
    sleeve, k_bottom, k_top = m.wrist_x - 0.01, m.hip - 0.06, m.neck + 0.005
    jacket = c.top(body, m, "Ana_TechJacket", kurta_c, sleeve, bottom=k_bottom, top_z=k_top, offset=0.022, smooth=8)
    # teal light lines: the hem, the cuffs, a chest band and the shoulder seams
    g.split_material(jacket, trim_c, lambda p: p.z < k_bottom + 0.035 or abs(p.x) > sleeve - 0.05
                     or abs(p.z - (m.arm_z - 0.09)) < 0.012 or (abs(abs(p.x) - m.shoulder_x) < 0.012 and p.z > m.arm_z - 0.06))
    jeans = c.pants(body, m, "Ana_Jeans", jeans_c, top_z=m.waist, offset=0.012)
    front = g.body_section(body, m.arm_z - 0.16, pred=lambda co: abs(co.x) < 0.2)
    badge = g.box(body, "Ana_Badge", (-0.07, front[1] - front[3] - 0.03, m.arm_z - 0.16), (0.045, 0.006, 0.06),
                  g.material("MI_Ana_Badge", (0.95, 0.97, 1.0), rough=0.4, emission=(0.4, 0.9, 1.0), strength=0.4), bevel=0.004,
                  only=["spine_03", "spine_02"])
    extra += [jacket, badge]
    covered.append(lambda co: c.torso_arms_covered(m, co, sleeve, k_bottom, k_top))
    covered.append(lambda co: m.ankle + 0.03 < co.z < m.waist - 0.02 and abs(co.x) < 0.35)
else:  # Manali: a quilted puffer to the hips, jeans, boots, a beanie
    sleeve, k_bottom, k_top = m.wrist_x - 0.01, m.hip - 0.05, m.neck + 0.01
    puffer = c.top(body, m, "Ana_Puffer", kurta_c, sleeve, bottom=k_bottom, top_z=k_top, offset=0.05, smooth=16)
    g.split_material(puffer, trim_c, lambda p: int((p.z - k_bottom) / 0.055) % 2 == 1)
    jeans = c.pants(body, m, "Ana_Jeans", jeans_c, top_z=m.waist, offset=0.016)
    extra.append(puffer)
    extra += c.beanie(body, hair, ex["Eyes"], m, "Ana_Beanie", g.material("MI_Ana_Beanie", (0.55, 0.08, 0.12), rough=0.95),
                      g.material("MI_Ana_BeanieFold", (0.42, 0.05, 0.09), rough=0.95))
    covered.append(lambda co: c.torso_arms_covered(m, co, sleeve, k_bottom, k_top))
    covered.append(lambda co: m.ankle + 0.03 < co.z < m.waist - 0.02 and abs(co.x) < 0.35)

# red scarf: a soft loop round the neck, knotted at the front-left, two tails over the chest
nz = m.neck - 0.02
cx, cy, rx, ry = g.body_section(body, nz + 0.01, pred=lambda co: abs(co.x) < 0.1)
loop_path = [Vector((math.sin(a) * (rx + 0.035), cy - math.cos(a) * (ry + 0.04), nz - 0.012 * math.cos(a)))
             for a in [2 * math.pi * i / 24 for i in range(24)]]
loop = g.tube(body, "Ana_Scarf", loop_path, 0.02, scarf_c, closed=True, flat=0.55, weights_only=["neck_01", "spine_03"])
front_y = g.hang_path(body, (0.05, 0, nz - 0.045), 1, lift=0.03)[0].y
knot = Vector((0.05, min(front_y, cy - ry - 0.03), nz - 0.045))
t1 = g.hang_path(body, knot, 6, step_len=0.05, drift_x=0.004, lift=0.03)
t2 = g.hang_path(body, knot + Vector((0.03, 0, -0.005)), 5, step_len=0.046, drift_x=0.01, lift=0.038)
tail = g.ribbon(body, "Ana_ScarfTail", t1, 0.07, scarf_c, thickness=0.008, taper=0.85)
tail2 = g.ribbon(body, "Ana_ScarfTail2", t2, 0.065, scarf_c, thickness=0.008, taper=0.85)
knot_ob = g.tube(body, "Ana_ScarfKnot", [knot + Vector((-0.02, 0.012, 0.02)), knot + Vector((0.015, -0.004, -0.004)), knot + Vector((0.045, 0.004, -0.012))],
                 0.024, scarf_c, sides=10, flat=0.7, weights_only=["spine_03", "neck_01"])

# long braid down her back (Hair_Long alone is shoulder length)
bz = m.head + 0.02
bc = g.body_section(body, bz, pred=lambda co: abs(co.x) < 0.1)
braid_path = [Vector((0, bc[1] + bc[3] + 0.02, bz + 0.03)), Vector((0, bc[1] + bc[3] + 0.03, bz - 0.06))]
braid_path += g.drape_path(body, [(0, 0.2, z) for z in (m.neck - 0.06, m.neck - 0.16, m.neck - 0.27, m.neck - 0.38, m.neck - 0.47)], 0.04)
fine = []
for a, b in zip(braid_path, braid_path[1:]):
    for k in range(4):
        fine.append(a.lerp(b, k / 4))
fine.append(braid_path[-1])
braid_c = hair.data.materials[0]
braid = g.tube(body, "Ana_Braid", fine, 0.034, braid_c, sides=10, weights_only=["Head", "neck_01", "spine_03", "spine_02"])
for v in braid.data.vertices:  # bulges every few cm, tapering to the tip
    z = v.co.z
    tip = max(0.35, min(1.0, (z - (m.neck - 0.5)) / 0.25))
    bulge = 0.8 + 0.2 * abs(math.sin((bz - z) * 45))
    centre = min(fine, key=lambda p: abs(p.z - z))
    d = v.co - Vector((centre.x, centre.y, z))
    v.co = Vector((centre.x, centre.y, z)) + d * bulge * tip

c.hide_clothed(body, covered + [
    lambda co: co.z < m.ankle - 0.01 and abs(co.x) < 0.35,
])
meshes = [body, hair, ex["Eyes"], ex["Eyebrows"], *extra, jeans, *sneakers, loop, tail, tail2, knot_ob, braid]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, HERO, sys.argv[-1])
print("WROTE", sys.argv[-1])
