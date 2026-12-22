"""The opening of the game, "The morning it went dark": plays once, before Cubbon Park.

Ash and Ana walk hand in hand through Cubbon Park. A thief snatches Ana's phone, a masked man under the trees
opens his hand, and the morning goes out. The first jogger lifts his head and the two stand back to back.

  python cutscenes/cubbon_morning.py --out DIR [--frames 60,200] [--from F] [--to F] [--step N] [--scale 1.0] [--samples 24]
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
from mathutils import Matrix, Vector  # noqa: E402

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
A = ap.parse_args(F.argv())

SHOTS = [("park", 6.0), ("walk", 7.8), ("photo", 4.4), ("snatch", 2.0), ("runaway", 3.6), ("watcher", 4.0),
         ("dark", 4.6), ("jogger", 4.8), ("ready", 5.8)]
LINES = [
    ("walk", 0.6, 3.5, "Ana", "One last photo, then breakfast. Promise."),
    ("walk", 3.9, 6.9, "Ash", "You said that four photos ago."),
    ("photo", 0.5, 2.6, "Ana", "Closer. Now smile!"),
    ("snatch", 0.9, 1.95, "Ana", "Hey! My phone!"),
    ("runaway", 0.5, 2.9, "Ash", "He's heading for the gate. Come on!"),
    ("dark", 1.6, 4.2, "Ana", "Ash... where did the morning go?"),
    ("jogger", 0.4, 2.3, "Ana", "Sir? Are you all right?"),
    ("ready", 0.6, 2.5, "Ash", "Get behind me, Ana."),
    ("ready", 2.9, 5.0, "Ana", "Next to you. Always."),
]
START, _t = {}, 0.0
for n, d in SHOTS:
    START[n] = (_t, d)
    _t += d
TOTAL = int(round(_t * F.FPS))
CURSE = START["watcher"][0] + 1.9     # his hand opens
GRAB = START["snatch"][0] + 0.55      # the thief has the phone
RISE = START["jogger"][0] + 3.0       # the jogger's eyes light up

# ------------------------------------------------------------------ build
T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cam = F.setup((int(1280 * A.scale), int(720 * A.scale)), A.samples)
CLIPS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Pistol_Idle_Loop"]
ana = F.Actor("characters/ana.glb", CLIPS, "Ana")
ash = F.Actor("characters/ash.glb", CLIPS, "Ash")
thief = F.Actor("characters/thief.glb", ["Sprint_Loop"], "Thief")
man = F.Actor("characters/villain.glb", ["Idle_Loop"], "Man")
jogs = [F.Actor("characters/zombie_jogger.glb", ["Jog_Fwd_Loop", "Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop"], f"Jogger{i}") for i in range(3)]
F.dress_cubbon(ana, ash, open_jacket=True)
WHO = {"Ana": ana, "Ash": ash, "Man": man}
CAST = [ana, ash, thief, man] + jogs
EYES = []
for i, z in enumerate(jogs):
    em = F.mat(f"JoggerEye{i}", (0.02, 0.03, 0.02), 0.3, emit=(0.25, 1.0, 0.35), strength=0.0)
    EYES.append(em)
    for o in z.meshes:
        for k, m in enumerate(o.data.materials):
            if m.name.startswith("MI_Zombie_Eyes"):
                o.data.materials[k] = em

before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(F.ASSETS, "places", "cubbon.glb"))
PARK = [o for o in bpy.data.objects if o not in before]
for o in PARK:       # the game's thin grass cards stay off the path the camera walks along
    if o.type == "MESH" and o.data.name.startswith(("GrassTuft", "FlowerTuft")) and abs(o.matrix_world.translation.x) < 2.0 and -31 < o.matrix_world.translation.y < -7:
        o.hide_render = True
GLOWS = [m for m in bpy.data.materials if m.name.startswith("MI_Lamp_Glow")]
for m in bpy.data.materials:   # the flat game colours of the lawn and gravel get some grain up close
    if m.name.startswith("MI_Ground"):
        nt = m.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        geo, nz, bp, hs, ma = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeTexNoise", "ShaderNodeBump", "ShaderNodeHueSaturation", "ShaderNodeMapRange"))
        nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = 9.0, 5.0
        bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = 0.7, 0.05
        ma.inputs[3].default_value, ma.inputs[4].default_value = 0.55, 1.45
        nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
        nt.links.new(nz.outputs[0], bp.inputs["Height"])
        nt.links.new(bp.outputs[0], b.inputs["Normal"])
        nt.links.new(nz.outputs[0], ma.inputs[0])
        nt.links.new(ma.outputs[0], hs.inputs["Value"])
        if b.inputs["Base Color"].links:
            nt.links.new(b.inputs["Base Color"].links[0].from_socket, hs.inputs["Color"])
            nt.links.new(hs.outputs[0], b.inputs["Base Color"])

# sky: a wide drum round the park, its colours change with the curse
DAWN = ((1.0, 0.66, 0.30), (0.95, 0.74, 0.52), (0.16, 0.42, 0.86))
DUSK = ((0.13, 0.22, 0.17), (0.075, 0.085, 0.14), (0.03, 0.03, 0.065))
sky_m = F.sky_wall("ParkSky", *DAWN, -6, 52, 1.0)
RAMP = next(n for n in sky_m.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=150, radius2=150, depth=130, matrix=Matrix.Translation((0, 0, 55)))
drum = F.obj("SkyDrum", bm, sky_m)
drum.visible_shadow = drum.visible_diffuse = drum.visible_glossy = False
sun = F.light("SUN", (0, 0, 10), 6.5, (1.0, 0.74, 0.44), 0.02)
sun.rotation_euler = (-Vector((46, 40, 34))).to_track_quat("-Z", "Y").to_euler()
fill = F.light("SUN", (0, 0, 10), 0.9, (0.80, 0.86, 1.0), 0.6)
fill.rotation_euler = (-Vector((-20, -50, 40))).to_track_quat("-Z", "Y").to_euler()
key = F.light("AREA", (0, 0, 2), 0, (1.0, 0.86, 0.70), 1.6)
curse = F.light("POINT", (0, 0, 0.5), 0, (0.25, 1.0, 0.42), 0.5)
lampl = F.light("POINT", (0, 0, 3), 0, (1.0, 0.72, 0.36), 0.2)

petals = F.Snow(320, (16, 16, 6), 0.015, 4, 0.0)
petals.me.materials[0] = F.mat("PetalFall", (0.95, 0.42, 0.66), 0.8, emit=(0.95, 0.42, 0.66), strength=0.25)


# ---- the curse: soft green smoke hugging the ground
def smoke_mat():
    m = bpy.data.materials.new("CurseSmoke")
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    nt.nodes.remove(nt.nodes["Principled BSDF"])
    em, tr, ms, lw, geo, nz, inv, pw, mr, mul = (N(k) for k in ("ShaderNodeEmission", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader", "ShaderNodeLayerWeight",
        "ShaderNodeTexCoord", "ShaderNodeTexNoise", "ShaderNodeMath", "ShaderNodeMath", "ShaderNodeMapRange", "ShaderNodeMath"))
    em.inputs[0].default_value, em.inputs[1].default_value = (0.10, 0.42, 0.20, 1), 0.55
    lw.inputs[0].default_value = 0.5
    inv.operation, inv.inputs[0].default_value = "SUBTRACT", 1.0
    pw.operation, pw.inputs[1].default_value = "POWER", 1.8
    mul.operation = "MULTIPLY"
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = 2.2, 3.0
    mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[3].default_value, mr.inputs[4].default_value = 0.35, 0.7, 0.0, 0.55
    L(lw.outputs["Facing"], inv.inputs[1])
    L(inv.outputs[0], pw.inputs[0])
    L(geo.outputs["Object"], nz.inputs["Vector"])
    L(nz.outputs[0], mr.inputs[0])
    L(pw.outputs[0], mul.inputs[0])
    L(mr.outputs[0], mul.inputs[1])
    L(mul.outputs[0], ms.inputs[0])
    L(tr.outputs[0], ms.inputs[1])
    L(em.outputs[0], ms.inputs[2])
    L(ms.outputs[0], out.inputs["Surface"])
    m["film_nofog"] = True
    return m


R = random.Random(12)
sm = smoke_mat()
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=18, radius=1.0)
_o = F.obj("SmokeT", bm, sm, True)
SMOKE = []
for i in range(34):
    o = bpy.data.objects.new("Smoke", _o.data)
    o.visible_shadow = o.visible_diffuse = False
    bpy.context.scene.collection.objects.link(o)
    SMOKE.append((o, R.uniform(-1, 1), R.random(), R.uniform(.7, 1.5), R.uniform(0, 6.28)))
bpy.data.objects.remove(_o)

# ---- props: her phone, his stick, her cards
bm = bmesh.new()
for c, s, mi in (((0, 0, 0), (0.078, 0.160, 0.010), 0), ((0, 0, 0.0056), (0.070, 0.148, 0.0008), 1), ((-.018, .058, -.0056), (.026, .026, .002), 2)):
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = mi
phone = F.obj("Phone", bm, [F.mat("PhoneCase", (0.70, 0.07, 0.16), 0.35), F.mat("PhoneGlow", (0, 0, 0), .2, emit=(0.62, 0.80, 1.0), strength=1.2), F.mat("PhoneLens", (.01, .01, .012), .1)])
bm = bmesh.new()
F.tube(bm, [(0.010 * math.sin(i * 1.3), 0.012 * math.cos(i * 0.9), -0.42 + i * 0.105) for i in range(12)], [0.017 + 0.0016 * i + 0.002 * math.sin(i * 2.1) for i in range(12)], 9)
F.tube(bm, [(0.01, 0, 0.42), (0.05, .01, 0.50), (0.075, .015, 0.56)], [0.013, 0.010, 0.005], 7)
stick = F.obj("Stick", bm, F.mat("StickWood", (0.24, 0.13, 0.06), 0.9, bump=0.6, bump_scale=30, vary=0.35), True)
bm = bmesh.new()
for i in range(5):
    a = (i - 2) * 0.24
    M4 = Matrix.Rotation(-a, 4, "Y") @ Matrix.Translation((0, -0.002 * i, 0.10))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=M4 @ Matrix.Diagonal((0.072, 0.0014, 0.108, 1)))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=M4 @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((0.026, 0.0024, 0.026, 1)))
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = 1
cards = F.obj("Cards", bm, [F.mat("CardFace", (0.96, 0.94, 0.88), 0.5, emit=(0.45, 0.95, 0.85), strength=0.35), F.mat("CardPip", (0.7, 0.03, 0.06), 0.5, emit=(0.9, 0.05, 0.08), strength=0.6)])

F.fog_all()
F.cheap_light()


def stride(a, clip):
    """Metres per second the planted foot slides back, so the feet stick to the ground."""
    a.hide(False)
    a.place(0, 0)
    n = len(a.clips[clip]) - 1
    p = []
    for f in range(n + 1):
        a.play(clip, f / 24)
        h = a.head("foot_l")
        p.append((h.y, h.z))
    lo = min(z for _, z in p)
    v = sorted((p[i + 1][0] - p[i][0]) * 24 for i in range(n) if p[i][1] < lo + 0.05 and p[i + 1][1] < lo + 0.05)
    a.hide(True)
    return abs(v[len(v) // 2]) if v else 1.0


V_WALK, V_JOG = stride(ash, "Walk_Loop"), stride(ash, "Jog_Fwd_Loop")
V_THIEF, V_JOGGER = 5.2, stride(jogs[0], "Jog_Fwd_Loop")
print("built", round(time.time() - T0, 1), "s", TOTAL, "frames; speeds", [round(v, 2) for v in (V_WALK, V_JOG, V_THIEF, V_JOGGER)])


# ------------------------------------------------------------------ acting
def emit(m, s):
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Emission Strength"].default_value = s


def look_at(l, at):
    l.rotation_euler = (Vector(at) - l.location).to_track_quat("-Z", "Y").to_euler()


def speaking(name, shot, u):
    return any(s == shot and w == name and a <= u <= b for s, a, b, w, _ in LINES)


def talk(who, t, on, amp=1.8):
    if on:
        who.turn("Head", (1, 0, 0), amp * math.sin(t * 7.5) * (0.6 + 0.4 * math.sin(t * 2.3)))
        who.turn("Head", (0, 1, 0), amp * 0.6 * math.sin(t * 3.7))


def hold_hands(at):
    """Ash (his left) and Ana (her right) hold hands at a world point."""
    at = Vector(at)
    ash.reach("l", at + Vector((-0.012, 0, 0.055)), 1.0, fingers=(0.25, -0.25, -1), palm=(1, 0, 0))
    ana.reach("r", at + Vector((0.020, 0, 0.060)), 1.0, fingers=(-0.25, -0.25, -1), palm=(-1, 0, 0))


def basis(at, x, z):
    """A matrix at a point with the given x (across) and z (long) directions."""
    z = Vector(z).normalized()
    x = Vector(x)
    x = (x - z * x.dot(z)).normalized()
    return Matrix.Translation(at) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()


def in_hand(o, who, side, across, along, off=(0, 0, 0)):
    p = who.arm.matrix_world @ who.arm.pose.bones[f"middle_01_{side}"].head
    o.matrix_world = basis(p + Vector(off), across, along)
    o.hide_render = False


def weather(dark, t, center=None, spread=5.0):
    for e, k in ((RAMP[0], 0), (RAMP[1], 1), (RAMP[2], 2)):
        e.color = (*[mix(a, b, dark) for a, b in zip(DAWN[k], DUSK[k])], 1)
    F.sky(tuple(mix(a, b, dark) for a, b in zip((0.62, 0.72, 0.90), (0.10, 0.15, 0.17))), mix(0.55, 0.45, dark))
    F.set_fog(tuple(mix(a, b, dark) for a, b in zip((0.98, 0.66, 0.36), (0.055, 0.115, 0.085))), mix(0.0042, 0.030, dark), mix(14, 3, dark))
    sun.data.energy = 6.5 * (1 - dark)
    fill.data.energy = mix(0.9, 0.28, dark)
    fill.data.color = tuple(mix(a, b, dark) for a, b in zip((0.80, 0.86, 1.0), (0.45, 0.70, 0.85)))
    for m in GLOWS:
        emit(m, mix(0.3, 9.0, smooth(.6, 1, dark)))
    for o, a, b, s, ph in SMOKE:
        o.hide_render = center is None or dark < 0.05
        if not o.hide_render:
            k = (b + t * 0.05) % 1.0
            r = s * mix(0.5, 1.0, dark)
            o.location = (center[0] + (k - .5) * 2.4 * spread, center[1] + a * spread, 0.10 + 0.08 * math.sin(t + ph))
            o.scale = (r * 1.25, r * 1.1, r * 0.42)
            o.rotation_euler = (0, 0, ph + t * 0.15)


def pair_walk(t, y, look_ash=0.0, look_ana=0.0, swing=1.0):
    for who, x, ph in ((ash, -0.255, 0.0), (ana, 0.255, 0.0)):
        who.hide(False)
        who.place(x, y, 0.0, (0, -1))
        who.play("Walk_Loop", t + ph)
    ash.turn("Head", (0, 0, 1), look_ash)
    ana.turn("Head", (0, 0, 1), look_ana)
    hold_hands((0, y - 0.05 + swing * 0.075 * math.sin(t / (32 / 24) * math.tau), 0.63))


def stage(t):
    name, u = SHOTS[-1][0], t - START[SHOTS[-1][0]][0]
    for n, d in SHOTS:
        if t < START[n][0] + d - 1e-6:
            name, u = n, t - START[n][0]
            break
    d = START[name][1]
    k = u / d
    for w in CAST:
        w.hide(True)
    for o in (phone, stick, cards):
        o.hide_render = True
    key.data.energy = curse.data.energy = lampl.data.energy = 0
    key.data.color = (1.0, 0.86, 0.70)
    for m in EYES:
        emit(m, 0)
    happy = 1.0 if t < GRAB else 0.0
    ana.face.set(t, worry=.22, seed=0.0, smile=happy)
    ash.face.set(t, worry=.22, seed=1.4, smile=happy)
    s1, s2 = speaking("Ana", name, u), speaking("Ash", name, u)
    petals.o.hide_render = t > CURSE
    if name == "park":
        weather(0, t)
        y = -8.6 - V_WALK * u
        pair_walk(t, y, 10 * math.sin(u * .8), -12 * math.sin(u * .7 + 1))
        e = smooth(-1.0, d + 1, u)
        F.aim(cam, (mix(-3.4, -1.5, e), mix(-24.5, -20.6, e), mix(3.9, 1.7, e)), (mix(0.6, 0.35, e), mix(-6, -9, e), mix(1.9, 1.35, e)), mix(28, 32, e), (0, y, 1), 8.0, t=t)
    elif name == "walk":
        weather(0, t)
        y = -13.0 - V_WALK * u
        a = smooth(3.5, 4.1, u)
        pair_walk(t, y, mix(12, 24, a) - 18 * smooth(6.6, 7.4, u), mix(-22, -16, a), 1.0)
        talk(ana, t, s1)
        talk(ash, t, s2)
        ana.face.set(t, worry=.25, look=(-9, 1), seed=.6, smile=1.0)
        ash.face.set(t, worry=.25, look=(mix(4, 10, a), -1), seed=1.9, smile=mix(.5, 1, a))
        key.location = (-1.0, y - 2.6, 1.9)
        look_at(key, (0, y, 1.0))
        key.data.energy = 75
        F.aim(cam, (mix(-0.55, 0.45, smooth(-1, d + 1, u)), y - mix(2.55, 2.25, k), 1.08), (0.0, y, 1.0), 36, (0, y - .05, 1.05), 2.4, t=t)
    elif name in ("photo", "snatch"):
        weather(0, t)
        PY = -20.0
        ut = t - START["photo"][0]
        got = t >= GRAB
        g = smooth(GRAB - .05, GRAB + .35, t)
        for who, x in ((ash, -0.175), (ana, 0.175)):
            who.hide(False)
            who.place(x, PY, 0.0, (mix(0, .5 if who is ana else .35, g), -1))
            who.play("Idle_Loop", t * .8 + x)
            who.turn("spine_01", (0, 1, 0), (6 if who is ash else -6) * (1 - g))
            who.turn("Head", (0, 1, 0), (7 if who is ash else -7) * (1 - g))
        up = smooth(0.1, 0.8, ut)
        hand = Vector((0.40, PY - 0.42, 1.10))
        if not got:
            ana.reach("l", Vector((0.42, PY - .15, .85)).lerp(hand, up), 1.0, fingers=(-.25, -.25, 1), palm=(-.3, 1, .05))
            in_hand(phone, ana, "l", (-1, -.3, 0), (0, .10, 1), (-0.03, 0.035, 0.035))
            phone.matrix_world = phone.matrix_world @ Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Rotation(math.pi, 4, "Y")
        else:
            ana.reach("l", hand + Vector((.12, -.12 * g, -.08 * g)), 1.0, fingers=(.4, -1, .1), palm=(0, 0, -1))
            ana.open_hand("l", 1)
        ash.reach("l", (0.10, PY + .12, 0.93), (1 - g), fingers=(1, .1, .05), palm=(0, -1, 0))
        ana.face.set(t, worry=mix(.25, 1, g), look=(4 - 4 * g, 2), seed=.9, smile=1.0 - g)
        ash.face.set(t, worry=mix(.25, .5, g), look=(10, 2), seed=2.8, smile=1.0 - g)
        ana.turn("Head", (0, 0, 1), 6 + 22 * g)
        ash.turn("Head", (0, 0, 1), 8 + 22 * g)
        talk(ana, t, s1)
        # the thief comes up the path behind them and never slows down
        ty = PY + 0.02 - V_THIEF * (t - GRAB)
        tx = mix(1.35, 0.80, smooth(GRAB - 1.1, GRAB - .1, t))
        if ty < -2:
            thief.hide(False)
            thief.place(tx, ty, 0.0, (0, -1), 0.86)
            thief.play("Sprint_Loop", t)
            rc = smooth(GRAB - .30, GRAB - .02, t) * (1 - smooth(GRAB + .1, GRAB + .5, t))
            thief.reach("r", hand + Vector((.03, .04, .0)) + Vector((0, -V_THIEF * max(0, t - GRAB) * .9, 0)), rc)
            if got:
                in_hand(phone, thief, "r", (1, 0, 0), (0, -.5, 1), (0, 0, .03))
        key.location = (-1.2, PY - 2.6, 1.9)
        look_at(key, (0, PY, 1.0))
        key.data.energy = 75
        if name == "photo":
            F.aim(cam, (mix(-.62, -.50, k), PY - mix(2.15, 1.95, k), 1.10), (0.16, PY, 1.00), 36, (0, PY - .1, 1.05), 2.8, t=t)
        else:
            F.aim(cam, (-1.05, PY - 3.0, 1.0), (mix(-.12, .02, k), PY, .95), 31, (0.1, PY - .1, 1.0), 3.5, shake=.014 * smooth(.35, .6, u) * (1 - k), t=t)
    elif name == "runaway":
        dk = 0.30 * smooth(1.6, 3.6, u)
        weather(dk, t)
        ty = -23.4 - V_THIEF * u * .85
        thief.hide(ty < -44)
        thief.place(mix(.55, .1, k), ty, 0.0, (-.05, -1), 0.86)
        thief.play("Sprint_Loop", t * .85)
        if ty >= -44:
            in_hand(phone, thief, "r", (1, 0, 0), (0, -.5, 1), (0, 0, .03))
        go = smooth(.5, 1.3, u)
        run = max(0.0, u - .75)
        for who, x, lag in ((ash, -0.42, 0.0), (ana, 0.36, .22)):
            y = -20.3 - .5 * V_JOG * max(0.0, run - lag) * smooth(0, .8, run)
            who.hide(False)
            who.place(x, y, 0, (0, -1))
            who.play("Idle_Loop", t * .8, True, "Jog_Fwd_Loop", smooth(.6 + lag, 1.1 + lag, u), t * .65)
        ash.reach("r", ash.head("upperarm_r") + Vector((-.06, -.6, .08)), smooth(.1, .4, u) * (1 - go), fingers=(0, -1, .05), palm=(.3, 0, -1))
        talk(ash, t, s2)
        F.aim(cam, (mix(-1.5, -1.2, k), mix(-16.6, -17.6, k), mix(1.35, 1.2, k)), (0.05, -27, .95), 32, (0, -21, 1), 5.0, shake=.006, t=t)
    elif name == "watcher":
        MX, MY = -13.2, -7.6       # in the shade of the big tree west of the path
        lift = smooth(1.0, 1.9, u)
        op = smooth(CURSE, CURSE + .5, t)
        dk = mix(.38, 1.0, smooth(CURSE + .1, CURSE + 1.7, t))
        weather(dk, t, (MX + 3 * op, MY - 1.0) if op > 0 else None, 1 + 4 * op)
        man.hide(False)
        man.place(MX, MY, 0, (.75, -1))
        man.play("Idle_Loop", t * .7)
        h = Vector((MX + .52, MY - .42, 1.20))
        man.reach("l", h, lift, fingers=(.75, -.75, .10), palm=(0, .1, 1))
        man.fist("l", 50 * (1 - op))
        man.open_hand("l", op * .8)
        curse.location = h + Vector((.10, -.10, .16))
        curse.data.energy = 70 * op * (0.8 + .2 * math.sin(t * 9))
        key.location = (MX - 1.6, MY + 1.8, 2.4)
        look_at(key, (MX, MY, 1.2))
        key.data.energy, key.data.color = 60, (.55, .75, 1.0)
        F.aim(cam, (MX + mix(1.9, 1.55, k), MY - mix(2.5, 2.05, k), .95), (MX + .16, MY, mix(1.22, 1.30, k)), 35, h, 2.8, shake=.006 * op, t=t)
    else:
        PY = -24.0
        weather(1.0, t, (0, PY + (4.5 if name != "jogger" else 1.0)), 6.5)
        lampl.location = (2.1, PY + 1.4, 3.2)
        lampl.data.energy = 110 * (.8 + .2 * math.sin(t * 13) * math.sin(t * 7.1))
        curse.location = (-3.0, PY + 5.0, .6)
        curse.data.energy = 260 * (.85 + .15 * math.sin(t * 2.7))
        key.data.color = (.80, .92, 1.0)
        if name == "dark":
            dk = smooth(-.8, 1.6, u)
            weather(mix(.75, 1.0, dk), t, (mix(-7, 0, smooth(0, 3.5, u)), PY + 3.0), 6.5)
            curse.data.energy *= dk
            lampl.data.energy *= smooth(1.2, 1.5, u)
            for who, x, tn in ((ash, -.30, 26), (ana, .30, -30)):
                who.hide(False)
                who.place(x, PY, 0, (0, -1))
                who.play("Idle_Loop", t * .9 + x)
                who.turn("Head", (0, 0, 1), tn * math.sin(u * 1.1 + (0 if who is ash else .5)))
                who.turn("Head", (1, 0, 0), -12 * smooth(.3, 1.2, u) * (1 - smooth(1.9, 2.6, u)))
            hold_hands((0, PY - .06, .64))
            talk(ana, t, s1)
            ana.face.set(t, worry=1, look=(6 * math.sin(u), 6), seed=.3)
            ash.face.set(t, worry=.8, look=(0, 6), seed=1.6)
            key.location = (-1.6, PY - 2.8, 2.2)
            look_at(key, (0, PY, 1.0))
            key.data.energy = 34
            e = smooth(0, d + .5, u)
            F.aim(cam, (mix(-.9, -.4, e), PY - mix(4.4, 2.9, e), mix(1.9, 1.15, e)), (0, PY + .5, mix(1.45, 1.05, e)), 31, (0, PY, 1), 4.0, t=t)
        elif name == "jogger":
            JY = PY + 4.6
            z = jogs[0]
            z.hide(False)
            stop = 1.5
            jy = JY + V_JOGGER * max(0, stop - u) * .9
            z.place(.55, jy, 0, (-.12, -1))
            b = smooth(stop - .15, stop + .3, u)
            z.play("Jog_Fwd_Loop", t * .9, True, "Zombie_Idle_Loop", b, t)
            r = smooth(RISE, RISE + .25, t)
            jerk = 9 * math.sin(t * 31) * smooth(stop + .3, stop + .5, u) * (1 - smooth(RISE + .1, RISE + .7, t))
            z.turn("spine_02", (1, 0, 0), 24 * b * (1 - r))
            z.turn("Head", (1, 0, 0), 26 * b * (1 - r) - 6 * r)
            z.turn("Head", (0, 1, 0), jerk + 14 * r)
            emit(EYES[0], 18 * r)
            # over their shoulders
            for who, x, y0 in ((ana, -.10, PY), (ash, -.72, PY - .18)):
                who.hide(False)
                who.place(x, y0 - .12 * r, 0, (.1, 1))
                who.play("Idle_Loop", t * .9 + x)
                who.turn("spine_01", (1, 0, 0), -5 * r)
            talk(ana, t, s1)
            key.location = (2.0, JY - 2.4, 2.4)
            look_at(key, (.5, JY, 1.1))
            key.data.energy = 34
            F.aim(cam, (mix(.42, .50, k), PY - mix(1.75, 1.25, k), mix(1.28, 1.24, k)), (.30, JY, 1.02), mix(36, 40, k), (.55, JY, 1.2), 2.4, shake=.012 * r * (1 - smooth(RISE + .3, RISE + .9, t)), t=t)
        else:   # back to back
            for who, x, fx in ((ash, -.17, -.62), (ana, .17, .62)):
                who.hide(False)
                who.place(x, PY, 0, (fx, -1))
                who.play("Pistol_Idle_Loop", t * .8 + x)
            ash.turn("Head", (0, 0, 1), 8 * math.sin(u * .9) + (22 if s2 else 0) * smooth(.5, .8, u) * (1 - smooth(2.2, 2.6, u)))
            tn = smooth(2.7, 3.1, u) * (1 - smooth(4.7, 5.1, u))
            ana.turn("Head", (0, 0, 1), -30 * tn + 8 * math.sin(u * .8 + 1))
            rs = smooth(0, .6, u)
            ash.reach("r", (-.46, PY - .30, mix(.86, 1.06, rs)), 1, fingers=(.4, -.7, .2), palm=(.6, .2, -.5))
            ash.reach("l", (-.17, PY - .32, mix(.70, .80, rs)), 1, fingers=(-.6, -.6, .2), palm=(-.4, .3, .6))
            for sd in ("l", "r"):
                ash.fist(sd, 45)
            pr = ash.arm.matrix_world @ ash.arm.pose.bones["middle_01_r"].head
            pl = ash.arm.matrix_world @ ash.arm.pose.bones["middle_01_l"].head
            ax = (pr - pl).normalized()
            stick.matrix_world = basis(pl + ax * .20 + Vector((0, -.01, 0)), (0, 1, 0), ax)
            stick.hide_render = False
            cu = smooth(2.4, 3.0, u)
            ana.reach("l", (.44, PY - .30, mix(.86, 1.08, cu)), 1, fingers=(.2, -.35, 1), palm=(-.2, 1, .1))
            ana.reach("r", (.20, PY - .30, .92), 1, fingers=(.6, -.6, .4), palm=(0, .8, .3))
            in_hand(cards, ana, "l", (1, .15, 0), (.1, -.05, 1), (0, -.02, -.01))
            talk(ana, t, s1)
            talk(ash, t, s2)
            ana.face.set(t, worry=.2, anger=.35, look=(-6 * tn, 0), seed=.8)
            ash.face.set(t, anger=1.0, look=(6 if s2 else 0, 0), seed=1.9)
            for i, (z, x, y, f) in enumerate(zip(jogs, (-2.1, .55, 2.3), (3.6, 5.4, 3.9), (.45, -.1, -.5))):
                z.hide(False)
                z.place(x * (1 - .06 * k), PY + y - .32 * u, 0, (f, -1))
                z.play("Zombie_Walk_Fwd_Loop", t * .8 + i * .37)
                emit(EYES[i], 16)
            key.location = (-.6, PY - 2.6, 2.0)
            look_at(key, (0, PY, 1.0))
            key.data.energy = 40
            F.aim(cam, (mix(-.35, .10, smooth(0, d, u)), PY - mix(2.7, 2.2, smooth(0, d, u)), mix(.86, .98, k)), (.03, PY, .98), 35, (0, PY - .1, 1.05), 2.8, t=t)
    if t <= CURSE:
        petals.update(t, (cam.location.x, cam.location.y + 5, 2.6), (0.35, -0.15, -0.42))
    for w in CAST:
        F.sync(w)
    return name, u


# ------------------------------------------------------------------ render
os.makedirs(A.out, exist_ok=True)
json.dump({"scene": "cubbon_morning", "fps": F.FPS, "total": TOTAL, "shots": SHOTS, "lines": LINES, "start": {k: v[0] for k, v in START.items()},
           "caption": "Sunday morning, Cubbon Park", "curse": CURSE, "grab": GRAB, "rise": RISE, "end": "black"}, open(os.path.join(A.out, "meta.json"), "w"))
F.render_frames(A, TOTAL, stage, cam, WHO)
