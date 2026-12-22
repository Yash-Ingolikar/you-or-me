"""Manali to Hampi, "Through the portal": the story scene between level 3 and level 4.

The storm is over and his portal still hangs open on the peak. Ana finds the photo he dropped: him and his wife at
Hampi. They go after him hand in hand, nearly lose each other on the way, and land at dusk where the photo was taken.

  python cutscenes/portal_to_hampi.py --out DIR [--frames 60,200] [--from F] [--to F] [--step N] [--scale 1.0] [--samples 24]
  python cutscenes/portal_to_hampi.py --out DIR --photo    # only remakes art/hampi_photo.jpg, the photo she finds
"""
import argparse
import json
import math
import os
import random
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import film as F  # noqa: E402
from film import mix, smooth  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("--out", required=True)
ap.add_argument("--from", dest="f0", type=int, default=0)
ap.add_argument("--to", dest="f1", type=int, default=10 ** 6)
ap.add_argument("--step", type=int, default=1)
ap.add_argument("--frames", default="")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--samples", type=int, default=24)
ap.add_argument("--photo", action="store_true")
A = ap.parse_args(F.argv())
PHOTO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "art", "hampi_photo.jpg")

# ------------------------------------------------------------------ the script: shots and lines (seconds)
SHOTS = [("peak", 5.2), ("found", 2.4), ("two", 10.4), ("step_in", 3.4), ("tunnel", 5.4), ("arrive", 5.0), ("same_place", 4.0),
         ("watcher", 5.8), ("wake", 3.6), ("ready", 5.4)]
LINES = [  # shot, start, end, who, words
    ("two", 0.5, 2.9, "Ana", "Him and his wife. At Hampi."),
    ("two", 3.2, 5.3, "Ash", "So that's where he ran."),
    ("two", 5.7, 8.0, "Ana", "What if only one of us comes back?"),
    ("two", 8.2, 10.2, "Ash", "Then don't let go of my hand."),
    ("same_place", 0.9, 3.7, "Ana", "This is where they stood."),
    ("watcher", 0.7, 5.2, "Man", "She loved the sunsets here. One of you can stay with her."),
    ("ready", 0.7, 2.5, "Ash", "We came together."),
    ("ready", 2.8, 4.7, "Ana", "We leave together."),
]
START, _t = {}, 0.0
for n, d in SHOTS:
    START[n] = (_t, d)
    _t += d
TOTAL = int(round(_t * F.FPS))
SLIP, CATCH = START["tunnel"][0] + 1.5, START["tunnel"][0] + 2.7   # their hands slip, and catch again
CHANGE = START["tunnel"][0] + 3.6                                   # the winter clothes turn into armour
LAND = START["arrive"][0]
WAKE = START["wake"][0] + 1.0

# ------------------------------------------------------------------ build
T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cam = F.setup((int(1280 * A.scale), int(720 * A.scale)), A.samples)
R = random.Random(12)
PEAK, TUNNEL, HAMPI = [], [], []
TX, HX = 300.0, 900.0        # the three sets stand far apart, so none lights another
T_, H_ = Vector((TX, 0, 0)), Vector((HX, 0, 0))


def keep(lst, *os_):
    lst += os_
    return os_[0]


def bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


# ---- Hampi, the game's own map
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(F.ASSETS, "places/hampi.glb"))
new = [o for o in bpy.data.objects if o not in before]
for o in new:
    if o.parent is None:
        o.location.x += HX
bpy.context.view_layer.update()
for o in new:
    if o.type == "MESH":
        if o.name.startswith("Awnings"):      # flat red sheets: fine from the game's camera, not from the ground
            bpy.data.objects.remove(o)
            continue
        keep(HAMPI, o)
CHARIOT = H_ + Vector((11, 14, 0))
for m in bpy.data.materials:
    if m.name.startswith(("MI_Granite", "MI_Temple_Stone", "MI_Gopuram_St", "MI_Gopuram_Sh")) and m.node_tree:   # grain for close-ups
        b, nt = bsdf(m), m.node_tree
        geo, nz, bp, ramp = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeTexNoise", "ShaderNodeBump", "ShaderNodeValToRGB"))
        nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = 3.2, 4.0
        bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = 0.55, 0.08
        c = b.inputs["Base Color"].default_value[:3]
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.32, 0.68
        ramp.color_ramp.elements[0].color = (*[v * 0.62 for v in c], 1)
        ramp.color_ramp.elements[1].color = (*[min(1, v * 1.15) for v in c], 1)
        nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
        nt.links.new(nz.outputs[0], bp.inputs["Height"])
        nt.links.new(bp.outputs[0], b.inputs["Normal"])
        nt.links.new(nz.outputs[0], ramp.inputs[0])
        nt.links.new(ramp.outputs[0], b.inputs["Base Color"])
bm = bmesh.new()   # the sunset: a glowing wall all round
bmesh.ops.create_cone(bm, cap_ends=False, segments=96, radius1=180, radius2=180, depth=170, matrix=Matrix.Translation((0, 0, 60)))
DUSK = keep(HAMPI, F.obj("Dusk", bm, F.sky_wall("DuskSky", (1.0, 0.46, 0.12), (0.72, 0.24, 0.24), (0.07, 0.07, 0.26), 0, 125, 1.0), True, H_))
bm = bmesh.new()
bmesh.ops.create_circle(bm, cap_ends=True, segments=64, radius=11)
sun_m = F.mat("SunDisc", (0, 0, 0), 1, emit=(1.0, 0.42, 0.10), strength=2.6)
sun_m["film_nofog"] = True
SUN = keep(HAMPI, F.obj("SunDisc", bm, sun_m))
SUN.visible_shadow = False
DUSK.visible_shadow = False
sun = keep(HAMPI, F.light("SUN", H_ + Vector((0, 60, 20)), 3.4, (1.0, 0.56, 0.26), 0.03, H_ + Vector((18, 0, 5))))
hfill = keep(HAMPI, F.light("AREA", H_ + Vector((8, 0, 4)), 90, (0.75, 0.60, 0.85), 4.0, CHARIOT))
hkey = keep(HAMPI, F.light("AREA", H_ + Vector((8, 0, 4)), 0, (1.0, 0.72, 0.5), 1.5, CHARIOT))
TORCHES = [keep(HAMPI, F.light("POINT", H_ + Vector((x, y, 3.0)), 60, (1.0, 0.5, 0.18), 0.2)) for x, y in ((8, 31), (-8, 31), (23, 8), (23, -8))]


def set_sun(at, r=1.0):
    """Put the sun disc somewhere far off and turn it to the camera."""
    SUN.location = at
    SUN.rotation_euler = (Vector(F.CAM_POS) - Vector(at)).to_track_quat("Z", "Y").to_euler()
    SUN.scale = (r, r, r)


CLIPS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Hit_Knockback", "Pistol_Idle_Loop", "Hit_Chest"]
HERO_SPOT = CHARIOT + Vector((-2.9, -11.5, 0))

