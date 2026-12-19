"""Stone guardian (Hampi): a temple statue the curse wakes up. Carved granite body, a stone kilt,
shoulder guards and a crested helm, glowing amber cracks for eyes. Statues crumble when beaten.
The stone colossus is this model at x2.3. Run: python -I characters/guardian.py <out.glb>"""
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
body.data.materials[0] = g.material("MI_Guardian_Stone", (0.5, 0.43, 0.36), rough=0.92)
eyes = ex["Eyes"]
eyes.data.materials[0] = g.material("MI_Guardian_Eyes", (1.0, 0.6, 0.2), rough=0.3, emission=(1.0, 0.5, 0.1), strength=6.0)
carve_c = g.material("MI_Guardian_Carved", (0.38, 0.32, 0.27), rough=0.95)


def skirt(name, z0, z1, flare, mat, segs=28):
    """A robe skirt: a ring from z0 (waist) down to z1, flaring out by `flare` metres."""
    cx, cy, rx, ry = g.body_section(body, z0, band=0.02, pred=lambda co: abs(co.x) < 0.3)
    return g.ring_mesh(body, name, [(cx, cy, z0, rx + 0.03, ry + 0.03), (cx, cy, (z0 + z1) / 2, rx + flare * 0.6, ry + flare * 0.6),
                                    (cx, cy, z1, rx + flare, ry + flare)], mat, segs=segs)

kilt = skirt("Guardian_Kilt", m.waist - 0.02, m.knee + 0.08, 0.06, carve_c, segs=12)
helm = g.shell(body, "Guardian_Helm", lambda co: co.z > m.head + 0.06 and abs(co.x) < 0.2, 0.04, carve_c,
               cuts=[(Vector((0, 0, m.head + 0.06)), c.UP)], smooth_iter=2)
crest = g.box(body, "Guardian_Crest", (0.0, 0.0, m.head + 0.25), (0.04, 0.26, 0.12), carve_c, bevel=0.01, only=["Head"])
pads = [g.box(body, f"Guardian_Pad_{s}", (s * (m.shoulder_x + 0.06), 0.0, m.arm_z + 0.05), (0.16, 0.2, 0.08), carve_c,
              bevel=0.02, only=["upperarm_l" if s > 0 else "upperarm_r"]) for s in (1, -1)]
belt = g.box(body, "Guardian_Belt", (0.0, -0.01, m.waist), (0.36, 0.26, 0.07), carve_c, bevel=0.01, only=["spine_01", "pelvis"])
meshes = [body, eyes, kilt, helm, crest, *pads, belt]
print("TRIS", g.tri_count(meshes))
yom.finish(arm, meshes, ZOMBIE, sys.argv[-1])
print("WROTE", sys.argv[-1])