if A.photo:      # the photo he dropped: the two of them at the stone chariot, on a bright evening years ago
    her = F.Actor("characters/ana.glb", ["Idle_Loop"], "Her")
    him = F.Actor("characters/ash.glb", ["Idle_Loop"], "Him")
    F.dress_cubbon(her, him, open_jacket=True)
    for o in her.objs + him.objs:
        if o.type == "MESH":
            for i, m in enumerate(o.data.materials):
                if "Hair" in m.name:
                    o.data.materials[i] = F.mat("BlackHair", (0.012, 0.010, 0.012), 0.5)
                elif m.name.startswith(("KurtaCotton", "MI_Ana_Kurta")):
                    o.data.materials[i] = F.mat("Marigold", (0.85, 0.42, 0.04), 0.8)
                elif m.name.startswith(("ScarfKnit", "MI_Ana_Scarf")):
                    o.data.materials[i] = F.mat("Rani", (0.55, 0.03, 0.22), 0.8)
                elif m.name.startswith(("MI_Ash_Jacket", "AshDenim")):
                    o.data.materials[i] = F.mat("White", (0.7, 0.68, 0.62), 0.8)
    S = CHARIOT + Vector((-2.4, -10.0, 0))
    for w, x in ((her, -0.24), (him, 0.24)):
        w.hide(False)
        w.place(S.x + x, S.y, 0.02, (0.25, 1))
        w.play("Idle_Loop", 0.4 + x)
        w.turn("Head", (0, 0, 1), -16 if w is her else 14)
    h = S + Vector((0, 0.05, 0.68))
    her.reach("r", h + Vector((-0.03, 0, 0)), 1.0, fingers=(0.2, 0.1, -1), palm=(1, 0, 0))
    him.reach("l", h + Vector((0.03, 0, 0)), 1.0, fingers=(-0.2, 0.1, -1), palm=(-1, 0, 0))
    F.sync(her)
    F.sync(him)
    DUSK.hide_render = True
    F.sky((0.50, 0.66, 0.92), 1.0)
    F.aim(cam, S + Vector((0.1, -3.1, 1.25)), S + Vector((0.9, 6, 1.95)), 34)
    set_sun(H_ + Vector((-60, 170, 40)), 0.8)
    sun.data.energy, sun.data.color = 5.0, (1.0, 0.8, 0.55)
    sun.rotation_euler = Vector((0.5, 1.0, -0.62)).to_track_quat("-Z", "Y").to_euler()
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = 720, 480
    sc.cycles.samples = 48
    os.makedirs(os.path.dirname(PHOTO), exist_ok=True)
    sc.render.filepath = PHOTO
    bpy.ops.render.render(write_still=True)
    raise SystemExit

ana = F.Actor("characters/ana_manali.glb", CLIPS, "Ana")
ash = F.Actor("characters/ash_manali.glb", CLIPS, "Ash")
man = F.Actor("characters/villain.glb", ["Idle_Loop", "Walk_Loop"], "Man")
F.dress(ana, ash, man)
ana2 = F.Actor("characters/ana_hampi.glb", CLIPS, "Ana2")
ash2 = F.Actor("characters/ash_hampi.glb", CLIPS, "Ash2")
guards = [F.Actor("characters/guardian.glb", ["Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop"], f"Guard{i}") for i in range(4)]
WHO = {"Ana": ana, "Ash": ash, "Man": man}
ALL = [ana, ash, man, ana2, ash2] + guards


def dress_hampi(a, b):
    """The Hampi film wardrobe: bronze armour over soft cloth, her red scarf stays."""
    red = F._knit("ScarfKnitH", (0.62, 0.03, 0.05), 90)
    F.drop(a, "Ana_Scarf")
    bronze = F.mat("Bronze", (0.62, 0.34, 0.12), 0.34, 0.85, bump=0.05, bump_scale=30, vary=0.12)
    for o in F.find(a, "Ana_Plate") + F.find(b, "Ash_Plate") + F.find(b, "Ash_Pauldron"):
        for i in range(len(o.data.materials)):
            o.data.materials[i] = bronze
        F.round_off(o, 0, thick=0.008)
    for p in ("Ana_KurtaBack", "Ana_KurtaFront", "Ana_KurtaHem", "Ana_KurtaSkirt"):
        F.drop(a, p)
    top = F.find(a, "Ana_Kurta")[0]
    cloth = F.mat("KurtaHampi", bsdf(top.data.materials[0]).inputs["Base Color"].default_value[:3], 0.9, bump=0.12, bump_scale=70)
    a.skirt = F.Skirt(a, top, cloth, F.mat("KurtaHampiGold", (0.72, 0.50, 0.18), 0.5))
    top.data.materials[0] = cloth
    F.round_off(top, 0, thick=0.004)
    nrm = [v.normal.copy() for v in top.data.vertices]      # keep the cotton under the breastplate
    for v, n in zip(top.data.vertices, nrm):
        if abs(v.co.x) < 0.16:
            v.co -= n * 0.016 * F.smooth(0.74, 0.80, v.co.z)
    F.round_off(F.find(b, "Ash_Tunic")[0], 0, thick=0.004)
    F.neck_wrap(a, "AnaScarfH1", red, 0.096, 0.004, 0.030, 0.027, "spine_03", 0.10, 3, -0.018, 1.06, 1.0)
    F.neck_wrap(a, "AnaScarfH2", red, 0.080, 0.036, 0.026, 0.023, "neck_01", 0.12, 8, -0.014, 1.03, 1.0)
    for m in bpy.data.materials:
        if m.name.startswith(("MI_Ana_Shoes", "MI_Ash_Shoes")):      # leather boots, as in the Manali wardrobe
            q = bsdf(m)
            for l in list(q.inputs["Base Color"].links):
                m.node_tree.links.remove(l)
            q.inputs["Base Color"].default_value = (0.075, 0.035, 0.02, 1)
    a.face = F.Face(a, (0.36, 0.17, 0.09))
    b.face = F.Face(b, (0.42, 0.21, 0.11))


dress_hampi(ana2, ash2)
STONE_M = F.mat("CurseStone", (0.20, 0.17, 0.16), 0.9, bump=0.6, bump_scale=14, vary=0.3)
CRACK_M = F.mat("CurseCrack", (0, 0, 0), 1, emit=(0.35, 1.0, 0.35), strength=5)
for i, (bone, k, s) in enumerate((("upperarm_l", 0.05, .085), ("upperarm_l", 0.5, .078), ("lowerarm_l", 0.05, .072), ("lowerarm_l", 0.5, .066), ("lowerarm_l", 0.85, .056),
                                  ("clavicle_l", 0.8, .085), ("neck_01", 0.2, .060))):   # stone has started to climb his left arm
    B = man.arm.data.bones[bone]
    c = B.head_local.lerp(B.tail_local, 0.0)
    nxt = {"upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "clavicle_l": "upperarm_l", "neck_01": "Head"}[bone]
    c = B.head_local.lerp(man.arm.data.bones[nxt].head_local, k)
    o = F.rock(f"ArmStone{i}", 300 + i, (s * 1.05, s, s), STONE_M, 2, 0.45, True)
    o.data.transform(Matrix.Translation(c + (Vector((0.06, 0.02, 0.0)) if bone == "neck_01" else Vector())))
    F.carry(man, o, bone)
CARVED = F.mat("CarvedStone", (0.33, 0.27, 0.22), 0.9, bump=0.5, bump_scale=9, vary=0.25)
GEYE = []
for g in guards:
    em = F.mat(g.name + "Eye", (0.02, 0.03, 0.02), 0.3, emit=(0.30, 1.0, 0.35), strength=0.0)
    GEYE.append(em)
    for o in g.meshes:
        for i, m in enumerate(o.data.materials):
            if "Eyes" in m.name:
                o.data.materials[i] = em
            else:
                o.data.materials[i] = STONE_M if "Stone" in m.name else CARVED
    c, d = F._box_of(F.find(g, "Eyes")[0])      # the helmet hides the game's eyes from below: light its eye slots
    helm = [v.co for o in F.find(g, "Guardian_Helm") for v in o.data.vertices]
    for s in (1, -1):
        c.y = min(v.y for v in helm if abs(v.x - s * 0.031) < 0.022 and abs(v.z - c.z) < 0.022) + 0.024
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=1, matrix=Matrix.Translation((s * 0.031, c.y - 0.030, c.z)) @ Matrix.Diagonal((0.015, 0.018, 0.0075, 1)))
        F.carry(g, F.obj(g.name + "Glow", bm, em, True), "Head")

# ---- the photo
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=8, y_segments=6, size=0.5)
uv = bm.loops.layers.uv.new("UV")
for f in bm.faces:
    for l in f.loops:
        l[uv].uv = (l.vert.co.x + 0.5, l.vert.co.y + 0.5)
for v in bm.verts:
    x, y = v.co.x, v.co.y
    v.co = Vector((x * 0.19, y * 0.135, 0.10 * (x * x) * 0.19 + (0.02 if x > .3 and y > .3 else 0)))
pm = F.mat("Photo", (1, 1, 1), 0.45)
nt = pm.node_tree
tc, mp, tx, tc2, sep = (nt.nodes.new(k) for k in ("ShaderNodeTexCoord", "ShaderNodeMapping", "ShaderNodeTexImage", "ShaderNodeSeparateXYZ", "ShaderNodeMixRGB"))
tx.image = bpy.data.images.load(PHOTO)
tx.extension = "CLIP"      # outside the picture: the white border
mp.inputs["Scale"].default_value = (1.12, 1.16, 1)
mp.inputs["Location"].default_value = (-0.06, -0.08, 0)
nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
nt.links.new(mp.outputs[0], tx.inputs["Vector"])
sep.inputs[1].default_value = (0.86, 0.82, 0.74, 1)
nt.links.new(tx.outputs["Alpha"], sep.inputs[0])
nt.links.new(tx.outputs["Color"], sep.inputs[2])
gb, back = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeMixRGB")      # blank paper on the back
back.inputs[2].default_value = (0.62, 0.50, 0.34, 1)
nt.links.new(gb.outputs["Backfacing"], back.inputs[0])
nt.links.new(sep.outputs[0], back.inputs[1])
nt.links.new(back.outputs[0], bsdf(pm).inputs["Base Color"])
nt.links.new(back.outputs[0], bsdf(pm).inputs["Emission Color"])
bsdf(pm).inputs["Emission Strength"].default_value = 0.35
PIC = F.obj("Photo", bm, pm, True)


# ---- the portal
def swirl(name, twist, scale, tunnel=False):
    """Glowing curse light that turns: noise wound round the axis. Returns the material and its dials."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m["film_nofog"] = True
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    nt.nodes.remove(nt.nodes["Principled BSDF"])

    def math_(op, a, b=None, c=None):
        n = N("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                L(v, n.inputs[i])
        return n.outputs[0]

    tm, warm, open_ = N("ShaderNodeValue"), N("ShaderNodeValue"), N("ShaderNodeValue")
    open_.outputs[0].default_value = 1.0
    tc, ln, sp = N("ShaderNodeTexCoord"), N("ShaderNodeVectorMath"), N("ShaderNodeSeparateXYZ")
    ln.operation = "LENGTH"
    L(tc.outputs["Object"], ln.inputs[0])
    L(tc.outputs["Object"], sp.inputs[0])
    r = ln.outputs["Value"]
    along = sp.outputs["Z"]
    rot = N("ShaderNodeVectorRotate")
    rot.rotation_type = "Z_AXIS"
    L(tc.outputs["Object"], rot.inputs["Vector"])
    L(math_("ADD", math_("MULTIPLY", along if tunnel else r, twist), math_("MULTIPLY", tm.outputs[0], 0.9 if tunnel else 1.5)), rot.inputs["Angle"])
    mp = N("ShaderNodeMapping")
    L(rot.outputs[0], mp.inputs["Vector"])
    mp.inputs["Scale"].default_value = (scale, scale, scale * 0.05 if tunnel else scale)
    cb = N("ShaderNodeCombineXYZ")
    L(math_("MULTIPLY", tm.outputs[0], 1.6 if tunnel else 0.35), cb.inputs[2])
    L(cb.outputs[0], mp.inputs["Location"])
    nz = N("ShaderNodeTexNoise")
    nz.inputs["Detail"].default_value, nz.inputs["Distortion"].default_value = 3.0, 0.6
    L(mp.outputs[0], nz.inputs["Vector"])
    ramps = []
    for cols in (((0.04, 0.0, 0.10), (0.30, 0.05, 0.85), (0.05, 0.85, 0.32), (0.35, 1.0, 0.50)), ((0.16, 0.03, 0.02), (0.75, 0.16, 0.08), (1.0, 0.48, 0.10), (1.0, 0.72, 0.30))):
        rp = N("ShaderNodeValToRGB")
        e = rp.color_ramp.elements
        e[0].position, e[0].color = 0.30, (*cols[0], 1)
        e[1].position, e[1].color = 0.74, (*cols[3], 1)
        e.new(0.45).color = (*cols[1], 1)
        e.new(0.58).color = (*cols[2], 1)
        L(nz.outputs[0], rp.inputs[0])
        ramps.append(rp.outputs[0])
    mx = N("ShaderNodeMixRGB")
    L(ramps[0], mx.inputs[1])
    L(ramps[1], mx.inputs[2])
    em = N("ShaderNodeEmission")
    L(mx.outputs[0], em.inputs[0])
    if tunnel:
        L(warm.outputs[0], mx.inputs[0])
        em.inputs[1].default_value = 0.6
        L(em.outputs[0], out.inputs["Surface"])
    else:       # a glimpse of the dusk on the other side, and a ragged burning rim
        gold = N("ShaderNodeMapRange")
        gold.inputs[1].default_value, gold.inputs[2].default_value, gold.inputs[3].default_value, gold.inputs[4].default_value = 0.10, 0.55, 1.0, 0.0
        L(r, gold.inputs[0])
        L(gold.outputs[0], mx.inputs[0])
        edge = math_("ADD", r, math_("MULTIPLY", math_("SUBTRACT", nz.outputs[0], 0.5), 0.55))
        rim = N("ShaderNodeMapRange")
        rim.inputs[1].default_value, rim.inputs[2].default_value, rim.inputs[3].default_value, rim.inputs[4].default_value = 0.62, 0.92, 0.62, 2.4
        L(edge, rim.inputs[0])
        L(rim.outputs[0], em.inputs[1])
        al = N("ShaderNodeMapRange")
        al.inputs[1].default_value, al.inputs[2].default_value, al.inputs[3].default_value, al.inputs[4].default_value = 0.90, 0.97, 1.0, 0.0
        L(edge, al.inputs[0])
        tr, ms = N("ShaderNodeBsdfTransparent"), N("ShaderNodeMixShader")
        L(al.outputs[0], ms.inputs[0])
        L(tr.outputs[0], ms.inputs[1])
        L(em.outputs[0], ms.inputs[2])
        L(ms.outputs[0], out.inputs["Surface"])
    return m, tm.outputs[0], warm.outputs[0], em


PM, PT, _, _ = swirl("PortalLight", 4.2, 2.6)
GATE = Vector((0, 6.0, 1.55))
bm = bmesh.new()
bmesh.ops.create_circle(bm, cap_ends=True, segments=96, radius=1.0)
DISC = keep(PEAK, F.obj("PortalDisc", bm, PM))
DISC.location, DISC.rotation_euler, DISC.scale = GATE, (math.pi / 2, 0, 0), (1.75, 1.75, 1.75)
DISC.visible_shadow = False
pg = keep(PEAK, F.light("POINT", GATE + Vector((-0.7, -0.6, 0.3)), 260, (0.12, 1.0, 0.42), 0.8))
pp = keep(PEAK, F.light("POINT", GATE + Vector((0.8, -0.6, 0.5)), 260, (0.50, 0.12, 1.0), 0.8))
rk = F.mat("PeakRock", (0.17, 0.18, 0.22), 0.9, bump=0.7, bump_scale=2.2, vary=0.35)
BITS = []
for i in range(34):      # stones it has torn out of the peak, circling it
    s = R.uniform(0.03, 0.13)
    BITS.append((keep(PEAK, F.rock(f"Bit{i}", i, (s, s * .8, s * .9), rk, 1, 0.4)), R.uniform(0, math.tau), R.uniform(1.72, 2.5), R.uniform(0.35, 0.9), R.uniform(-.4, .4)))

# ---- the peak
snow_m = F.mat("PeakSnow", (0.78, 0.84, 0.94), 0.75, bump=0.35, bump_scale=3.0)


def ground_h(x, y):
    d = math.hypot(x * 0.9, y - 1)
    return 0.06 * noise.noise(Vector((x * .6, y * .6, 0))) * smooth(1.2, 3, abs(x)) + 0.35 * smooth(3, 7, abs(x)) * (0.6 + noise.noise(Vector((x * .3, y * .3, 5)))) - 9 * smooth(8, 26, d) ** 1.4


bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=160, y_segments=160, size=34)
for v in bm.verts:
    v.co.z = ground_h(v.co.x, v.co.y)
keep(PEAK, F.obj("Summit", bm, snow_m, True))
bm = bmesh.new()       # a sea of cloud below
bmesh.ops.create_grid(bm, x_segments=120, y_segments=120, size=190)
for v in bm.verts:
    q = v.co * 0.045
    v.co.z = -8.5 + 3.2 * noise.noise(Vector((q.x, q.y, 1))) + 1.3 * noise.noise(Vector((q.x * 2.7, q.y * 2.7, 4)))
cl = F.mat("CloudSea", (0.62, 0.68, 0.85), 1.0, emit=(0.10, 0.13, 0.27), strength=0.7)
keep(PEAK, F.obj("CloudSea", bm, cl, True))
pk = F.mat("FarPeak", (0.40, 0.45, 0.62), 0.9, vary=0.45, bump_scale=0.10, emit=(0.06, 0.08, 0.20), strength=0.4)
for i, (a, d, w, h) in enumerate(((50, 105, 34, 34), (72, 135, 44, 52), (97, 150, 50, 60), (118, 120, 36, 38), (138, 110, 40, 44), (30, 120, 40, 38), (158, 115, 38, 36))):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=28, radius1=1, radius2=0.0, depth=1)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=5, use_grid_fill=True)
    for v in bm.verts:
        k = 0.5 - v.co.z
        n = noise.noise(Vector((v.co.x * 2.6 + i * 9, v.co.y * 2.6, v.co.z * 2.4))) + 0.5 * noise.noise(Vector((v.co.x * 6 + i, v.co.y * 6, v.co.z * 5)))
        v.co = Vector((v.co.x * w * (1 + .35 * n), v.co.y * w * (1 + .35 * n), (0.5 + v.co.z) * h * (1 + 0.12 * n * k) - 16))
    keep(PEAK, F.obj("FarPeak", bm, pk, False, (math.cos(math.radians(a)) * d, math.sin(math.radians(a)) * d, 0)))
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=False, segments=96, radius1=230, radius2=230, depth=260, matrix=Matrix.Translation((0, 0, 90)))
DAWN = keep(PEAK, F.obj("Dawn", bm, F.sky_wall("DawnSky", (0.62, 0.30, 0.34), (0.13, 0.14, 0.36), (0.015, 0.03, 0.12), -14, 110, 0.8), True))
DAWN.visible_shadow = False
st = F.mat("Star", (0, 0, 0), 1, emit=(0.8, 0.88, 1.0), strength=3.0)
st["film_nofog"] = True
bm = bmesh.new()
for i in range(320):
    a, e = R.uniform(0, math.tau), R.uniform(0.22, 1.3)
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=R.uniform(0.10, 0.27), matrix=Matrix.Translation((math.cos(a) * math.cos(e) * 200, math.sin(a) * math.cos(e) * 200, math.sin(e) * 200)))
keep(PEAK, F.obj("Stars", bm, st))
for i, (x, y, s) in enumerate(((-3.4, 6.6, 1.3), (3.5, 6.9, 1.5), (-5.2, 4.2, 1.1), (5.6, 3.6, 1.2), (-2.5, 7.6, .8), (2.4, 7.8, .9), (-6.5, 8, 1.8), (6.8, 7.6, 1.9))):
    keep(PEAK, F.rock(f"Crag{i}", 40 + i, (s, s * .8, s * 1.15), rk, 4, 0.45, True, (x, y, ground_h(x, y) + s * .1)))
    keep(PEAK, F.rock(f"CragCap{i}", 40 + i, (s * .98, s * .78, s * 1.13), snow_m, 4, 0.45, True, (x, y, ground_h(x, y) + s * .19)))
bm = bmesh.new()       # broken ice from the fight, and the masked man's footprints
ICE = F.ice_mat("Ice", 0.55)
for i, (x, y, h) in enumerate(((-2.1, 3.4, .7), (2.3, 2.6, .8), (-1.7, 1.0, .35), (2.8, 5.2, 1.1), (-2.9, 5.0, 1.0))):
    for k in range(3):
        o = keep(PEAK, F.shard(f"Spike{i}{k}", i * 5 + k, (0.20, 0.17, h * (1 - k * .25)), ICE, (x + k * .2 - .15, y + k * .12, h * .25)))
        o.rotation_euler = (R.uniform(-.4, .4), R.uniform(-.5, .5), R.uniform(0, 3))
for i, (x, y, z, s) in enumerate(((0.285, 3.26, -.012, .052), (0.33, 3.29, -.016, .045), (0.455, 3.13, -.020, .050), (0.18, 3.05, -.03, .07), (0.56, 3.33, -.03, .08), (0.40, 3.42, -.03, .07))):      # snow over the corners of the photo
    keep(PEAK, F.rock(f"Drift{i}", 70 + i, (s * 1.5, s, s * .55), snow_m, 4, 0.18, False, (x, y, ground_h(.35, 3.2) + z + .012)))
wood = F.mat("Wood", (0.20, 0.11, 0.055), 0.9, bump=0.6, bump_scale=14, vary=0.4)
FLAGS = []
for (x, y, h), (x2, y2, h2) in (((-4.4, 2.0, 2.6), (-3.3, 6.6, 2.4)), ((4.5, 1.6, 2.5), (3.6, 6.8, 2.7))):      # torn flags on the peak
    bm = bmesh.new()
    F.tube(bm, [(x, y, -.3), (x, y, h)], 0.035, 7)
    keep(PEAK, F.obj("Pole", bm, wood))
    a, b = Vector((x, y, h - .05)), Vector((x2, y2, h2 - .9))
    pts = [a.lerp(b, i / 12) - Vector((0, 0, math.sin(i / 12 * math.pi) * .4)) for i in range(13)]
    for i, p in enumerate(pts[:-1]):
        if i in (4, 9):
            continue
        me = bpy.data.meshes.new("Flag")
        me.from_pydata([(0, 0, 0)] * 8, [], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6)])
        c = [(0.06, 0.2, 0.75), (0.9, 0.9, 0.9), (0.75, 0.04, 0.05), (0.05, 0.45, 0.14), (0.9, 0.66, 0.05)][i % 5]
        me.materials.append(bpy.data.materials.get(f"Flag{i % 5}") or F.mat(f"Flag{i % 5}", c, 0.85, emit=c, strength=0.04))
        o = bpy.data.objects.new("Flag", me)
        bpy.context.scene.collection.objects.link(o)
        FLAGS.append((keep(PEAK, o), p, pts[i + 1], R.uniform(0, 6)))
moon = keep(PEAK, F.light("SUN", (0, 0, 10), 0.7, (0.55, 0.7, 1.0), 0.05))
moon.rotation_euler = (math.radians(50), 0, math.radians(-40))
pfill = keep(PEAK, F.light("AREA", (0, -3, 3), 0, (0.6, 0.72, 1.0), 1.4, (0, 0, 1)))

# ---- inside the portal
TM, TT, TW, TE = swirl("TunnelLight", 0.16, 0.85, True)
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=False, segments=72, radius1=3.4, radius2=3.4, depth=90)
bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 1], cuts=12)
TUBE = keep(TUNNEL, F.obj("Tube", bm, TM, True, T_ + Vector((0, 40, 0))))
TUBE.rotation_euler = (math.pi / 2, 0, 0)
endm = F.mat("TunnelEnd", (0, 0, 0), 1, emit=(0.35, 0.95, 0.55), strength=2.2)
endm["film_nofog"] = True
bm = bmesh.new()
bmesh.ops.create_circle(bm, cap_ends=True, segments=48, radius=3.5)
o = keep(TUNNEL, F.obj("TubeEnd", bm, endm, False, T_ + Vector((0, 84, 0))))
o.rotation_euler = (math.pi / 2, 0, 0)
tkey = keep(TUNNEL, F.light("AREA", T_ + Vector((1.2, -2.6, 1.2)), 70, (0.6, 1.0, 0.75), 1.6, T_))
trim1 = keep(TUNNEL, F.light("POINT", T_ + Vector((-1.6, 1.3, 0.9)), 90, (0.5, 0.15, 1.0), 0.4))
trim2 = keep(TUNNEL, F.light("POINT", T_ + Vector((1.6, 1.3, 0.6)), 90, (0.12, 1.0, 0.42), 0.4))

# ---- Hampi extras: his boulder, blowing sand, the light of the portal closing behind them
ROCK = H_ + Vector((-13.0, 16.0, 0))
gm = next(m for m in bpy.data.materials if m.name.startswith("MI_Granite"))
for i, (x, y, z, s) in enumerate(((0, 0, 0.8, (2.8, 2.5, 2.4)), (-2.6, 1.2, .5, (2.3, 2.1, 1.7)), (2.5, .8, .4, (2.1, 1.9, 1.5)))):
    keep(HAMPI, F.rock(f"Throne{i}", 90 + i, s, gm, 4, 0.20, True, ROCK + Vector((x, y, z))))
plight = keep(HAMPI, F.light("POINT", HERO_SPOT + Vector((0, -2.6, 1.4)), 0, (0.3, 1.0, 0.5), 0.6))
snow = F.Snow(900, (13, 13, 8), 0.012, 3)
sand = F.Snow(1000, (12, 12, 6), 0.006, 8, 0.25)
sb = bsdf(sand.me.materials[0])
sb.inputs["Base Color"].default_value = (0.85, 0.55, 0.28, 1)
sb.inputs["Emission Color"].default_value = (1.0, 0.55, 0.22, 1)
DUST = [F.Burst(f"Grit{i}", 26, H_ + Vector((25.0, y, 1.3)), WAKE + 0.12 * i, STONE_M, 0.5, 0.3, 0.018, 20 + i, 0.25) for i, y in enumerate((5.0, 7.6, 10.2))]
for b in DUST:
    HAMPI += b.o

F.fog_all()
F.cheap_light()
print("built", round(time.time() - T0, 1), "s", TOTAL, "frames", flush=True)


# ------------------------------------------------------------------ acting helpers
def talk(who, t, on, amp=2.0):
    if on:
        who.turn("Head", (1, 0, 0), amp * math.sin(t * 7.5) * (0.6 + 0.4 * math.sin(t * 2.3)))
        who.turn("Head", (0, 1, 0), amp * 0.6 * math.sin(t * 3.7))


def speaking(name, shot, u):
    return any(s == shot and w == name and a <= u <= b for s, a, b, w, _ in LINES)


def show(lst, on):
    for o in lst:
        o.hide_render = not on


def hold_hands(l, r, at, d, k=1.0):
    """l's left hand meets r's right hand (they face away along d, l on the right-hand side of the picture)."""
    at, d = Vector(at), Vector(d).normalized()
    side = Vector((-d.y, d.x, 0))      # to the left of someone facing d
    l.reach("l", at - side * 0.028, k, fingers=(side.x * .2 + d.x * .15, side.y * .2 + d.y * .15, -1), palm=side)
    r.reach("r", at + side * 0.028, k, fingers=(-side.x * .2 + d.x * .15, -side.y * .2 + d.y * .15, -1), palm=-side)


def put_photo(at, normal, up, s=1.0):
    n, u = Vector(normal).normalized(), Vector(up)
    x = u.cross(n).normalized()
    y = n.cross(x)
    PIC.matrix_world = Matrix.Translation(at) @ Matrix((x, y, n)).transposed().to_4x4() @ Matrix.Scale(s, 4)
    PIC.hide_render = False


def aim_light(l, at, to, energy, color=None):
    l.location = at
    l.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    l.data.energy = energy
    if color:
        l.data.color = color


def fly(who, t, dx, ph, reach_side, spread):
    """Falling through the light, face to the camera."""
    who.hide(False)
    who.place(TX + dx, 0.0 + 0.10 * math.sin(t * 1.3 + ph), -0.95 + 0.07 * math.sin(t * 1.9 + ph), (0, -1))
    who.arm.rotation_euler = (0.42 + 0.05 * math.sin(t * 1.7 + ph), 0.14 * math.sin(t * 1.1 + ph) + (0.10 if dx > 0 else -0.10) * spread, who.arm.rotation_euler[2])
    who.play("Idle_Loop", t * 0.5 + ph)
    for sd, s in (("l", 1), ("r", -1)):
        q = math.sin(t * 2.2 + ph + s)
        who.turn(f"thigh_{sd}", (1, 0, 0), 14 + 9 * q)
        who.turn(f"calf_{sd}", (1, 0, 0), 26 + 12 * q)
    who.turn("Head", (1, 0, 0), -16)
    free = "r" if reach_side == "l" else "l"
    s = 1 if free == "l" else -1
    who.reach(free, who.head("spine_03") + Vector((s * 0.44, 0.06, 0.16 + 0.07 * math.sin(t * 2.7 + ph))), 1.0, fingers=(s, -.1, .4), palm=(0, -1, -.3))
    who.open_hand(free, 0.7)


# ------------------------------------------------------------------ the scene as a function of time
def stage(t):
    name, u = SHOTS[-1][0], 0.0
    for n, d in SHOTS:
        if t < START[n][0] + d - 1e-6:
            name, u = n, t - START[n][0]
            break
    peak = name in ("peak", "found", "two", "step_in")
    hampi = not peak and name != "tunnel"
    show(PEAK, peak)
    show(TUNNEL, name == "tunnel")
    show(HAMPI, hampi)
    snow.o.hide_render, sand.o.hide_render = hampi, peak
    PIC.hide_render = True
    for w in ALL:
        w.hide(True)
    armour = hampi or t >= CHANGE
    a, b = (ana2, ash2) if armour else (ana, ash)
    WHO["Ana"], WHO["Ash"] = a, b
    s1, s2 = speaking("Ana", name, u), speaking("Ash", name, u)

    if peak:
        F.sky((0.05, 0.08, 0.20), 0.9)
        F.set_fog((0.10, 0.13, 0.28), 0.006, 6.0)
        PT.default_value = t
        fl = 0.88 + 0.12 * math.sin(t * 5.1) * math.sin(t * 3.3 + 1)
        pg.data.energy, pp.data.energy = 230 * fl, 270 * (1.75 - fl)
        pull = smooth(START["step_in"][0], START["step_in"][0] + 3, t)
        g = 1.75 * (1 + 0.015 * math.sin(t * 2.1)) * (1 + 0.12 * pull)
        DISC.scale = (g, g, g)
        for o, an, rad, v, y in BITS:
            q = an - t * v
            o.location = GATE + Vector((math.cos(q) * rad, y - .05, math.sin(q) * rad))
            o.rotation_euler = (t * v * 2, an + t, 0)
            if o.location.z < 0.06:
                o.hide_render = True
        for o, p, q, ph in FLAGS:
            d = (q - p) * 0.86
            co = []
            for r_ in range(4):
                k = r_ / 3
                off = Vector((0.05 * k * math.sin(t * 4 + ph + k * 3), 0.20 * k + 0.05 * k * math.sin(t * 5 + ph + k * 4), -0.30 * k))   # the portal pulls them in
                co += list(p + off) + list(p + d + off)
            o.data.vertices.foreach_set("co", co)
            o.data.update()
        pfill.data.energy = 0
        if name == "peak":       # small in a big quiet place, walking up to the light
            y = -5.2 + 0.72 * u
            for w, x, ph in ((a, 0.30, 0.0), (b, -0.30, 0.42)):
                w.hide(False)
                w.place(x, y, ground_h(x, y) + .01, (0, 1))
                w.play("Walk_Loop", (t + ph) * 0.80)
                w.face.set(t)
            hold_hands(a, b, (0.0, y + .02, 0.67), (0, 1))
            k = smooth(0, 6, u)
            F.aim(cam, (mix(1.9, 1.3, k), mix(-11.6, -10.2, k), mix(1.9, 1.35, k)), (0.0, 4, mix(2.5, 1.9, k)), 30, None, t=t)
        elif name == "found":    # the photo in the snow, in the portal's light
            P = Vector((0.35, 3.2, 0.03 + ground_h(.35, 3.2)))
            put_photo(P + Vector((0, 0, -0.022)), (0.07, -0.10, 0.99), (0.35, 1, 0.12))
            aim_light(pfill, P + Vector((-0.8, -0.9, 1.1)), P, 1.6, (0.7, 0.8, 1.0))
            k = smooth(0, 2.6, u)
            F.aim(cam, P + Vector((mix(0.08, 0.02, k), mix(-0.44, -0.30, k), mix(0.42, 0.30, k))), P + Vector((0, 0.01, 0.04)), 40, P, 2.8, t=t)
        elif name == "two":
            lk = smooth(5.3, 6.2, u)      # from the photo to each other
            S = Vector((0, 3.4, 0.0))
            for w, x, f in ((a, -0.25, (0.10, -1)), (b, 0.27, (-0.16, -1))):
                w.hide(False)
                w.place(x, S.y, 0.0, f)
                w.play("Idle_Loop", t * 0.8 + x)
            down = smooth(7.8, 8.8, u)
            a.turn("Head", (1, 0, 0), mix(17, 3, lk))
            b.turn("Head", (1, 0, 0), mix(15, 5, lk))
            a.turn("Head", (0, 0, 1), 6 + 30 * lk)
            b.turn("Head", (0, 0, 1), -14 - 18 * lk)
            b.turn("spine_01", (0, 1, 0), -3)
            talk(a, t, s1)
            talk(b, t, s2)
            a.face.set(t, worry=0.5 + 0.4 * lk, look=(8 * lk, -9 * (1 - lk)), seed=0.6)
            b.face.set(t, worry=0.45, look=(-9 * lk - 4, -9 * (1 - lk)), smile=0.6 * smooth(8.6, 9.6, u), seed=1.9)
            H = Vector((-0.20, S.y - 0.33, mix(0.80, 0.70, smooth(5.0, 6.0, u))))
            a.reach("r", H, 1.0, fingers=(0.55, -0.25, 0.75), palm=(0.1, 0.9, 0.2))
            put_photo(a.head("hand_r") + Vector((0.075, 0.0, 0.10)), (0.05, 0.80, 0.62), (0, -0.62, 0.8))
            m = Vector((0.02, S.y - 0.21, 0.70))
            hh = smooth(8.0, 8.9, u)
            a.reach("l", m + Vector((-0.03, 0, 0)), smooth(5.6, 6.6, u), fingers=(0.35, -0.5, -0.7), palm=(1, 0, 0))
            b.reach("r", m + Vector((0.035, 0, 0.01)), hh, fingers=(-0.35, -0.5, -0.7), palm=(-1, 0, 0))
            aim_light(pfill, (0.9, S.y - 2.4, 1.9), (0, S.y, 1.1), 62, (1.0, 0.80, 0.66))
            k = u / 10.4
            F.aim(cam, (mix(0.45, 0.20, k), S.y - mix(2.45, 2.15, k), mix(1.20, 1.17, k)), (-0.13, S.y, mix(1.18, 1.21, k)), 40, (0, S.y - .1, 1.2), 2.2, t=t)
        else:                    # hand in hand into the light
            y = 3.5 + 2.55 * smooth(0.2, 3.3, u) ** 1.1
            for w, x, ph in ((a, 0.28, 0.0), (b, -0.28, 0.42)):
                w.hide(False)
                w.place(x, y, 0.02 + 0.25 * smooth(5.3, 5.9, y), (0, 1))
                w.play("Walk_Loop", (t + ph) * 0.95)
                w.face.set(t)
            a.turn("Head", (0, 0, 1), 26 * smooth(.3, .8, u) * (1 - smooth(1.5, 2.1, u)))
            b.turn("Head", (0, 0, 1), -26 * smooth(.6, 1.1, u) * (1 - smooth(1.6, 2.2, u)))
            hold_hands(a, b, (0.0, y + .02, 0.69), (0, 1))
            near = 1 - 0.75 * smooth(4.2, 5.4, y)      # the lamps stand in front of the disc: dim them as the two walk past
            pg.data.energy *= near
            pp.data.energy *= near
            aim_light(pfill, (1.0, 0.6, 2.4), (0, y, 1.0), 14)
            k = smooth(0, 3.4, u)
            F.aim(cam, (mix(0.5, 0.15, k), mix(0.7, 2.6, k), mix(1.05, 1.2, k)), (0, 6, mix(1.35, 1.5, k)), 31, (0, y, 1.0), 4.0, shake=0.010 * pull, t=t)
        snow.update(t, (cam.location.x, cam.location.y + 4, 2.2), (0.10, 0.9 + 1.6 * pull, -0.28), 0.010 + 0.02 * pull)

    elif name == "tunnel":
        warm = smooth(CHANGE - 0.9, CHANGE + 0.5, t)
        TT.default_value = t
        TW.default_value = warm
        TE.inputs[1].default_value = 0.55 + 0.25 * warm
        bsdf(endm).inputs["Emission Color"].default_value = (*[mix(p, q, warm) for p, q in zip((0.25, 0.75, 0.5), (1.0, 0.62, 0.25))], 1)
        F.sky((0.05, 0.06, 0.10), 0.6)
        F.set_fog((0.1, 0.2, 0.15), 0.0, 5)
        away = smooth(SLIP, SLIP + 0.5, t) * (1 - smooth(CATCH - 0.55, CATCH, t))
        gap = 0.36 + 0.34 * away
        fly(a, t, -gap, 0.0, "l", 1 + away)
        fly(b, t, gap, 1.7, "r", 1 + away)
        mid = (a.head("upperarm_l") + b.head("upperarm_r")) / 2 + Vector((0, -0.16, 0.10 - 0.02 * math.sin(t * 2)))
        tug = away * 0.06
        a.reach("l", mid + Vector((-0.045 - tug, 0, 0)), 1.0, fingers=(1, -.15, .1), palm=(0, 0, -1))
        b.reach("r", mid + Vector((0.045 + tug, 0, 0.022)), 1.0, fingers=(-1, -.15, -.05), palm=(0, 0, -1))
        if away > 0.1:
            a.open_hand("l", away)
            b.open_hand("r", away)
        for w, s in ((a, 1), (b, -1)):
            w.turn("Head", (0, 0, 1), s * (12 + 22 * away))
            w.face.set(t, worry=0.6 + 0.4 * away, look=(s * 8, -3), seed=0.9 + s)
        fl = 0.85 + 0.15 * math.sin(t * 9)
        flash = math.exp(-((t - CHANGE) / 0.22) ** 2)
        tkey.data.color = tuple(mix(p, q, warm) for p, q in zip((0.62, 1.0, 0.78), (1.0, 0.75, 0.48)))
        tkey.data.energy = 60 + 260 * flash
        trim1.data.energy, trim2.data.energy = 110 * fl, 110 * (1.7 - fl)
        trim2.data.color = tuple(mix(p, q, warm) for p, q in zip((0.12, 1.0, 0.42), (1.0, 0.5, 0.15)))
        k = smooth(0, 5.6, u)
        push = smooth(SLIP - .2, SLIP + .5, t) * (1 - smooth(CATCH + .1, CATCH + .8, t))
        F.aim(cam, T_ + Vector((0.12, mix(-3.0, -2.55, push), mix(0.25, 0.10, k))), T_ + Vector((0, 0, mix(0.10, 0.18, push))), mix(30, 34, push), None, shake=0.012 + 0.02 * away, t=t, roll=mix(-9, 8, k))
        w1 = 1 - warm
        snow.o.hide_render, sand.o.hide_render = w1 < 0.05, warm < 0.05
        snow.update(t, T_ + Vector((0, 3, 0)), (0.0, 7.5, 0.3), 0.012, keep=lambda x, y, z: math.hypot(x - TX, z) < 3.2 and (x * 7.3 + z * 3.1) % 1 < w1)
        sand.update(t, T_ + Vector((0, 2, 0)), (0.0, 7.5, 0.3), 0.016, keep=lambda x, y, z: math.hypot(x - TX, z) < 3.2)

    else:
        F.sky((0.30, 0.27, 0.42), 1.0)
        F.set_fog((0.80, 0.42, 0.25), 0.0030, 12.0)
        sun.rotation_euler = Vector((0.95, 0.22, -0.52)).to_track_quat("-Z", "Y").to_euler()
        sun.data.energy = 5.0
        sun.data.color = (1.0, 0.55, 0.26)
        hfill.data.energy = hkey.data.energy = 0
        plight.data.energy = 0
        for i, l in enumerate(TORCHES):
            l.data.energy = 60 * (0.85 + 0.15 * math.sin(t * 9 + i * 2))
        for i, em in enumerate(GEYE):
            bsdf(em).inputs["Emission Strength"].default_value = 0
        for d in DUST:
            d.update(t)
        S = HERO_SPOT
        D = Vector((0.22, 1.0, 0)).normalized()          # they face the chariot
        if name == "arrive":      # the same picture as the photo: two people, hand in hand, before the stone chariot
            step = smooth(0.0, 1.3, u)
            y = -0.9 + 0.9 * step
            for w, x, ph in ((a, 0.29, 0.0), (b, -0.29, 0.42)):
                w.hide(False)
                w.place(S.x + x, S.y + y, 0.02, D)
                w.play("Walk_Loop", (u + ph) * 0.9, True, "Idle_Loop", smooth(0.9, 1.5, u), t + x)
                w.turn("Head", (1, 0, 0), -10 * smooth(1.6, 2.8, u))
                w.face.set(t)
            a.turn("Head", (0, 0, 1), 12 * smooth(2.0, 3.2, u))
            b.turn("Head", (0, 0, 1), -10 * smooth(2.4, 3.6, u))
            hold_hands(a, b, (S.x, S.y + y + .03, 0.68), D)
            shut = 1 - smooth(0.2, 1.8, u)
            plight.data.energy = 190 * shut * (0.8 + 0.2 * math.sin(t * 21))
            aim_light(hfill, S + Vector((2.0, -4.0, 3.4)), S + Vector((0, 0, 1)), 120)
            k = smooth(0, 5, u)
            F.aim(cam, S + Vector((mix(-0.2, 0.10, k), mix(-3.0, -4.3, k), mix(0.95, 1.30, k))), S + Vector((0.55, 6, mix(1.7, 2.35, k))), mix(33, 29, k), None, t=t)
            set_sun(H_ + Vector((-28, 172, 24)))
        elif name == "same_place":        # she holds the photo up against the real place
            a.hide(False)
            b.hide(False)
            a.place(S.x + 0.10, S.y, 0.02, D)
            b.place(S.x - 0.75, S.y + 0.35, 0.02, D)
            a.play("Idle_Loop", t * .8)
            b.play("Idle_Loop", t * .8 + 1)
            b.turn("Head", (0, 0, 1), -20)
            a.face.set(t)
            b.face.set(t)
            hand = S + Vector((0.50, 0.40, 1.19))
            a.reach("r", hand, smooth(-0.3, 0.7, u), fingers=(-0.25, 0.2, 1), palm=(0, 1, 0))
            pc = a.head("hand_r") + Vector((0.01, 0.0, 0.150))
            k = smooth(0, 4, u)
            C0 = S + Vector((mix(0.40, 0.50, k), mix(-0.62, -0.52, k), 1.36))
            put_photo(pc, C0 - pc, (0, 0, 1), 1.15)
            aim_light(hkey, S + Vector((1.2, -1.2, 2.0)), pc, 9)
            aim_light(hfill, S + Vector((2.0, -4.0, 3.4)), S + Vector((0, 0, 1)), 90)
            F.aim(cam, C0, CHARIOT + Vector((-1.4, 0, mix(1.9, 2.1, k))), 32, pc, 9.0, t=t)
            set_sun(H_ + Vector((-28, 172, 24)))
        elif name == "watcher":
            top = ROCK + Vector((0.0, 0.0, 3.0))
            man.hide(False)
            man.place(top.x, top.y, top.z, (0.25, -1))
            man.play("Idle_Loop", t * 0.7)
            man.turn("Head", (1, 0, 0), 13)
            talk(man, t, speaking("Man", name, u), 1.6)
            lift = smooth(0.2, 1.2, u)
            man.reach("r", man.head("spine_03") + Vector((-0.02, -0.27, -0.05)), lift, fingers=(0.8, -.1, .5), palm=(0, 1, 0))      # his hand on her locket
            man.fist("r", 30 * lift)
            op = smooth(4.3, 5.2, u)
            man.reach("l", man.head("spine_03") + Vector((0.50, -0.30, mix(-0.35, 0.22, op))), op, fingers=(.4, -.3, 1), palm=(0, -1, .3))
            man.open_hand("l", op)
            aim_light(hkey, top + Vector((1.6, -2.4, 1.0)), top + Vector((0, 0, 1.2)), 34, (0.55, 0.85, 0.62))
            aim_light(hfill, top + Vector((-2.4, -1.6, 1.8)), top + Vector((0, 0, 1.2)), 38, (0.60, 0.35, 1.0))
            k = smooth(0, 6, u)
            F.aim(cam, top + Vector((mix(0.95, 0.60, k), mix(-3.2, -2.45, k), mix(-0.05, 0.42, k))), top + Vector((0.12, 0, mix(1.02, 1.22, k))), 34, top + Vector((0, -.1, 1.4)), 2.6, t=t)
            v = (top + Vector((0.05, 0, 1.35)) - Vector(F.CAM_POS)).normalized()
            set_sun(Vector(F.CAM_POS) + v * 165 + Vector((-14, 0, 0)), 3.0)
        elif name == "wake":      # the stone guards open their eyes
            C = H_ + Vector((24.9, 0, 0))
            for i, (g, y) in enumerate(zip(guards, (5.0, 7.6, 10.2, 12.8))):
                g.hide(False)
                w = smooth(WAKE + i * .25, WAKE + i * .25 + 0.3, t)
                mv = smooth(WAKE + .5 + i * .2, WAKE + 1.5 + i * .2, t)
                g.place(C.x - 0.25 * mv, y, 0.24, (-0.75, -1))
                g.play("Zombie_Idle_Loop", 0.4 + i + mv * (t - WAKE))
                g.turn("Head", (1, 0, 0), mix(14, -22, mv))
                bsdf(GEYE[i]).inputs["Emission Strength"].default_value = 9 * w * (0.85 + 0.15 * math.sin(t * 17 + i))
            aim_light(hfill, C + Vector((-3.2, 4.0, 3.2)), C + Vector((0, 7, 1.2)), 95, (0.75, 0.6, 0.95))
            aim_light(hkey, C + Vector((-2.4, 2.4, 1.6)), C + Vector((0, 6, 1.2)), 16 * smooth(WAKE, WAKE + .4, t), (0.35, 1.0, 0.45))
            k = smooth(0, 3.6, u)
            F.aim(cam, C + Vector((mix(-1.75, -1.55, k), mix(2.5, 2.9, k), 0.78)), C + Vector((0, 6.2, 1.22)), 34, C + Vector((-.1, 5.0, 1.3)), 3.0, shake=0.012 * smooth(WAKE, WAKE + .4, t), t=t)
            set_sun(H_ + Vector((-28, 172, 24)))
        elif name == "ready":     # side by side, the sun behind them, the stone closing in
            Q = S + Vector((0, 0.6, 0))
            up = smooth(0.0, 0.7, u)
            for w, x, f in ((a, -0.27, (-0.30, -1)), (b, 0.27, (0.30, -1))):
                w.hide(False)
                w.place(Q.x + x, Q.y, 0.02, f)
                w.play("Idle_Loop", t * .9 + x, True, "Pistol_Idle_Loop", 0.30, t, True, True)
            la = smooth(2.5, 3.0, u) * (1 - smooth(4.6, 5.0, u))
            lb = smooth(0.4, 0.9, u) * (1 - smooth(2.6, 3.2, u))
            a.turn("Head", (0, 0, 1), 6 + 18 * la)
            b.turn("Head", (0, 0, 1), -6 - 18 * lb)
            talk(a, t, s1)
            talk(b, t, s2)
            h = Q + Vector((0, -0.13, 0.70))
            a.reach("l", h + Vector((-0.03, 0, 0)), 1.0, fingers=(0.25, -0.35, -0.9), palm=(1, 0, 0))
            b.reach("r", h + Vector((0.03, 0, 0)), 1.0, fingers=(-0.25, -0.35, -0.9), palm=(-1, 0, 0))
            a.reach("r", a.head("spine_03") + Vector((-0.24, -0.26, -0.16)), up)
            b.reach("l", b.head("spine_03") + Vector((0.26, -0.28, -0.14)), up)
            a.fist("r", 50)
            b.fist("l", 50)
            a.face.set(t, worry=0.2, anger=0.7, look=(6 * la, 0), seed=1.2)
            b.face.set(t, anger=0.9, look=(-6 * lb, 0), seed=0.3)
            for i, (g, x, y) in enumerate(zip(guards, (-0.98, 1.06, -1.6, 1.75), (-1.75, -1.95, 1.7, 2.1))):     # two close to the camera, two behind
                g.hide(False)
                back = i > 1
                p = Q + Vector((x * (1 - .05 * u), y + (0.10 if not back else -0.18) * u, 0.0))
                g.place(p.x, p.y, 0.0, (Q.x - p.x, Q.y - p.y))
                g.play("Zombie_Walk_Fwd_Loop", t * .7 + i)
                bsdf(GEYE[i]).inputs["Emission Strength"].default_value = 9
            aim_light(hkey, Q + Vector((1.2, -2.2, 2.1)), Q + Vector((0, 0, 1.1)), 60, (1.0, 0.78, 0.60))
            aim_light(hfill, Q + Vector((-2.2, -2.0, 1.6)), Q + Vector((0, 0, 1.1)), 12, (0.5, 0.95, 0.6))
            k = smooth(0, 5.4, u)
            F.aim(cam, Q + Vector((mix(0.25, 0.10, k), mix(-3.2, -2.6, k), mix(0.85, 0.98, k))), Q + Vector((0.0, 0, mix(0.98, 1.08, k))), 36, Q + Vector((0, 0, 1.2)), 2.4, t=t)
            v = (Q + Vector((0.0, 0, 1.6)) - Vector(F.CAM_POS)).normalized()
            set_sun(Vector(F.CAM_POS) + v * 165, 2.2)
        sand.update(t, (cam.location.x, cam.location.y + 4, max(2.0, cam.location.z + .5)), (2.6, -0.5, -0.12), 0.014)
    for w in ALL:
        if not w.arm.hide_render:
            F.sync(w)
    return name, u


# ------------------------------------------------------------------ render
os.makedirs(A.out, exist_ok=True)
json.dump({"scene": "portal_to_hampi", "caption": "The peak, after the storm", "end": "black", "impact": START["tunnel"][0], "fps": F.FPS, "total": TOTAL, "shots": SHOTS, "lines": LINES,
           "start": {k: v[0] for k, v in START.items()}, "slip": SLIP, "catch": CATCH, "change": CHANGE, "land": LAND, "wake": WAKE}, open(os.path.join(A.out, "meta.json"), "w"))
F.render_frames(A, TOTAL, stage, cam, WHO)
