"""Hampi, the finale: the moment before the final choice, the sacrifice, the farewell and the two bad endings.

All of them share one set (the game's Hampi fort in a thunderstorm) and one cast, so they share one script.

  python cutscenes/hampi_finale.py --film choice|sacrifice|farewell|puppets|together --out DIR [--gone ash|ana] [--frames ..] [--scale 1.0] [--samples 24]

--gone is the hero who gives their life (sacrifice and farewell only)."""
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
from mathutils import Matrix, Quaternion, Vector, noise  # noqa: E402

import film as F  # noqa: E402
from film import mix, smooth  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("--film", required=True, choices=("choice", "sacrifice", "farewell", "puppets", "together"))
ap.add_argument("--gone", default="ash", choices=("ana", "ash"))
ap.add_argument("--out", required=True)
ap.add_argument("--from", dest="f0", type=int, default=0)
ap.add_argument("--to", dest="f1", type=int, default=10 ** 6)
ap.add_argument("--step", type=int, default=1)
ap.add_argument("--frames", default="")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--samples", type=int, default=24)
A = ap.parse_args(F.argv())
FILM = A.film
G, S = ("Ash", "Ana") if A.gone == "ash" else ("Ana", "Ash")   # G gives their life, S lives on

# ------------------------------------------------------------------ the scripts: shots and lines (seconds)
# He is "The masked man" until a bad ending: only there does he say his name.
FILMS = {
    "choice": ("Hampi fort, the last storm", [("fort", 5.4), ("knees", 5.6), ("locket", 5.4), ("two", 6.8), ("close", 6.0), ("hands", 4.4), ("ask", 4.6)], [
        ("knees", 0.8, 5.0, "Man", "The curse only dies with a life given freely. One life."),
        ("locket", 0.7, 5.0, "Man", "I begged it to take mine. It only wants someone who is loved."),
        ("two", 1.2, 3.0, "Ash", "Then it's me."),
        ("two", 3.5, 6.4, "Ana", "Don't you dare decide that alone."),
        ("close", 0.5, 2.4, "Ash", "You'd do the same."),
        ("close", 3.0, 5.4, "Ana", "That's what scares me."),
        ("hands", 1.5, 3.9, "Ana", "You or me?"),
        ("ask", 0.8, 4.0, "Man", "Choose. And choose as one."),
    ]),
    "sacrifice": ("", [("let_go", 5.4), ("forehead", 9.4), ("walk", 4.6), ("give", 7.0), ("light", 2.2), ("fallen", 5.2), ("spirit", 5.8)], [
        ("let_go", 0.7, 2.2, S, f"{G}. Don't."),
        ("let_go", 2.6, 5.0, G, "We both chose it. We both know."),
        ("forehead", 0.6, 3.6, G, "You healed me all this way. Let me carry this one." if G == "Ash" else "You stood in front of me every time. My turn."),
        ("forehead", 4.0, 6.1, S, "How do I walk home without you?"),
        ("forehead", 6.5, 9.0, G, "You won't. Next to you. Always."),
        ("give", 0.7, 3.2, "Man", "You would just... give it?"),
        ("give", 3.7, 6.3, G, f"For {'her' if S == 'Ana' else 'him'}? Every time."),
        ("fallen", 1.8, 4.6, S, "Come back. Please come back."),
        ("spirit", 1.6, 5.2, G, "Get up. Finish it. I'm right here."),
    ]),
    "farewell": ("", [("crack", 5.0), ("crumble", 4.0), ("rest", 4.0), ("bench", 7.2), ("smile", 7.4), ("star", 5.6), ("two_cups", 6.4)], [
        ("crack", 1.2, 4.2, "Man", "I can hear her..."),
        ("bench", 0.8, 2.6, S, "It's so quiet."),
        ("bench", 3.4, 6.6, G, "You did it. I got to see the sun come up."),
        ("smile", 0.6, 3.4, G, "One last photo. Now smile." if G == "Ana" else "You owe me one last photo. Smile."),
        ("two_cups", 1.6, 5.4, S, "Two cups. I promised."),
    ]),
    "puppets": ("", [("plead", 5.6), ("name", 5.6), ("eyes", 5.0), ("reach", 5.0), ("army", 6.4)], [
        ("plead", 1.0, 4.9, "Kylian", "You asked to live. Both of you. So live."),
        ("name", 0.8, 4.9, "Kylian", "I am Kylian. It is the last name you will remember."),
        ("eyes", 0.5, 2.6, "Ana", "Ash... I can't feel my hands."),
        ("army", 1.2, 5.4, "Kylian", "There. Together forever. Just as you wished."),
    ]),
    "together": ("", [("side", 6.2), ("blow", 2.6), ("still", 5.0), ("keepsake", 7.0), ("alone", 6.0)], [
        ("side", 0.9, 2.5, "Ana", "Together?"),
        ("side", 3.0, 5.6, "Ash", "Next to you. Always."),
        ("keepsake", 1.0, 5.8, "Kylian", "She called me Kylian. No one is left who does."),
        ("alone", 1.4, 4.8, "Kylian", "Why does it still hurt?"),
    ]),
}
CAPTION, SHOTS, LINES = FILMS[FILM]
BOSS = "Kylian" if FILM in ("puppets", "together") else "Man"
START, _t = {}, 0.0
for n, d in SHOTS:
    START[n] = (_t, d)
    _t += d
TOTAL = int(round(_t * F.FPS))
NEVER = 1e9


def at(shot, u=0.0):
    return START[shot][0] + u if shot in START else NEVER


KNEEL = at("fort", 2.9)               # his knees hit the ground
GIVE = at("light", 0.3)               # the life leaves G
BREAK = at("crumble", 0.35)           # the giant falls apart
BLOW = at("blow", 1.3)                # his fists come down
TURN = at("eyes", 2.9)                # the curse takes them
LIGHTNING = {"choice": [0.9, at("fort", 3.0), at("knees", 4.9), at("two", 0.1), at("ask", 3.4)],
             "sacrifice": [at("let_go", 0.2), at("walk", 2.6), at("fallen", 0.3)],
             "farewell": [], "puppets": [0.3, at("name", 0.2), at("army", 0.6), at("army", 4.6)],
             "together": [0.5, at("blow", 1.0), at("still", 3.4), at("alone", 0.5), at("alone", 4.4)]}[FILM]

# ------------------------------------------------------------------ build
T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cam = F.setup((int(1280 * A.scale), int(720 * A.scale)), A.samples)
bpy.context.scene.cycles.max_bounces = 3
bpy.context.scene.cycles.denoising_prefilter = "FAST"     # a quarter faster, and the picture looks the same
R = random.Random(12)
CLIPS = ["Idle_Loop", "Walk_Loop", "Sitting_Idle_Loop", "Death01"]
GIANT = 2.8                           # his size next to the heroes
GP = Vector((0.0, 16.4, 0.0))         # where he kneels
HP = Vector((0.0, 11.2, 0.0))         # where they stand


def tone(m, rough=None, metal=None, bump=0.0, scale=40.0, dist=0.01):
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    for key, v in (("Roughness", rough), ("Metallic", metal)):
        if v is not None:
            for l in list(b.inputs[key].links):
                m.node_tree.links.remove(l)
            b.inputs[key].default_value = v
    if bump:
        tc, nz, bp = (m.node_tree.nodes.new(k) for k in ("ShaderNodeAttribute", "ShaderNodeTexNoise", "ShaderNodeBump"))
        tc.attribute_name = "rest"
        nz.inputs["Scale"].default_value = scale
        bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = bump, dist
        m.node_tree.links.new(tc.outputs["Vector"], nz.inputs["Vector"])
        m.node_tree.links.new(nz.outputs[0], bp.inputs["Height"])
        m.node_tree.links.new(bp.outputs[0], b.inputs["Normal"])


def rest_attr(o):
    """Remember where each point sits in the rest pose, so stone and hammer marks do not swim when it moves."""
    a = o.data.attributes.new("rest", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", [c for v in o.data.vertices for c in v.co])


def scarf(ana, r0=0.096, y=-0.115):
    red = F._knit(ana.name + "ScarfKnit", (0.55, 0.02, 0.04), 90)
    F.neck_wrap(ana, ana.name + "Scarf1", red, r0, 0.000, 0.031, 0.027, "spine_03", 0.10, 3, -0.018, 1.06, 1.0)
    F.neck_wrap(ana, ana.name + "Scarf2", red, 0.082, 0.032, 0.026, 0.023, "neck_01", 0.12, 8, -0.014, 1.03, 1.0)
    n = ana.arm.data.bones["neck_01"].matrix_local.translation
    for i, (x, l, a) in enumerate(((0.030, 0.25, 0.08), (0.072, 0.19, 0.18))):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=7, use_grid_fill=True)
        for v in bm.verts:
            k = 0.5 - v.co.z
            v.co = Vector((v.co.x * (0.052 + 0.010 * k) + x + a * k * l, v.co.y * 0.016 + y - 0.080 * math.sin(k * 2.2) + 0.004 * math.sin(k * 9 + i), -k * l - 0.01))
        o = F.obj(f"{ana.name}Tail{i}", bm, red, True)
        o.data.transform(Matrix.Translation(n))
        F.carry(ana, o, "spine_03")


def belt(a, around, z, tall=0.026, grow=0.012, drop=0.0):
    """A clean leather band: the game's belt has a torn edge up close."""
    F.drop(a, a.name.split("Ghost")[0] + "_Belt")
    pts = [v.co for o in around for v in o.data.vertices if abs(v.co.z - z) < 0.03 and abs(v.co.x) < 0.24]
    cy = (min(p.y for p in pts) + max(p.y for p in pts)) / 2
    z += drop
    rx, ry = max(abs(p.x) for p in pts) + grow, (max(p.y for p in pts) - min(p.y for p in pts)) / 2 + grow
    prof = [(1.0, -tall), (1.05, -tall * 0.8), (1.05, tall * 0.8), (1.0, tall), (0.94, tall), (0.94, -tall), (1.0, -tall)]
    o = F._lathe(a.name + "Belt", prof, F.mat(a.name + "Leather", (0.13, 0.06, 0.03), 0.45, bump=0.2, bump_scale=60), rx, ry, 56)
    o.data.transform(Matrix.Translation((0, cy, z)))
    F.carry(a, o, "spine_01")
    b = F._lathe(a.name + "Buckle", [(0.030, 0), (0.036, 0.006), (0.024, 0.010), (0.022, 0.004)], F.mat(a.name + "Buckle", (0.85, 0.58, 0.22), 0.3, 1.0), 1, 1, 24)
    b.data.transform(Matrix.Translation((0, cy - ry * 1.07, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    F.carry(a, b, "spine_01")


def dress_ana(a):
    """Hampi film wardrobe: red tunic with a bronze hem as one cloth, a hammered breastplate, the red scarf."""
    for p in ("Ana_Scarf", "Ana_KurtaBack", "Ana_KurtaFront", "Ana_KurtaHem", "Ana_KurtaSkirt"):
        F.drop(a, p)
    top = F.find(a, "Ana_Kurta")[0]
    a.skirt = F.Skirt(a, top, F.mat(a.name + "Tunic", (0.33, 0.035, 0.045), 0.7, bump=0.12, bump_scale=70), F.mat(a.name + "Hem", (0.62, 0.36, 0.14), 0.35, 0.9))
    F.round_off(top, 0, thick=0.004)
    F.round_off(F.find(a, "Ana_Plate")[0], 0, thick=0.010, calm=20)
    belt(a, F.find(a, "Ana_Plate") + [top], 0.79)
    bm = bmesh.new()                                      # no cloth under the middle of the breastplate, so none can poke through
    bm.from_mesh(top.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if 0.85 < f.calc_center_median().z < 1.14 and abs(f.calc_center_median().x) < 0.125], context="FACES")
    bm.to_mesh(top.data)
    bm.free()
    nrm = [v.normal.copy() for v in top.data.vertices]    # the cloth stays under the breastplate when she bends
    for v, n in zip(top.data.vertices, nrm):
        z = v.co.z
        v.co -= n * 0.016 * smooth(0.83, 0.88, z) * (1 - smooth(1.24, 1.30, z)) * (1 - smooth(0.15, 0.19, abs(v.co.x)))
    scarf(a)
    a.face = F.Face(a, (0.36, 0.17, 0.09))


def dress_ash(a):
    for p, n in (("Ash_Tunic", 6), ("Ash_Plate", 20), ("Ash_Pauldron", 12)):
        for o in F.find(a, p):
            F.round_off(o, 0, thick=0.004 if p == "Ash_Tunic" else 0.010, calm=n)
    me = F.find(a, "Ash_Tunic")[0].data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < 0.772 and abs(f.calc_center_median().x) < 0.24], context="FACES")
    bm.to_mesh(me)
    bm.free()
    me = F.find(a, "Ash_Chinos")[0].data        # the trousers go over the hips, with nothing showing through
    nrm = [v.normal.copy() for v in me.vertices]
    for v, n in zip(me.vertices, nrm):
        v.co += n * 0.010 * smooth(0.56, 0.66, v.co.z)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=12)
    bm.to_mesh(me)
    bm.free()
    me = next(o for o in a.meshes if o.name.startswith("SuperHero")).data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if 0.55 < f.calc_center_median().z < 0.77 and abs(f.calc_center_median().x) < 0.24], context="FACES")
    bm.to_mesh(me)
    bm.free()
    belt(a, F.find(a, "Ash_Plate") + F.find(a, "Ash_Tunic"), 0.785, 0.030, 0.014, -0.018)
    navy = F.mat(a.name + "Collar", (0.07, 0.10, 0.22), 0.8, bump=0.2, bump_scale=60)
    F.neck_wrap(a, a.name + "Collar1", navy, 0.112, -0.012, 0.022, 0.030, "spine_03", 0.06, 4, -0.002, 1.16, 1.0)
    F.neck_wrap(a, a.name + "Collar2", navy, 0.092, 0.018, 0.016, 0.022, "neck_01", 0.06, 6, 0.0, 1.10, 1.0)
    a.face = F.Face(a, (0.42, 0.21, 0.11))


def hero(name):
    a = F.Actor(f"characters/{name.lower()}_hampi.glb", CLIPS, name)
    (dress_ana if name == "Ana" else dress_ash)(a)
    for o in a.meshes:
        rest_attr(o)
        for m in o.data.materials:
            if m.get("toned"):
                continue
            m["toned"] = True
            if o.name.split("_")[-1].startswith(("Plate", "Pauldron")):
                tone(m, 0.30, 0.9, 0.35, 34, 0.006)
            elif "Superhero" in m.name or "Hair" in m.name:
                tone(m, 0.42)         # wet skin and hair
    return a


ana, ash = hero("Ana"), hero("Ash")


def drape(a):
    """When she lies on her back the skirt is a stiff ring: let the cloth fall over her legs and onto the stones."""
    hang = a.skirt.update

    def update():
        hang()
        if not (a.lying or a.sitting):
            return
        o, M = a.skirt.o, a.arm.matrix_world
        P, back = a.arm.pose.bones, M.inverted()
        if a.sitting:
            lap(o, M, P, back)
            return
        legs = []
        for sd in ("l", "r"):
            j = [M @ P[f"{b}_{sd}"].head for b in ("thigh", "calf", "foot")]
            for p, q, ra, rb in ((j[0], j[1], 0.100, 0.088), (j[1], j[2], 0.088, 0.064)):
                legs += [(p.lerp(q, i / 15), mix(ra, rb, i / 15)) for i in range(16)]
        rows = a.skirt.ROWS
        for n, v in enumerate(o.data.vertices):
            k = smooth(0.10, 0.45, (n // a.skirt.SEGS) / (rows - 1))
            w = M @ v.co
            top = 0.02
            for c, r in legs:
                along, side = abs(w.y - c.y), abs(w.x - c.x)
                if along < 0.05 and side < r * 2.4:
                    top = max(top, (c.z + r + 0.014) * (1 - smooth(r * 0.55, r * 2.4, side)))
            w.z = mix(w.z, max(0.006, min(w.z, top)), k)
            v.co = back @ w
        o.data.update()

    def lap(o, M, P, back):
        """Sitting, facing the camera (-Y): the front lies along her thighs to the knees, the back is gathered on the seat."""
        legs = []
        for sd in ("l", "r"):
            p, q = (M @ P[f"{b}_{sd}"].head for b in ("thigh", "calf"))
            q = q + (q - p).normalized() * 0.05
            legs += [(p.lerp(q, i / 15), mix(0.100, 0.084, i / 15)) for i in range(16)]
        hips = (legs[0][0] + legs[16][0]) / 2
        knee = min(c.y for c, _ in legs)
        seat = hips.z - 0.085
        n_ = a.skirt.SEGS
        for n, v in enumerate(o.data.vertices):
            i, m = divmod(n, n_)
            q = i / (a.skirt.ROWS - 1)
            c, s = a.skirt.dirs[m]
            w = M @ v.co
            front = smooth(-0.25, 0.55, -s)
            y = mix(hips.y + s * 0.14, mix(hips.y - 0.08, knee - 0.035, q), front)
            x = hips.x + c * (0.185 + 0.035 * q) * (1 + 0.03 * q * math.sin(m / n_ * math.tau * 11))
            top = seat
            for p, r in legs:
                if abs(p.y - y) < 0.05:
                    away = 0.35 * smooth(0, r, abs(x - p.x)) + 0.65 * smooth(r * 0.9, r * 1.7, abs(x - p.x))
                    if (x - p.x) * (p.x - hips.x) < 0:       # between her knees the cloth is held up by both
                        away *= 0.35
                    top = max(top, seat + (p.z + r + 0.016 - seat) * (1 - away))
            top -= 0.03 * smooth(0.86, 1.0, q) * front
            v.co = back @ w.lerp(Vector((x, y, top)), smooth(0.03, 0.26, q))
        o.data.update()

    a.skirt.update = update


ana.lying = ana.sitting = False
drape(ana)
WHO = {"Ana": ana, "Ash": ash}
HERO = dict(WHO)
gone, stay = HERO[G], HERO[S]
CAST = [ana, ash]

# ---- the masked man, turned to stone: granite with light in its cracks
CRACKS = []                           # (emission colour ramp nodes) so one call can turn the green to gold


def stone(name, base, scale=7.0, width=0.030):
    m = F.mat(name, base, 0.75)
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    b = nt.nodes["Principled BSDF"]
    at_, vor, nz, add, ramp, bp, cr = (N(k) for k in ("ShaderNodeAttribute", "ShaderNodeTexVoronoi", "ShaderNodeTexNoise", "ShaderNodeMixRGB", "ShaderNodeValToRGB",
                                                      "ShaderNodeBump", "ShaderNodeValToRGB"))
    at_.attribute_name = "rest"
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = 9.0, 5.0
    add.inputs[0].default_value = 0.16
    vor.feature, vor.inputs["Scale"].default_value = "DISTANCE_TO_EDGE", scale
    L(at_.outputs["Vector"], nz.inputs["Vector"])
    L(at_.outputs["Vector"], add.inputs[1])
    L(nz.outputs["Color"], add.inputs[2])
    L(add.outputs[0], vor.inputs["Vector"])
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (1, 1, 1, 1), (0, 0, 0, 1)
    ramp.color_ramp.elements[1].position = width
    L(vor.outputs["Distance"], ramp.inputs[0])
    mul = N("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    L(ramp.outputs[0], mul.inputs[0])
    L(mul.outputs[0], b.inputs["Emission Strength"])
    cr.color_ramp.elements[0].color, cr.color_ramp.elements[1].color = (*[c * 0.55 for c in base], 1), (*[min(1, c * 1.5) for c in base], 1)
    cr.color_ramp.elements[0].position, cr.color_ramp.elements[1].position = 0.32, 0.68
    L(nz.outputs[0], cr.inputs[0])
    L(cr.outputs[0], b.inputs["Base Color"])
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = 0.9, 0.05
    h = N("ShaderNodeMath")
    h.operation = "SUBTRACT"
    L(nz.outputs[0], h.inputs[0])
    L(ramp.outputs[0], h.inputs[1])
    L(h.outputs[0], bp.inputs["Height"])
    L(bp.outputs[0], b.inputs["Normal"])
    CRACKS.append((b, mul))
    return m


def set_cracks(color, strength):
    for b, mul in CRACKS:
        b.inputs["Emission Color"].default_value = (*color, 1)
        mul.inputs[1].default_value = strength


man = F.Actor("characters/villain.glb", ["Idle_Loop"], "Giant")
WHO[BOSS] = man
CAST.append(man)
v = [o for o in F.find(man, "Villain_Visor") if not o.name.startswith("Villain_VisorCrack")][0]
c, d = F._box_of(v)
F.drop(man, "Villain_Visor")
bm = bmesh.new()                      # the round dark visor of the Manali film
bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=1.0)
bmesh.ops.delete(bm, geom=[x for x in bm.verts if x.co.y > -0.12 or abs(x.co.z) > 0.93], context="VERTS")
for x in bm.verts:
    x.co = Vector((x.co.x * d.x * 0.50 + c.x, x.co.y * d.y * 1.18 + c.y + d.y * 0.62, x.co.z * d.z * 0.56 + c.z))
vis = F.obj("VisorFilm", bm, stone("VisorGlass", (0.008, 0.016, 0.012), 11.0, 0.035), True)
F.carry(man, vis, "Head")
rest_attr(vis)
tone(vis.data.materials[0], 0.12)
F.drop(man, "Villain_Locket")
F.drop(man, "Villain_Chain")
GREY, DARK, PURP = stone("StoneGrey", (0.13, 0.125, 0.125)), stone("StoneDark", (0.075, 0.075, 0.082)), stone("StonePurple", (0.13, 0.065, 0.17), 6.0)
for o in man.meshes:
    F.round_off(o, 0, thick=0.004, calm=2)
    bm = bmesh.new()                  # chip the smooth suit into rock
    bm.from_mesh(o.data)
    for x in bm.verts:
        x.co += Vector((noise.noise(x.co * 14), noise.noise(x.co * 14 + Vector((9, 0, 0))), noise.noise(x.co * 14 + Vector((0, 9, 0))))) * 0.012
    bm.to_mesh(o.data)
    bm.free()
    rest_attr(o)
    m = PURP if any(k in o.name for k in ("Chest", "Pad", "Boots")) else DARK if any(k in o.name for k in ("Helmet", "Seam", "Belt")) else GREY
    for i in range(len(o.data.materials)):
        o.data.materials[i] = m

# ---- his wife's locket: a gold oval that opens on a small portrait (our own drawing)
gold = F.mat("LocketGold", (0.95, 0.66, 0.22), 0.22, 1.0)
cream = F.mat("LocketCream", (0.86, 0.76, 0.58), 0.6, emit=(1.0, 0.75, 0.45), strength=0.08)
inkm = F.mat("LocketInk", (0.16, 0.07, 0.05), 0.7)
rose = F.mat("LocketRose", (0.62, 0.22, 0.20), 0.7)


def disc(bm, x, z, rx, rz, y, mi, n=28):
    f = bm.faces.new([bm.verts.new((x + math.cos(i / n * math.tau) * rx, y, z + math.sin(i / n * math.tau) * rz)) for i in range(n)])
    f.material_index = mi


def locket_half(name, front):
    """An oval cup, 1 unit high, hinged on its left edge (x = 0)."""
    bm = bmesh.new()
    prof = [(0.0, 0.16), (0.22, 0.15), (0.36, 0.10), (0.41, 0.03), (0.42, 0.0), (0.38, 0.0), (0.36, 0.02)]
    rings = [[bm.verts.new((math.cos(i / 40 * math.tau) * r * 0.86 + 0.37, -y if front else y, math.sin(i / 40 * math.tau) * r * 1.12)) for i in range(40)] for r, y in prof[1:]]
    bm.faces.new(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(40):
            bm.faces.new((a[i], a[(i + 1) % 40], b[(i + 1) % 40], b[i]))
    s = 1 if front else -1
    disc(bm, 0.37, 0, 0.315, 0.41, -0.021 * s, 1)
    if not front:                     # the portrait: hair, dress, neck, face, a flower
        disc(bm, 0.37, 0.05, 0.150, 0.190, -0.024 * -s, 2)
        disc(bm, 0.37, -0.25, 0.170, 0.135, -0.027 * -s, 3)
        disc(bm, 0.37, -0.10, 0.045, 0.085, -0.030 * -s, 4)
        disc(bm, 0.37, 0.045, 0.088, 0.115, -0.033 * -s, 4)
        disc(bm, 0.37, 0.155, 0.095, 0.050, -0.036 * -s, 2)
        disc(bm, 0.475, 0.12, 0.036, 0.036, -0.039 * -s, 3)
    else:
        for x, z in ((0.33, 0.04), (0.41, 0.04)):   # a small heart engraved inside the lid
            disc(bm, x, z, 0.055, 0.055, 0.024, 3)
        bm.faces.new([bm.verts.new(p) for p in ((0.283, 0.024, 0.02), (0.457, 0.024, 0.02), (0.37, 0.024, -0.12))]).material_index = 3
    return F.obj(name, bm, [gold, cream, inkm, rose, F.mat(name + "Skin", (0.55, 0.32, 0.20), 0.7)], True)


LOCK_B, LOCK_F = locket_half("LocketBack", False), locket_half("LocketFront", True)
bm = bmesh.new()
for i in range(26):
    bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=0.5)
CHAIN_N = 26
bm.free()
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1.0)
_link = bpy.data.meshes.new("Link")
bm.to_mesh(_link)
bm.free()
_link.materials.append(gold)
CHAIN = []
for i in range(44):
    o = bpy.data.objects.new("Link", _link)
    bpy.context.scene.collection.objects.link(o)
    CHAIN.append(o)
LOCKET = [LOCK_B, LOCK_F] + CHAIN


def put_locket(pos, size, yaw=0.0, open_=0.0, ends=None, sag=0.0, tilt=0.0, roll=0.0):
    """pos: the ring at its top. ends: where the two chain ends go (or None: no chain)."""
    M0 = Matrix.Translation(pos) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "X") @ Matrix.Rotation(roll, 4, "Y") @ Matrix.Scale(size, 4) @ Matrix.Translation((-0.37, 0, -0.52))
    LOCK_B.matrix_world = M0
    LOCK_F.matrix_world = M0 @ Matrix.Rotation(-open_, 4, "Z")
    for o in LOCKET:
        o.hide_render = False
    n = len(CHAIN) // 2
    for i, o in enumerate(CHAIN):
        if ends is None:
            o.hide_render = True
            continue
        e = Vector(ends[i // n])
        k = (i % n) / (n - 1)
        p = Vector(pos).lerp(e, k) - Vector((0, 0, sag * math.sin(k * math.pi)))
        o.matrix_world = Matrix.Translation(p) @ Matrix.Scale(size * 0.055, 4)


# ---- the fort, from the game's own map
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(F.ASSETS, "places", "hampi.glb"))
FORT = [o for o in bpy.data.objects if o not in before]
for o in FORT:
    if o.type == "MESH" and o.name.startswith(("Boulder", "Pebble")):
        p = o.matrix_world.translation
        if abs(p.x) < 5.5 and 4 < p.y < 21:   # a clear stage
            o.hide_render = True
WET = []
for m in {m for o in FORT if o.type == "MESH" for m in o.data.materials if m}:
    nt = m.node_tree
    b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if b is None:
        continue
    if m.name.startswith("MI_Torch"):
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (1.0, 0.42, 0.08, 1), 6.0
        continue
    geo, nz, bp, mr = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeTexNoise", "ShaderNodeBump", "ShaderNodeMapRange"))
    ground = m.name.startswith("MI_Hampi_Ground")
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = (0.7 if ground else 2.2), 6.0
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = (0.25 if ground else 0.35), 0.06
    nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
    nt.links.new(nz.outputs[0], bp.inputs["Height"])
    if not b.inputs["Normal"].links:
        nt.links.new(bp.outputs[0], b.inputs["Normal"])
    for l in list(b.inputs["Roughness"].links):
        nt.links.remove(l)
    nt.links.new(nz.outputs[0], mr.inputs[0])   # rain lies in puddles: patches of near-mirror
    mr.inputs[1].default_value, mr.inputs[2].default_value = 0.42, 0.60
    dry = FILM == "farewell"
    mr.inputs[3].default_value, mr.inputs[4].default_value = (0.10, 0.45) if ground and not dry else (0.35, 0.75)
    nt.links.new(mr.outputs[0], b.inputs["Roughness"])
    if b.inputs["Base Color"].links:            # wet stone is darker
        hs = nt.nodes.new("ShaderNodeHueSaturation")
        hs.inputs["Value"].default_value = 0.42 if not dry else 0.7
        nt.links.new(b.inputs["Base Color"].links[0].from_socket, hs.inputs["Color"])
        nt.links.new(hs.outputs[0], b.inputs["Base Color"])
    else:
        k = 0.45 if not dry else 0.75
        b.inputs["Base Color"].default_value = (*[q * k for q in b.inputs["Base Color"].default_value[:3]], 1)

# ---- the sky: a drum with rolling storm cloud, or the clear end of a night
DAWN = FILM == "farewell"
sky_m = F.sky_wall("Sky", *(((0.95, 0.42, 0.20), (0.34, 0.22, 0.36), (0.025, 0.045, 0.13)) if DAWN else ((0.060, 0.085, 0.10), (0.030, 0.040, 0.055), (0.012, 0.015, 0.024))), -4, 95 if DAWN else 80, 1.0)
nt = sky_m.node_tree
SKY_B = nt.nodes["Principled BSDF"]
if not DAWN:
    geo, mp, nz, rp, ml = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeMapping", "ShaderNodeTexNoise", "ShaderNodeValToRGB", "ShaderNodeMixRGB"))
    mp.inputs["Scale"].default_value = (0.022, 0.022, 0.050)
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value, nz.inputs["Distortion"].default_value = 1.0, 7.0, 0.8
    rp.color_ramp.elements[0].position, rp.color_ramp.elements[1].position = 0.35, 0.70
    rp.color_ramp.elements[0].color, rp.color_ramp.elements[1].color = (0.25, 0.25, 0.25, 1), (2.6, 2.6, 2.6, 1)
    ml.blend_type, ml.inputs[0].default_value = "MULTIPLY", 1.0
    src = SKY_B.inputs["Emission Color"].links[0].from_socket
    CLOUD = mp
    nt.links.new(geo.outputs["Position"], mp.inputs["Vector"])
    nt.links.new(mp.outputs[0], nz.inputs["Vector"])
    nt.links.new(nz.outputs[0], rp.inputs[0])
    nt.links.new(src, ml.inputs[1])
    nt.links.new(rp.outputs[0], ml.inputs[2])
    nt.links.new(ml.outputs[0], SKY_B.inputs["Emission Color"])
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=64, radius1=170, radius2=170, depth=170, matrix=Matrix.Translation((0, 0, 75)))
drum = F.obj("SkyDrum", bm, sky_m)
drum.visible_shadow = drum.visible_diffuse = False
starm = F.mat("Star", (0, 0, 0), 1, emit=(0.85, 0.92, 1.0), strength=3.0)
starm["film_nofog"] = True
bigm = F.mat("StarNew", (0, 0, 0), 1, emit=(1.0, 0.93, 0.75), strength=26.0)
bigm["film_nofog"] = True
STARS, NEWSTAR = [], None
if DAWN:
    bm = bmesh.new()
    for i in range(240):
        a, z = R.uniform(0, math.tau), R.uniform(40, 150)
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=R.uniform(0.10, 0.28), matrix=Matrix.Translation((math.cos(a) * 160, math.sin(a) * 160, z)))
    STARS.append(F.obj("Stars", bm, starm))
    bm = bmesh.new()                  # the one new star, with four long thin rays
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.5)
    for ax, l in (("Y", 1), ("X", 1)):
        for s in (1, -1):
            pass
    for dx, dz, l in ((1, 0, 5), (-1, 0, 5), (0, 1, 8), (0, -1, 8)):
        q = [bm.verts.new((dz * 0.22, 0, dx * 0.22)), bm.verts.new((-dz * 0.22, 0, -dx * 0.22)), bm.verts.new((dx * l, 0, dz * l))]
        bm.faces.new(q)
    NEWSTAR = F.obj("StarNew", bm, bigm, False, (-22, -150, 62))
boltm = F.mat("Bolt", (0, 0, 0), 1, emit=(0.80, 0.88, 1.0), strength=40.0)
boltm["film_nofog"] = True
BOLTS = []
for i, tl in enumerate(LIGHTNING):
    r = random.Random(40 + i)
    x, y, z = (-46, 34, -18, 58, 22)[i % 5], 120, 95
    pts = [Vector((x, y, z))]
    bm = bmesh.new()
    while pts[-1].z > 8:
        p = pts[-1] + Vector((r.uniform(-6, 6), 0, -r.uniform(3, 8)))
        pts.append(p)
        if r.random() < 0.35:
            q = [p]
            for _ in range(r.randint(2, 5)):
                q.append(q[-1] + Vector((r.uniform(-7, 7), 0, -r.uniform(2, 6))))
            F.tube(bm, q, 0.10, 4)
    F.tube(bm, pts, 0.28, 5)
    BOLTS.append(F.obj("Bolt", bm, boltm))

# ---- rain: thin streaks round the camera, and small crowns where drops land
rain = F.Snow(1500, (11, 11, 7), 0.0030, 5, 0.30)
RAIN_N = 260
sm = F.mat("Splash", (0.7, 0.8, 0.9), 0.3, emit=(0.6, 0.75, 0.9), strength=0.35)
_sm = bpy.data.meshes.new("Splash")
_sm.from_pydata([(0, 0, 0)] * (RAIN_N * 9), [], [(i * 9 + k * 3, i * 9 + k * 3 + 1, i * 9 + k * 3 + 2) for i in range(RAIN_N) for k in range(3)])
_sm.materials.append(sm)
SPLASH = bpy.data.objects.new("Splash", _sm)
SPLASH.visible_shadow = False
bpy.context.scene.collection.objects.link(SPLASH)


def splashes(t, centre, on=True):
    SPLASH.hide_render = not on
    co = []
    for i in range(RAIN_N):
        ph = i * 0.618
        n = int(t * 5 + ph)
        k = (t * 5 + ph) % 1.0
        r = random.Random(i * 7919 + n)
        x, y = centre[0] + r.uniform(-4, 4), centre[1] + r.uniform(-4, 4)
        h, w = 0.045 * math.sin(k * math.pi), 0.012 + 0.030 * k
        for j in range(3):
            a = j * 2.09 + ph
            cx, sx = math.cos(a), math.sin(a)
            co += [x + cx * w, y + sx * w, 0.012, x + cx * w * 1.2 - sx * 0.006, y + sx * w * 1.2 + cx * 0.006, 0.012, x + cx * w * 1.7, y + sx * w * 1.7, 0.012 + h]
    _sm.vertices.foreach_set("co", co)
    _sm.update()


# ---- the spirit: a see-through outline of light, like the game's own
def ghost_mat():
    m = bpy.data.materials.new("Ghost")
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    nt.nodes.remove(nt.nodes["Principled BSDF"])
    em, tr, ms, lw, geo, pw, ad, bk, fade = (N(k) for k in ("ShaderNodeEmission", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader", "ShaderNodeLayerWeight", "ShaderNodeNewGeometry",
                                                            "ShaderNodeMath", "ShaderNodeMath", "ShaderNodeMath", "ShaderNodeMath"))
    em.inputs[0].default_value, em.inputs[1].default_value = (*((0.16, 0.46, 1.0) if G == "Ash" else (1.0, 0.30, 0.55)), 1), 2.4
    lw.inputs[0].default_value = 0.5
    pw.operation, pw.inputs[1].default_value = "POWER", 1.5
    ad.operation, ad.inputs[1].default_value = "MULTIPLY_ADD", 0.80
    ad.inputs[2].default_value = 0.09
    bk.operation, bk.inputs[0].default_value = "SUBTRACT", 1.0
    fade.operation = "MULTIPLY"
    last = N("ShaderNodeMath")
    last.operation = "MULTIPLY"
    L(lw.outputs["Facing"], pw.inputs[0])
    L(pw.outputs[0], ad.inputs[0])
    L(geo.outputs["Backfacing"], bk.inputs[1])
    L(ad.outputs[0], fade.inputs[0])
    L(bk.outputs[0], fade.inputs[1])
    L(fade.outputs[0], last.inputs[0])
    thin, keep = N("ShaderNodeAttribute"), N("ShaderNodeMath")      # the veil thins out towards its hem
    thin.attribute_name = "thin"
    keep.operation, keep.inputs[1].default_value, keep.inputs[2].default_value = "MULTIPLY_ADD", -1.0, 1.0
    veil = N("ShaderNodeMath")
    veil.operation = "MULTIPLY"
    L(thin.outputs["Fac"], keep.inputs[0])
    L(last.outputs[0], veil.inputs[0])
    L(keep.outputs[0], veil.inputs[1])
    L(veil.outputs[0], ms.inputs[0])
    L(tr.outputs[0], ms.inputs[1])
    L(em.outputs[0], ms.inputs[2])
    L(ms.outputs[0], out.inputs["Surface"])
    m["film_nofog"] = True
    return m, last


class Veil:
    """A spirit has no legs: from the belt down it is one soft veil with a wavy hem that floats and trails behind."""
    SEGS, ROWS, LONG = 96, 32, 0.52

    def __init__(self, actor, m):
        self.a, self.t, self.over, self.trail = actor, 0.0, 0.0, 0.14
        n, rows = self.SEGS, self.ROWS
        me = bpy.data.meshes.new(actor.name + "Veil")
        me.from_pydata([(0, 0, 0)] * (n * rows), [], [(i * n + k, (i + 1) * n + k, (i + 1) * n + (k + 1) % n, i * n + (k + 1) % n) for i in range(rows - 1) for k in range(n)])
        me.materials.append(m)
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.attributes.new("thin", "FLOAT", "POINT").data.foreach_set("value", [0.55 * (i / (rows - 1)) if i < rows - 2 else -0.9 for i in range(rows) for _ in range(n)])
        self.o = bpy.data.objects.new(actor.name + "Veil", me)
        self.o.visible_shadow = False
        bpy.context.scene.collection.objects.link(self.o)
        actor.objs.append(self.o)
        self.inv = actor.arm.data.bones["pelvis"].matrix_local.inverted()

    def path(self, s, t):
        """How far forward and down the middle of the veil is after s metres of cloth."""
        q = s / self.LONG
        fwd = self.over * (1 - math.exp(-2.2 * s / self.over)) if self.over else -self.trail * q * q
        down = s if not self.over else max(0.0, s - self.over * 0.75 * (1 - math.exp(-2.2 * s / self.over)))
        return Vector((0.045 * q * q * math.sin(t * 1.7 - q * 3.0), -fwd, -down))

    def update(self):
        t, n = self.t, self.SEGS
        for f in GFADES:
            f.inputs[0].default_value = GFADE.inputs[1].default_value
        A = self.a.arm.matrix_world
        W = A @ self.a.arm.pose.bones["pelvis"].matrix @ self.inv
        top = W @ Vector((0, 0.0, 0.80))
        turn = A.to_3x3().normalized()
        co = []
        for i in range(self.ROWS):
            q = i / (self.ROWS - 1)
            rx, ry = 0.142 + 0.075 * smooth(0, 0.7, q), 0.108 + 0.085 * smooth(0, 0.7, q)
            for k in range(n):
                th = k / n * math.tau
                hem = 1 + q * (0.17 * math.sin(6 * th + 0.9 * t) + 0.07 * math.sin(2 * th - 0.7 * t))
                s = q * self.LONG * hem
                c = self.path(s, t)
                d = Vector((0, 0, -1)).lerp((self.path(s + 0.01, t) - c).normalized(), smooth(0, 0.25, q)).normalized()
                side = Vector((1, 0, 0))
                up = side.cross(d).normalized()
                r = 1 + 0.11 * q * math.sin(7 * th + 0.7 * math.sin(t * 0.9) + 2 * q)
                co += list(top + turn @ (c + side * math.cos(th) * rx * r + up * math.sin(th) * ry * r * (1 + 0.95 * min(0.0, d.y) if math.sin(th) < 0 else 1)))     # over a lap it lies flat
        self.o.data.vertices.foreach_set("co", co)
        self.o.data.update()


GFADES = []


def solid_when_there(m):
    """Eyes and brows stay solid on the spirit, so its face can be read; they come and go with the rest of it."""
    m = m.copy()
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    was = out.inputs["Surface"].links[0].from_socket
    mix_, tr, f = (nt.nodes.new(k) for k in ("ShaderNodeMixShader", "ShaderNodeBsdfTransparent", "ShaderNodeMath"))
    f.operation, f.inputs[1].default_value = "MULTIPLY", 0.92
    nt.links.new(f.outputs[0], mix_.inputs[0])
    nt.links.new(tr.outputs[0], mix_.inputs[1])
    nt.links.new(was, mix_.inputs[2])
    nt.links.new(mix_.outputs[0], out.inputs["Surface"])
    GFADES.append(f)
    return m


ghost = None
if FILM in ("sacrifice", "farewell"):
    ghost = hero(G)
    GM, GFADE = ghost_mat()
    if getattr(ghost, "skirt", None):
        ghost.objs.remove(ghost.skirt.o)
        bpy.data.objects.remove(ghost.skirt.o)
    for o in ghost.meshes:            # no legs, and no layers under the armour to show through
        bm = bmesh.new()
        bm.from_mesh(o.data)
        under = "Plate" not in o.name and "Pauldron" not in o.name
        bmesh.ops.delete(bm, geom=[f for f in bm.faces for c in (f.calc_center_median(),) if (abs(c.x) < 0.24 and c.z < 0.79) or (under and abs(c.x) < 0.15 and c.z < 1.10)], context="FACES_ONLY")     # the points stay: the face counts on their order
        bm.to_mesh(o.data)
        bm.free()
    ghost.skirt = Veil(ghost, GM)
    for o in ghost.objs:
        if o.type == "MESH":
            for i in range(len(o.data.materials)):
                o.data.materials[i] = solid_when_there(o.data.materials[i]) if o in (ghost.face.eyes, ghost.face.brow) else GM
            o.modifiers.remove(o.modifiers["Thick"]) if "Thick" in o.modifiers else None
            o.visible_shadow = False
    CAST.append(ghost)
    if FILM == "farewell" or True:
        WHO[G + "Ghost"] = ghost
mote_m = F.mat("Mote", (0, 0, 0), 1, emit=(1.0, 0.80, 0.42), strength=9.0)
mote_m["film_nofog"] = True
_mote = bpy.data.meshes.new("Mote")
bm = bmesh.new()
bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
bm.to_mesh(_mote)
bm.free()
_mote.materials.append(mote_m)
MOTES = []
for i in range(110):
    o = bpy.data.objects.new("Mote", _mote)
    o.visible_shadow = False
    bpy.context.scene.collection.objects.link(o)
    MOTES.append((o, R.uniform(0, 1), R.uniform(0, math.tau), R.uniform(0.4, 1.0), R.uniform(0, 1)))


def motes(t, a, b, amount, spread=0.2, rise=0.8, to=None):
    """Sparks of life: they drift up from a body (a = low, b = high), or stream from it to a point."""
    a, b = Vector(a), Vector(b)
    for i, (o, ph, an, v, h) in enumerate(MOTES):
        k = (t * v * 0.45 + ph) % 1.0
        o.hide_render = i / len(MOTES) >= amount
        p = a.lerp(b, h) + Vector((math.cos(an + t), math.sin(an + t), 0)) * spread * (0.6 + 0.4 * k)
        p = p.lerp(Vector(to), k * k * (3 - 2 * k)) + Vector((0, 0, 0.35 * math.sin(k * math.pi))) if to is not None else p + Vector((0, 0, rise * k))
        o.location = p
        s = 0.012 * v * math.sin(k * math.pi)
        o.scale = (s, s, s)


# ---- the giant's fall: rocks along his bones, dropping from the top down
ROCKS = []
if FILM == "farewell":
    for i in range(96):
        s = R.uniform(0.12, 0.34)
        ROCKS.append((F.rock(f"Rubble{i}", i, (s, s * R.uniform(.7, 1), s * R.uniform(.6, .9)), (GREY, DARK, PURP)[i % 3 if i % 6 else 0], 2, 0.4, True), R.random(), R.random(), R.random(),
                      Vector((R.uniform(-1, 1), R.uniform(-1, 1), 0)), R.uniform(-3, 3)))
        rest_attr(ROCKS[-1][0])
dustm = F.mat("StoneDust", (0.30, 0.27, 0.25), 1.0)
KD = F.Burst("KneeDust", 70, GP + Vector((0, -0.5, 0.1)), KNEEL, dustm, 3.4, 1.8, 0.035, 5, 1.1)
BD = F.Burst("FallDust", 90, GP + Vector((0, -0.4, 0.5)), BREAK + 0.5, dustm, 3.6, 2.2, 0.035, 7, 1.1)
XD = F.Burst("BlowDust", 90, HP + Vector((0, 0, 0.1)), BLOW, dustm, 5.0, 3.2, 0.04, 8, 0.7)

# ---- the bench of fallen stone, and the last camp
SEAT = Vector((0.0, 6.0, 0.0))
if DAWN:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=9, use_grid_fill=True)
    for v_ in bm.verts:
        p = Vector((v_.co.x * 2.5, v_.co.y * 0.50, v_.co.z * 0.42))
        v_.co = p + Vector((0, 0, 0.028)) * noise.noise(p * 3) + Vector((noise.noise(p * 4), noise.noise(p * 4 + Vector((5, 0, 0))), 0)) * 0.03
    F.obj("Bench", bm, F.mat("BenchStone", (0.26, 0.21, 0.17), 0.8, bump=0.6, bump_scale=9, vary=0.3), True, SEAT + Vector((0, 0.30, 0.185)))
CX = Vector((300.0, 0.0, 0.0))
fire = None
if DAWN:
    snowm = F.mat("SnowGround", (0.78, 0.84, 0.94), 0.75, bump=0.35, bump_scale=3.0)
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=80, y_segments=80, size=16)
    for v_ in bm.verts:
        v_.co.z = 0.10 * noise.noise(Vector((v_.co.x * .5, v_.co.y * .5, 0))) * min(1, max(0, v_.co.length - 2.5))
    F.obj("CampSnow", bm, snowm, True, CX)
    woodm = F.mat("Wood", (0.20, 0.11, 0.055), 0.9, bump=0.6, bump_scale=14, vary=0.4)
    bm = bmesh.new()
    F.tube(bm, [(-0.95 + i * 0.19, 0.20 + 0.02 * math.sin(i), 0.23) for i in range(11)], [0.17 + 0.012 * math.sin(i * 1.7) for i in range(11)], 14)
    F.obj("CampLog", bm, woodm, True, CX)
    stonem = F.mat("CampStone", (0.24, 0.23, 0.24), 0.95, bump=0.5, bump_scale=8, vary=0.25)
    FP = CX + Vector((0.80, -0.70, 0.04))
    for i in range(10):
        a = i / 10 * math.tau
        F.rock(f"CampRing{i}", i + 3, (0.10, 0.085, 0.075), stonem, 2, 0.3, False, FP + Vector((math.cos(a) * 0.38, math.sin(a) * 0.38, 0.02)))
    fire = F.Fire("LastFire", 0.29, 26, 2, 95)
    steel = F.mat("Steel", (0.6, 0.6, 0.62), 0.28, 1.0)
    chai = F.mat("Chai", (0.42, 0.20, 0.08), 0.3)
    slab = F.rock("CampTable", 5, (0.42, 0.26, 0.11), stonem, 4, 0.12, False, CX + Vector((-0.05, -1.05, 0.03)))
    for dx in (-0.17, 0.09):
        F._lathe("Cup", [(0.001, 0.0), (0.034, 0.0), (0.045, 0.10), (0.041, 0.10), (0.036, 0.082), (0.001, 0.082)], steel, 1, 1, 28).location = CX + Vector((dx, -1.10, 0.142))
        F._lathe("Tea", [(0.038, 0.084), (0.001, 0.0845)], chai, 1, 1, 24).location = CX + Vector((dx, -1.10, 0.142))
    pine = F.mat("PineDark", (0.02, 0.045, 0.05), 0.95)
    for i in range(26):
        a, dd = R.uniform(0.15, math.pi - 0.15), R.uniform(6, 14)
        bm = bmesh.new()
        h = R.uniform(3.5, 6)
        for k in range(5):
            bmesh.ops.create_cone(bm, cap_ends=True, segments=11, radius1=1.25 * (1 - k * .17), radius2=0.05, depth=h * .34, matrix=Matrix.Translation((0, 0, h * (.2 + k * .17))) @ Matrix.Rotation(k, 4, "Z"))
        F.obj("CampPine", bm, pine, False, CX + Vector((math.cos(a) * dd, math.sin(a) * dd, 0)))
    camp = {n: F.Actor(f"characters/{n.lower()}_manali.glb", ["Sitting_Idle_Loop"], n + "Camp") for n in ("Ana", "Ash")}   # the clothes of that night
    spare = F.Actor("characters/villain.glb", ["Idle_Loop"], "Spare")
    F.dress(camp["Ana"], camp["Ash"], spare)
    CAST += [camp["Ana"], camp["Ash"], spare]
    flakes = F.Snow(420, (10, 10, 6), 0.012, 3)

# ---- the people he has turned
CROWD = []
if FILM == "puppets":
    for i, (f, clip) in enumerate((("zombie_jogger", "Zombie_Walk_Fwd_Loop"), ("zombie_commuter", None), ("monk", None), ("zombie_jogger", "Zombie_Walk_Fwd_Loop"), ("trekker", None), ("zombie_commuter", None))):
        import struct
        raw = open(os.path.join(F.ASSETS, f"characters/{f}.glb"), "rb").read(2 << 20)
        have = [q["name"] for q in json.loads(raw[20:20 + struct.unpack("<I", raw[12:16])[0]])["animations"]]
        idle = next((q for q in have if "Zombie_Idle" in q), next(q for q in have if "Idle" in q))
        z = F.Actor(f"characters/{f}.glb", [idle], f"Puppet{i}")
        z.idle = idle
        for o in z.meshes:
            for k, m in enumerate(o.data.materials):
                if "Eye" in m.name and "row" not in m.name:
                    o.data.materials[k] = F.mat(f"PuppetEye{i}", (0.02, 0.03, 0.02), 0.3, emit=(0.25, 1.0, 0.35), strength=7.0)
        CROWD.append(z)
    CAST += CROWD
EYE = {}
for who in (ana, ash):                # their own eyes can be lit green by the curse
    for i, m in enumerate(who.face.eyes.data.materials):
        EYE.setdefault(who.name, []).append(next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"))

# ---- lights
if not DAWN:                          # the storm light on the gate tower, so the place can be read
    F.light("AREA", (-26, 14, 20), 9000, (0.45, 0.62, 0.95), 12, (0, 44, 14)).visible_glossy = False    # no water-like glare on the wall
    F.light("AREA", (20, 26, 3), 1500, (1.0, 0.50, 0.20), 6, (4, 44, 8))
sun = F.light("SUN", (0, 0, 20), 0.0, (0.60, 0.74, 1.0), 0.2, (0, 0, 0))
sun.rotation_euler = (Vector((0.45, -0.75, -0.9))).to_track_quat("-Z", "Y").to_euler()    # from behind the fort, over the left shoulder
bolt = F.light("SUN", (0, 0, 20), 0.0, (0.80, 0.88, 1.0), 0.05, (0, 0, 0))
sun.visible_glossy = False           # else the moonlight gleams on the wet hilltops like something floating in the sky
bolt.rotation_euler = (Vector((-0.5, 0.35, -0.8))).to_track_quat("-Z", "Y").to_euler()
key, fill, rim = (F.light("AREA", (0, 0, 3), 0, c_, s_, (0, 0, 0)) for c_, s_ in (((0.78, 0.86, 1.0), 1.4), ((1.0, 0.60, 0.32), 1.6), ((0.55, 0.75, 1.0), 1.0)))
glow = F.light("POINT", GP + Vector((0, -1.6, 1.8)), 0, (0.2, 1.0, 0.4), 0.5)
life = F.light("POINT", HP, 0, (1.0, 0.72, 0.32), 0.25)
for x, y in ((-8, 31), (8, 31), (-23, 8), (23, 8), (-23, -8), (23, -8), (-6, -27), (6, -27)):
    F.light("POINT", (x, y, 3.3), 260 if not DAWN else 60, (1.0, 0.50, 0.18), 0.3)

F.fog_all()
F.cheap_light()
print("built", round(time.time() - T0, 1), "s", TOTAL, "frames")


for o in bpy.data.objects:            # lamps light the scene, they are never seen in it
    if o.type == "LIGHT":
        o.visible_camera = False


# ------------------------------------------------------------------ acting helpers
def lamp(o, pos, to, e):
    o.location = pos
    o.rotation_euler = (Vector(to) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    o.data.energy = e


def legs_straight(who, k):
    for pb in who.arm.pose.bones:
        if pb.name.startswith(("thigh", "calf", "foot", "ball")):
            pb.rotation_quaternion = pb.rotation_quaternion.slerp(Quaternion(), k)
    bpy.context.view_layer.update()


def kneel(who, k, x, y, face, scale=1.0, both=True, clip_t=0.0, low=0.0, wide=0.0):
    """Down on both knees (or one). low: how far they sink back on their heels."""
    who.hide(False)
    who.place(x, y, -(0.335 + 0.13 * low) * scale * k, face, scale)
    who.play("Idle_Loop", clip_t)
    legs_straight(who, k)
    who.turn("thigh_r", (1, 0, 0), -38 * low * k)
    who.turn("calf_r", (1, 0, 0), (88 + 46 * low) * k)
    who.turn("foot_r", (1, 0, 0), 30 * k)
    if both:
        who.turn("thigh_l", (1, 0, 0), -38 * low * k)
        who.turn("calf_l", (1, 0, 0), (88 + 46 * low) * k)
        who.turn("foot_l", (1, 0, 0), 30 * k)
    else:
        who.turn("thigh_l", (1, 0, 0), -92 * k)
        who.turn("calf_l", (1, 0, 0), 92 * k)
        who.turn("thigh_l", (0, 0, 1), wide * k)


def giant(t, k=1.0, bow=14.0, head=8.0, breath=1.0, first=0.5):
    kneel(man, k, GP.x, GP.y, (0.10, -1), GIANT, False, t * 0.45, wide=16)
    man.turn("spine_01", (1, 0, 0), bow * first * k + 1.5 * breath * math.sin(t * 1.4))
    man.turn("spine_03", (1, 0, 0), bow * (1 - first) * k)
    man.turn("Head", (1, 0, 0), head)


def stand(who, t, x, y, face, seed=0.0, clip="Idle_Loop", rate=0.8):
    who.hide(False)
    who.place(x, y, 0.0, face)
    who.play(clip, t * rate + seed)


def sit(who, t, x, y, z=0.0, lean=0.0, to=0.0, nod=0.0):
    who.hide(False)
    who.place(x, y, z, (0, -1))
    who.play("Sitting_Idle_Loop", t + x * 3)
    who.turn("spine_01", (0, 1, 0), lean)
    who.turn("spine_03", (0, 1, 0), lean * 0.7)
    who.turn("neck_01", (0, 0, 1), to * 0.4)
    who.turn("Head", (0, 0, 1), to * 0.6)
    who.turn("Head", (1, 0, 0), nod)


def bone(who, name, off=(0, 0, 0)):
    return who.arm.matrix_world @ who.arm.pose.bones[name].head + Vector(off)


def talk(who, t, on, amp=2.0):
    if on:
        who.turn("Head", (1, 0, 0), amp * math.sin(t * 7.5) * (0.6 + 0.4 * math.sin(t * 2.3)))
        who.turn("Head", (0, 1, 0), amp * 0.6 * math.sin(t * 3.7))


def speaking(who, shot, u):
    return any(s == shot and w == who and a <= u <= b for s, a, b, w, _ in LINES)


def face_each(t, gap=0.36, y=None, lean=0.0):
    """Ana on the left of the picture, Ash on the right, turned to each other."""
    y = HP.y if y is None else y
    stand(ana, t, -gap, y, (1, -0.18))
    stand(ash, t, gap, y, (-1, -0.18), 1.3)
    for w in (ana, ash):
        w.turn("spine_01", (1, 0, 0), lean)


def flash(t):
    v_ = 0.0
    for tl in LIGHTNING:
        d_ = t - tl
        if 0 <= d_ < 0.9:
            v_ = max(v_, math.exp(-d_ * 7) + 0.75 * (0.16 < d_) * math.exp(-max(0, d_ - 0.16) * 9))
    return min(1.0, v_)


GREEN, GOLD = (0.20, 1.0, 0.38), (1.0, 0.50, 0.10)
START_POSE = {}


# ------------------------------------------------------------------ the scenes as a function of time
def stage(t):
    global stay
    stay = HERO[S]
    name, u = SHOTS[-1][0], 0.0
    for n, d_ in SHOTS:
        if t < START[n][0] + d_ - 1e-6:
            name, u = n, t - START[n][0]
            break
    dur = START[name][1]
    q = smooth(0, dur, u)
    WHO.update(HERO)                  # whose head a speech bubble points at
    if ghost and name in ("spirit", "bench", "smile"):
        WHO[G] = ghost
    if name == "two_cups":
        WHO[S] = camp[S]
    lin = u / dur
    for w in CAST:
        w.hide(True)
    key.visible_glossy = fill.visible_glossy = name != "still"      # there the puddle would mirror the lamps as a white pool
    ana.sitting = name in ("bench", "smile") and stay is ana
    if ghost:
        ghost.skirt.t, ghost.skirt.over = t, 0.20 if name in ("bench", "smile") else 0.0
    ana.lying = name == "still" or (name in ("fallen", "spirit") and gone is ana)
    for o in LOCKET + BOLTS + [o for o, *_ in ROCKS]:
        o.hide_render = True
    for b in (KD, BD, XD):
        b.update(t)
        if t - b.t0 > 1.6 or (b is XD and name == "still"):   # dust settles into the wet and is gone; the quiet shot starts clean
            for o in b.o:
                o.hide_render = True
    ana.face.set(t, worry=0.9, seed=0.0)
    ash.face.set(t, worry=0.7, seed=1.4)
    if ghost:
        ghost.face.set(t, worry=0.8, seed=0.8)
        GFADE.inputs[1].default_value = 1.0
    for who in EYE:
        for b in EYE[who]:
            b.inputs["Emission Strength"].default_value = 0.0
    motes(t, HP, HP, 0.0)
    key.data.color, fill.data.color = (0.78, 0.86, 1.0), (1.0, 0.60, 0.32)
    for l_ in (key, fill, rim):
        l_.data.energy = 0          # a lamp a shot does not set stays off, so a frame never depends on the one before it
    life.data.energy = 0
    pulse = 0.85 + 0.15 * math.sin(t * 2.6)
    set_cracks(GREEN, 5.0 * pulse)
    glow.data.energy, glow.data.color = 130 * pulse, GREEN
    glow.location = GP + Vector((0, -1.5, 1.7))
    fl = flash(t)
    if not DAWN:
        for tl, o in zip(LIGHTNING, BOLTS):
            o.hide_render = not (0 <= t - tl < 0.09 or 0.16 < t - tl < 0.26)
        CLOUD.inputs["Location"].default_value = (t * 0.012, t * 0.006, t * 0.01)
        SKY_B.inputs["Emission Strength"].default_value = 1.0 + 5.0 * fl
        F.sky((0.10, 0.14, 0.20), 0.55 + 1.0 * fl)
        F.set_fog(tuple(mix(a, b, fl * 0.6) for a, b in zip((0.030, 0.042, 0.055), (0.22, 0.27, 0.36))), 0.013, 9.0)
        sun.data.energy, bolt.data.energy = 1.3, 3.2 * fl
    else:
        F.sky((0.42, 0.36, 0.44), 0.75)
        F.set_fog((0.62, 0.38, 0.32), 0.008, 14.0)
        SKY_B.inputs["Emission Strength"].default_value = 1.0
        sun.data.energy, sun.data.color = 0.0, (1.0, 0.72, 0.50)
        bolt.data.energy = 0
    raining = not DAWN
    s_ana, s_ash, s_man = (speaking(w, name, u) for w in ("Ana", "Ash", BOSS))
    s_g, s_s = speaking(G, name, u), speaking(S, name, u)
    left, right = (ana, ash)

    # ================================================= before the choice
    if name == "fort":
        k = smooth(1.7, 2.9, u)
        k = k * k
        giant(t, k, 16, 4 + 8 * k)
        for w, x in ((ana, -0.42), (ash, 0.42)):
            stand(w, t, x, HP.y - 0.6, (0.0, 1), x)
        hit = max(0.0, t - KNEEL)
        lamp(key, (-3, 5, 4), HP, 60)
        lamp(rim, (3, 14, 3), HP, 60)
        glow.data.energy = 420 * pulse
        glow.location = GP + Vector((0, -2.0, mix(3.2, 1.8, k)))
        F.aim(cam, (mix(1.7, 1.1, q), mix(3.2, 4.4, q), mix(0.70, 0.95, q)), (mix(-0.3, 0, q), 17, mix(2.9, 2.2, q)), 27, None, shake=0.05 * math.exp(-hit * 3) * (hit > 0) + 0.006, t=t)
    elif name == "knees":
        giant(t, 1.0, 16, 2 + 6 * math.sin(u * 0.6))
        talk(man, t, s_man, 1.8)
        lamp(key, GP + Vector((-2.6, -3.4, 3.4)), GP + Vector((0, 0, 2)), 130)
        lamp(rim, GP + Vector((2.2, 1.4, 3.6)), GP + Vector((0, 0, 2)), 160)
        F.aim(cam, GP + Vector((mix(1.9, 1.35, q), mix(-5.4, -4.5, q), mix(0.9, 1.15, q))), GP + Vector((0.45, -0.3, mix(2.35, 2.50, q))), 34, GP + Vector((0, -0.6, 2.2)), 2.2, shake=0.006, t=t)
    elif name == "locket":
        giant(t, 1.0, 22, 24)
        talk(man, t, s_man, 1.2)
        chest = bone(man, "spine_03", (0.0, -1.02, 0.02))
        man.reach("l", chest + Vector((0.22, 0.20, 0.02)), 1.0, fingers=(-1, -0.2, 0.25), palm=(-0.1, 1, -0.1))
        man.fist("l", 40)
        fist = bone(man, "middle_01_l", (0, -0.05, -0.05))
        sw = 0.10 * math.sin(t * 1.7)
        put_locket(fist + Vector((sw * 0.3, -0.03, -0.20)), 0.30, 0.25 + 0.5 * math.sin(t * 0.9), 0.0, (fist, fist + Vector((0.04, 0.02, 0))), 0.0, 0, sw)
        look = fist + Vector((0, 0, 0.02))
        lamp(key, look + Vector((-1.3, -1.6, 0.8)), look, 46)
        lamp(fill, look + Vector((1.6, -1.4, -0.2)), look, 26)
        lamp(rim, GP + Vector((2.2, 1.4, 3.6)), look, 150)
        glow.data.energy = 60 * pulse
        F.aim(cam, look + Vector((mix(0.62, 0.40, q), mix(-2.60, -2.36, q), -0.28)), look + Vector((-0.02, 0, mix(-0.04, -0.06, q))), 44, fist + Vector((0, 0, -0.2)), 2.4, t=t)
    elif name == "two":
        giant(t, 1.0, 16, 8)
        turn = smooth(2.6, 3.5, u)
        for w, x, sgn, sp in ((ana, -0.30, 1, s_ana), (ash, 0.30, -1, s_ash)):
            stand(w, t, x, HP.y, (sgn * 0.45, -1), x)
            w.turn("neck_01", (0, 0, 1), sgn * (6 + 10 * turn if w is ana else 10 + 8 * smooth(3.6, 4.3, u)))
            w.turn("Head", (0, 0, 1), sgn * (8 + 22 * turn if w is ana else 4 + 24 * smooth(3.6, 4.3, u)))
            talk(w, t, sp)
        ana.face.set(t, worry=1.0, look=(14 * turn, 2), seed=0.3)
        ash.face.set(t, worry=0.5, look=(-10 * smooth(3.6, 4.2, u), 0), seed=1.6)
        lamp(key, HP + Vector((-1.7, -2.3, 2.3)), HP + Vector((0, 0, 1.2)), 62)
        lamp(fill, HP + Vector((2.2, -1.6, 1.0)), HP + Vector((0, 0, 1.1)), 34)
        lamp(rim, HP + Vector((0.8, 1.9, 2.4)), HP + Vector((0, 0, 1.2)), 60)
        F.aim(cam, HP + Vector((mix(0.25, 0.10, q), mix(-2.75, -2.40, q), 1.20)), HP + Vector((0.0, 0, 1.10)), 44, HP + Vector((0, 0, 1.2)), 2.2, t=t)
    elif name == "close":
        giant(t, 1.0, 16, 8)
        face_each(t, 0.27, lean=3)
        ana.turn("Head", (1, 0, 0), -5)
        ash.turn("Head", (1, 0, 0), 7)
        talk(ana, t, s_ana, 1.4)
        talk(ash, t, s_ash, 1.4)
        ana.face.set(t, worry=1.0, look=(0, 6), seed=0.3)
        ash.face.set(t, worry=0.9, look=(0, -5), seed=1.9)
        lamp(key, HP + Vector((-1.4, -1.9, 2.0)), HP + Vector((0, 0, 1.25)), 40)
        lamp(fill, HP + Vector((1.7, -1.5, 1.1)), HP + Vector((0, 0, 1.2)), 30)
        lamp(rim, HP + Vector((0.2, 1.7, 2.1)), HP + Vector((0, 0, 1.25)), 60)
        F.aim(cam, HP + Vector((mix(-0.18, 0.12, lin), -1.75, 1.27)), HP + Vector((0, 0, 1.22)), 52, HP + Vector((0, -0.05, 1.25)), 1.8, t=t)
    elif name == "hands":
        face_each(t, 0.33)
        k = smooth(0.2, 1.3, u)
        mid = HP + Vector((0, -0.16, mix(0.70, 0.86, k)))
        for w, sd, s_ in ((ana, "r", -1), (ash, "l", 1)):
            pass
        # the hands on the camera's side: Ana's right, Ash's left
        ana.reach("r", mid + Vector((mix(-0.16, -0.055, k), 0, -0.02)), 1.0, fingers=(1, 0, 0.30), palm=(0.1, 0.8, 0.5))
        ash.reach("l", mid + Vector((mix(0.18, 0.060, k), -0.035, 0.01)), 1.0, fingers=(-1, 0.1, 0.20), palm=(-0.1, 0.9, -0.4))
        ana.fist("r", 14 * k)
        ash.fist("l", 24 * k)
        lamp(key, mid + Vector((-0.9, -1.3, 1.0)), mid, 16)
        lamp(fill, mid + Vector((1.2, -1.0, 0.0)), mid, 15)
        lamp(rim, mid + Vector((0.2, 1.4, 0.9)), mid, 30)
        F.aim(cam, mid + Vector((mix(0.10, -0.04, q), -1.15, 0.12)), mid + Vector((0, 0, mix(0.02, 0.10, q))), 48, mid, 1.8, t=t)
    elif name == "ask":
        giant(t, 1.0, 12, -2)
        talk(man, t, s_man, 1.6)
        face_each(t, 0.33)
        mid = HP + Vector((0, -0.16, 0.86))          # still holding on, as in the shot before
        ana.reach("r", mid + Vector((-0.055, 0, -0.02)), 1.0, fingers=(1, 0, 0.30), palm=(0.1, 0.8, 0.5))
        ash.reach("l", mid + Vector((0.060, -0.035, 0.01)), 1.0, fingers=(-1, 0.1, 0.20), palm=(-0.1, 0.9, -0.4))
        ana.fist("r", 14)
        ash.fist("l", 24)
        for w in (ana, ash):
            w.face.set(t, worry=1.0)
        lamp(key, HP + Vector((-2.4, -1.2, 2.2)), HP + Vector((0, 0, 1.1)), 60)
        lamp(rim, HP + Vector((0.4, 2.2, 1.2)), HP + Vector((0, 0, 1.0)), 60)
        lamp(fill, GP + Vector((2.6, -3.4, 2.6)), GP + Vector((0, 0, 1.9)), 100)
        glow.data.energy = 260 * pulse
        F.aim(cam, HP + Vector((0.0, mix(-3.7, -3.1, q), 0.62)), HP + Vector((0, 2.0, mix(1.42, 1.50, q))), 36, HP + Vector((0, 0, 1.2)), 5.0, shake=0.004, t=t)

    # ================================================= the sacrifice: G gives, S lives on
    elif name == "let_go":
        giant(t, 1.0, 16, 10)
        k = smooth(0.0, 1.0, u)
        gx = 0.30 if gone is ash else -0.30
        sx = -gx
        stand(gone, t, gx * 0.72, HP.y + mix(0.0, 0.34, k), (0.10 * -gx, 1), 0.3)
        stand(stay, t, sx * 0.80, HP.y - 0.05, (gx * 1.0, 0.75), 1.1)
        back = smooth(2.2, 3.1, u)
        gone.turn("spine_02", (0, 0, 1), (28 if gx > 0 else -28) * back)
        gone.turn("neck_01", (0, 0, 1), (26 if gx > 0 else -26) * back)
        gone.turn("Head", (0, 0, 1), (40 if gx > 0 else -40) * back)
        wrist = HP + Vector((gx * 0.02, mix(0.10, 0.20, k), 0.76))
        gone.reach("l" if gx > 0 else "r", wrist, 1.0)
        stay.reach("r" if gx > 0 else "l", wrist + Vector((sx * 0.12, -0.03, 0.02)), 1.0, fingers=(gx, 0.6, 0), palm=(0, 0.2, -1))
        stay.fist("r" if gx > 0 else "l", 34)
        talk(stay, t, s_s)
        talk(gone, t, s_g)
        stay.face.set(t, worry=1.0, seed=0.4)
        gone.face.set(t, worry=0.7, smile=0.4 * back, seed=1.2)
        lamp(key, HP + Vector((-sx * 5.5, -2.0, 2.2)), HP + Vector((0, 0.2, 1.1)), 80)
        lamp(rim, HP + Vector((sx * 5, 2.0, 2.3)), HP + Vector((0, 0.2, 1.1)), 70)
        lamp(fill, HP + Vector((sx * 6, -1.9, 1.0)), HP + Vector((0, 0.1, 1.1)), 30)
        F.aim(cam, HP + Vector((gx * mix(6.6, 6.0, q), mix(-2.05, -1.80, q), 1.22)), HP + Vector((0, 0.22, 1.08)), 38, HP + Vector((0, 0.2, 1.2)), 2.8, t=t)
    elif name == "forehead":
        giant(t, 1.0, 16, 10)
        near = smooth(0.0, 1.6, u)
        face_each(t, mix(0.26, 0.205, near), lean=6)
        ana.turn("Head", (1, 0, 0), 2)
        ash.turn("Head", (1, 0, 0), 12)
        cup = smooth(0.3, 1.3, u)
        # G's near hand on S's cheek; S's hand over it
        gs, ss = ("l", "r") if gone is ash else ("r", "l")
        dx = 1 if stay is ash else -1
        cheek = bone(stay, "Head", (-dx * 0.045, -0.105, 0.055))
        gone.reach(gs, cheek + Vector((-dx * 0.05, -0.02, -0.055)), cup, fingers=(dx * 0.75, 0.15, 0.75), palm=(dx * 0.45, 0.9, 0.0))
        gone.open_hand(gs, 0.6 * cup)
        if stay is ana:      # her hand on his elbow, her own elbow out, so the arm stays clear of her breastplate
            stay.reach(ss, bone(gone, "lowerarm_l", (-0.075, -0.05, -0.02)), cup, pole=(-1.0, 0.0, -0.35), fingers=(1, 0.1, 0.35), palm=(0.2, 1, 0.1))
        else:
            stay.reach(ss, bone(gone, "spine_03", (dx * 0.17, -0.08, -0.03)), cup, fingers=(-dx, 0.2, 0.5), palm=(-dx, 0.4, 0))
        stay.open_hand(ss, 0.6 * cup)
        talk(stay, t, s_s, 1.0)
        talk(gone, t, s_g, 1.0)
        stay.face.set(t, worry=1.0, look=(0, 2), seed=0.4, shut=6.3 < u < 8.2)
        gone.face.set(t, worry=0.8, smile=0.7 * smooth(6.4, 7.2, u), seed=1.2)
        lamp(key, HP + Vector((-1.3, -1.8, 1.9)), HP + Vector((0, 0, 1.25)), 36)
        lamp(fill, HP + Vector((1.6, -1.5, 1.1)), HP + Vector((0, 0, 1.2)), 34)
        lamp(rim, HP + Vector((0.1, 1.6, 2.0)), HP + Vector((0, 0, 1.25)), 60)
        F.aim(cam, HP + Vector((mix(0.22, -0.12, lin), mix(-1.85, -1.55, q), 1.25)), HP + Vector((0, 0, 1.21)), 52, HP + Vector((0, -0.05, 1.25)), 1.8, t=t)
    elif name == "walk":
        giant(t, 1.0, 14, 12)
        y = HP.y + 0.5 + 0.62 * u
        gone.hide(False)
        gone.place(0.05, y, 0, (0, 1))
        gone.play("Walk_Loop", t * 0.72)
        stand(stay, t, -0.55 if stay is ana else 0.55, HP.y - 0.55, (0.1, 1), 1.0)
        life.location, life.data.energy = Vector((0.05, y + 0.35, 1.0)), 26 * smooth(0.5, 3.0, u)
        motes(t, (0.05, y, 0.4), (0.05, y, 1.2), 0.45 * smooth(0.8, 3, u), 0.28, 0.6)
        lamp(key, HP + Vector((-2.5, -2.4, 2.4)), HP + Vector((0, 0.6, 1.0)), 50)
        lamp(rim, HP + Vector((1.6, 3.5, 2.6)), HP + Vector((0, 0.5, 1.0)), 90)
        glow.data.energy = 330 * pulse
        sx = -0.55 if stay is ana else 0.55
        F.aim(cam, HP + Vector((sx * mix(0.75, 0.55, q), mix(-2.9, -2.6, q), 1.35)), HP + Vector((sx * -0.05, 4.0, 1.60)), 34, Vector((0, y, 1.1)), 3.2, t=t)
    elif name in ("give", "light"):
        T_ = t - at("give")
        giant(t, 1.0, mix(70, 116, smooth(0, 3.4, T_)), -mix(30, 78, smooth(0, 3.4, T_)), 1.0, 0.70)
        hd = bone(man, "Head")
        to = Vector((-0.10, hd.y - 0.50, min(1.46, hd.z + 0.02)))
        stand(gone, t, -0.16, to.y - 0.50, (0, 1), 0.4)
        put_ = smooth(3.3, 4.6, T_)
        gone.turn("spine_01", (1, 0, 0), 5 * put_)
        gone.turn("Head", (1, 0, 0), -12)
        gone.reach("r", to, put_, fingers=(0, 0.25, 1), palm=(0, 1, 0))
        gone.open_hand("r", put_)
        talk(gone, t, s_g, 1.4)
        talk(man, t, s_man, 1.4)
        gone.face.set(t, worry=0.4, look=(0, 8), smile=0.5 * smooth(3.4, 4.2, T_), seed=0.2)
        g_ = smooth(4.6, 8.4, T_)
        set_cracks(tuple(mix(a, b, g_) for a, b in zip(GREEN, GOLD)), 5 * pulse + 5 * g_)
        glow.data.color = tuple(mix(a, b, g_) for a, b in zip(GREEN, GOLD))
        glow.location = to + Vector((-0.7, -0.5, 0.3))
        glow.data.energy = 40 + 110 * g_
        life.location, life.data.energy = to + Vector((0, -0.12, 0)), 30 * g_ + 5
        motes(t, (-0.16, to.y - 0.5, 0.5), (-0.16, to.y - 0.5, 1.2), 0.3 + 0.7 * g_, 0.22, 0.8, to if g_ > 0.05 else None)
        mid = Vector((-0.1, to.y - 0.02, 1.38))
        lamp(key, mid + Vector((-2.4, -1.4, 1.2)), mid, 50 * (1 - 0.5 * g_))
        lamp(rim, mid + Vector((1.2, 2.4, 2.6)), mid, 90)
        lamp(fill, mid + Vector((-1.4, -2.6, 0.0)), mid, 22)
        F.aim(cam, mid + Vector((mix(-3.5, -2.9, smooth(0, 9.2, T_)), mix(-1.5, -1.25, smooth(0, 9.2, T_)), -0.25)), mid + Vector((0.1, 0.16, 0.08)), 38, mid + Vector((0, -0.2, 0)), 3.4, shake=0.012 * g_, t=t)
    elif name in ("fallen", "spirit"):
        giant(t, 1.0, 34, 26)
        set_cracks(GOLD, 3.5 * pulse)
        glow.data.color = GOLD
        glow.data.energy = 70 * pulse
        # G lies on the stones, S kneels beside
        gone.hide(False)
        gone.place(BODY.x, BODY.y, 0.0, (0, -1))
        gone.play("Death01", 99, False)
        gone.face.set(0.5, worry=0.0, shut=True)
        kx = BODY.x - 0.42
        kneel(stay, 1.0, kx, BODY.y + 0.55, (0.8, -0.25), 1.0, True, t * 0.6, 0.55)
        up = smooth(2.0, 3.4, u) if name == "spirit" else 0.0
        stay.turn("spine_01", (1, 0, 0), mix(22, 6, up))
        stay.turn("spine_03", (1, 0, 0), mix(16, 2, up))
        stay.turn("Head", (1, 0, 0), mix(20, -14, up))
        sob = 0.02 * math.sin(t * 9) * (1 - up)
        for sd, off in (("r", (-0.10, 0.02, 0.10)), ("l", (0.06, 0.10, 0.10))):
            stay.reach(sd, bone(gone, "spine_03", (off[0], off[1], off[2] + 0.06 + sob)), 1.0 if sd == "l" else 1 - 0.6 * up, fingers=(1, -0.3, -0.2), palm=(0, 0, -1))
            stay.open_hand(sd, 0.6)
        stay.face.set(t, worry=1.0, look=(0, -6 + 10 * up), seed=0.4, shut=name == "fallen" and 0.4 < u < 1.7)
        talk(stay, t, s_s, 1.6)
        at_ = Vector((kx + 0.35, BODY.y + 0.3, 0.55))
        lamp(key, at_ + Vector((-0.6, -2.4, 2.4)), at_, 52)
        lamp(rim, at_ + Vector((1.4, 2.2, 1.8)), at_, 55)
        lamp(fill, at_ + Vector((2.2, -1.6, 0.8)), at_, 24)
        if name == "spirit":
            k = smooth(0.2, 1.6, u)
            GFADE.inputs[1].default_value = k
            gx, gy = kx - 0.36, BODY.y + 0.90
            stand(ghost, t, gx, gy, (0.55, -0.8), 0.7)
            ghost.arm.location.z = 0.20 + 0.04 * math.sin(t * 2.5)       # it floats
            bpy.context.view_layer.update()
            ghost.turn("spine_01", (1, 0, 0), 20)
            ghost.turn("Head", (1, 0, 0), 12)
            ghost.reach("l", bone(stay, "upperarm_r", (0, 0.03, 0.09)), k, fingers=(0.5, -0.8, -0.2), palm=(0, 0, -1))
            ghost.open_hand("l", 0.6)
            ghost.face.set(t, worry=0.8, smile=0.8, seed=0.8)
            talk(ghost, t, s_g, 1.2)
            life.data.color = (0.55, 0.80, 1.0) if G == "Ash" else (1.0, 0.60, 0.75)
            life.location, life.data.energy = Vector((gx + 0.1, gy - 0.35, 1.15)), 26 * k
            motes(t, (gx, gy, 0.1), (gx, gy, 1.3), 0.35 * k, 0.25, 0.7)
            at_ = Vector((kx + 0.12, BODY.y + 0.6, mix(0.90, 0.95, q)))
            F.aim(cam, at_ + Vector((mix(0.50, 0.40, q), mix(-3.05, -2.75, q), 0.10)), at_, 40, Vector((kx, BODY.y + 0.5, 0.8)), 2.8, t=t)
        else:
            F.aim(cam, at_ + Vector((mix(1.2, 0.9, q), mix(-2.9, -2.5, q), mix(0.75, 0.55, q))), at_ + Vector((0, 0, 0.02)), 38, at_, 2.8, t=t)

    # ================================================= farewell: the storm is over
    elif name in ("crack", "crumble"):
        T_ = t - at("crack")
        raining = name == "crack" or u < 1.0
        F.sky((0.16, 0.19, 0.27), 0.6)
        F.set_fog((0.07, 0.075, 0.10), 0.016, 8.0)
        SKY_B.inputs["Emission Strength"].default_value = 0.16 + 0.10 * smooth(5, 8, T_)
        for o in STARS:
            o.hide_render = True
        g_ = smooth(0.2, 4.8, T_)
        set_cracks(tuple(mix(a, b, smooth(0, 1.5, T_)) for a, b in zip(GREEN, GOLD)), 5 + 9 * g_)
        glow.data.color, glow.data.energy = GOLD, 130 + 520 * g_
        sun.data.energy, sun.data.color = 0.8, (0.6, 0.74, 1.0)
        giant(t, 1.0, 12 - 14 * g_, -6 - 14 * g_)
        talk(man, t, s_man, 1.2)
        chest = bone(man, "spine_03", (0.05, -0.62, 0.10))
        bones_ = [("pelvis", "spine_02"), ("spine_02", "spine_03"), ("spine_03", "neck_01"), ("Head", "Head"), ("upperarm_l", "lowerarm_l"), ("upperarm_r", "lowerarm_r"), ("lowerarm_l", "hand_l"),
                  ("lowerarm_r", "hand_r"), ("thigh_l", "calf_l"), ("thigh_r", "calf_r"), ("calf_l", "foot_l"), ("calf_r", "foot_r"), ("spine_02", "spine_03")]
        gone_ = t > BREAK
        man.hide(gone_)
        if gone_:
            for i, (o, a, b, c_, side, sp) in enumerate(ROCKS):
                p0, p1 = bones_[i % len(bones_)]
                p = bone(man, p0).lerp(bone(man, p1), a) + Vector((side.x * 0.36, side.y * 0.30, (0.35 if p0 == "Head" else 0.0) + 0.2 * (b - .5)))
                w = max(0.0, t - BREAK - 0.45 * c_ - 0.25 * max(0, 2.4 - p.z) / 2.4)
                rest = 0.10 + 0.42 * b * (abs(side.x) < 0.6)
                z = max(rest, p.z - 4.9 * w * w)
                fell = min(1.0, w / 0.7)
                o.hide_render = False
                o.location = (p.x + side.x * 0.9 * fell, p.y + side.y * 0.8 * fell - 0.2 * fell, z)
                o.rotation_euler = (sp * fell, sp * 0.7 * fell, sp + fell)
            dim = smooth(BREAK, BREAK + 2.6, t)
            set_cracks(GOLD, 13 * (1 - dim) + 0.3)
            glow.data.energy = 900 * math.exp(-(t - BREAK) * 1.6)
            motes(t, GP + Vector((0, -0.4, 0.3)), GP + Vector((0, -0.4, 2.0)), smooth(BREAK, BREAK + 0.4, t), 0.9, 3.2)
        else:
            put_locket(chest, 0.26, 0.0, 0.0, (chest + Vector((-0.33, 0.30, 0.42)), chest + Vector((0.27, 0.30, 0.42))), 0.03)
        lamp(key, GP + Vector((-2.8, -3.6, 3.4)), GP + Vector((0, 0, 1.8)), 110)
        lamp(rim, GP + Vector((2.2, 1.6, 3.6)), GP + Vector((0, 0, 1.8)), 130)
        if name == "crack":
            F.aim(cam, GP + Vector((mix(1.5, 1.1, q), mix(-5.3, -4.6, q), 1.05)), GP + Vector((0.35, -0.3, 2.30)), 35, GP + Vector((0, -0.6, 2.0)), 2.4, shake=0.02 * g_, t=t)
        else:
            stand(stay, t, 0.35, GP.y - 4.5, (0, 1), 0.2)
            stand(ghost, t, -0.32, GP.y - 4.4, (0.1, 1), 0.9)
            ghost.arm.location.z = 0.20 + 0.04 * math.sin(t * 2.5)       # it floats
            bpy.context.view_layer.update()
            F.aim(cam, GP + Vector((1.3, mix(-7.0, -6.6, q), 1.15)), GP + Vector((0.1, 0, 1.25)), 34, GP, 4.0, shake=0.03 * math.exp(-max(0, u - .7) * 2) * (u > .5), t=t)
    elif name == "rest":
        # the locket on the wet stone, open: her picture, and the first light
        raining = False
        p = GP + Vector((0.2, -2.0, 0.0))
        SKY_B.inputs["Emission Strength"].default_value = 0.8
        for i, (o, a, b, c_, side, sp) in enumerate(ROCKS[:60]):
            o.hide_render = False
            r_ = 0.75 + 1.7 * b
            o.location = p + Vector((side.x * 2.2, abs(side.y) * 1.4 + 0.45 + 0.4 * c_, 0.10 + 0.25 * a * (abs(side.x) < .5)))
            o.rotation_euler = (sp, sp * 0.7, sp)
        set_cracks(GOLD, 0.25 * (1 - q))
        glow.data.energy = 0
        M_ = p + Vector((0.0, 0.0, 0.085))
        put_locket(M_ + Vector((0.0, 0.14, 0.0)), 0.30, 0.0, 2.75, (M_ + Vector((-0.46, 0.30, -0.06)), M_ + Vector((0.42, 0.34, -0.06))), 0.0, -1.42)
        warm = smooth(0.4, 3.4, u)
        lamp(key, M_ + Vector((-1.6, 1.4, 1.1)), M_, 9 + 26 * warm)
        key.data.color = (1.0, 0.66, 0.36)
        lamp(fill, M_ + Vector((1.2, -1.2, 1.3)), M_, 5)
        fill.data.color = (0.6, 0.72, 1.0)
        F.aim(cam, M_ + Vector((mix(0.14, 0.02, q), mix(-0.92, -0.80, q), 0.95)), M_ + Vector((-0.10, 0.02, -0.02)), 44, M_, 2.4, t=t)
    elif name in ("bench", "smile", "star"):
        raining = False
        glow.data.energy = 0
        warm = {"bench": 0.35 + 0.35 * lin, "smile": 0.7 + 0.3 * lin, "star": 0.5}[name]
        sun.data.energy = 6.5 * warm if name != "star" else 0.8
        sun.data.color = (1.0, 0.66, 0.40)
        sun.rotation_euler = Vector((0.62, 0.72, -0.20)).to_track_quat("-Z", "Y").to_euler()   # low, from the south-west, onto their faces
        gx = 0.27 if gone is ash else -0.27
        if name in ("bench", "smile"):
            come = smooth(2.4, 3.6, u) if name == "bench" else 1.0
            go = smooth(4.8, 7.2, u) if name == "smile" else 0.0
            GFADE.inputs[1].default_value = come * (1 - go)
            sg = 1 if gx > 0 else -1
            sm_ = smooth(3.2, 4.4, u) if name == "smile" else 0.0
            sit(stay, t, -gx, SEAT.y, 0.0, sg * (2 + 3 * come), sg * (20 * come), 8 - 10 * come)
            sit(ghost, t, gx, SEAT.y, 0.0, -sg * 4, -sg * 22, -4)
            hand = Vector((0.0, SEAT.y - 0.26, 0.50))
            stay.reach("l" if sg > 0 else "r", hand + Vector((-sg * 0.05, 0.03, 0)), 1.0, fingers=(sg * 0.75, -0.6, -0.15), palm=(0, 0.1, -1))
            ghost.reach("r" if sg > 0 else "l", hand + Vector((sg * 0.055, 0.03, 0.035)), 1.0, fingers=(-sg * 0.8, -0.55, -0.2), palm=(0, 0, -1))
            stay.face.set(t, worry=0.9 - 0.3 * sm_, look=(sg * 12 * come, 0), smile=1.0 * sm_, seed=0.4)
            ghost.face.set(t, worry=0.8, look=(-sg * 10, 0), smile=0.9, seed=0.8)
            talk(stay, t, s_s, 1.4)
            talk(ghost, t, s_g, 1.4)
            motes(t, (gx, SEAT.y, 0.3), (gx, SEAT.y, 1.0), 0.18 * come + 0.82 * go, 0.20 + 0.3 * go, 0.7 + 1.6 * go)
            life.data.color = (0.55, 0.80, 1.0) if G == "Ash" else (1.0, 0.60, 0.75)
            life.location, life.data.energy = Vector((gx, SEAT.y - 0.35, 0.9)), 9 * come * (1 - go)
            c0 = SEAT + Vector((0, 0, 0.86))
            lamp(key, c0 + Vector((-1.5, -2.0, 1.1)), c0, 18 + 16 * warm)
            key.data.color = (1.0, 0.72, 0.48)
            lamp(rim, c0 + Vector((0.6, 1.9, 1.6)), c0, 34)
            if name == "bench":
                F.aim(cam, c0 + Vector((mix(0.7, 0.45, q), mix(-4.0, -3.4, q), mix(-0.30, -0.24, q))), c0 + Vector((0, 0, mix(0.55, 0.36, q))), 32, c0, 3.2, t=t)
            else:
                F.aim(cam, c0 + Vector((mix(0.25, 0.05, q), mix(-2.35, -2.10, q), 0.14)), c0 + Vector((0, 0, 0.0)), 46, c0 + Vector((0, -0.05, 0)), 2.0, t=t)
        else:
            y = SEAT.y - 1.6 - 0.55 * u
            stay.hide(False)
            stay.place(0.0, y, 0.0, (0.0, -1))
            stay.play("Walk_Loop", t * 0.66)
            stay.turn("Head", (1, 0, 0), -14)
            k = smooth(1.0, 2.6, u)
            NEWSTAR.scale = (k * (0.9 + 0.1 * math.sin(t * 5)),) * 3
            NEWSTAR.location = (-14, -150, 60)
            lamp(rim, Vector((1.2, y - 2.5, 2.5)), (0, y, 1.0), 40)
            rim.data.color = (1.0, 0.75, 0.5)
            lamp(key, Vector((-1.5, y + 3.0, 2.5)), (0, y, 1.0), 26)
            key.data.color = (0.6, 0.7, 1.0)
            F.aim(cam, (0.25, SEAT.y + 1.7 - 0.3 * u, 0.95), (mix(-0.35, -0.55, q), y - 8, mix(2.6, 4.2, q)), 27, None, t=t)
    elif name == "two_cups":
        raining = False
        glow.data.energy = 0
        F.sky((0.035, 0.075, 0.20), 1.0)
        F.set_fog((0.035, 0.07, 0.17), 0.035, 3.0)
        SKY_B.inputs["Emission Strength"].default_value = 0.10
        sun.data.energy, sun.data.color = 0.45, (0.55, 0.7, 1.0)
        sun.rotation_euler = Vector((0.4, -0.5, -0.8)).to_track_quat("-Z", "Y").to_euler()
        fire.update(t, FP, 1.0, (0.08 * math.sin(t), 0))
        stay = camp[S]
        sit(stay, t, CX.x - 0.10, 0.12, 0.0, 2, 10 * smooth(0.6, 1.8, u), 10)
        stay.face.set(t, worry=0.6, look=(4, -10), smile=0.8 * smooth(2.0, 3.6, u), seed=0.4)
        talk(stay, t, s_s, 1.4)
        c0 = CX + Vector((-0.06, -1.10, 0.20))
        lamp(key, CX + Vector((1.5, -1.9, 1.2)), CX + Vector((0, -0.2, 0.7)), 26)
        key.data.color = (1.0, 0.60, 0.30)
        F.aim(cam, c0 + Vector((mix(0.10, 0.02, q), mix(-2.05, -1.80, q), mix(0.42, 0.38, q))), CX + Vector((0.10, -0.3, 0.50)), 40, c0.lerp(CX + Vector((-0.1, 0, 0.8)), smooth(1.0, 2.2, u)), 3.2, t=t)
        flakes.update(t, (cam.location.x, cam.location.y + 4, 2.5), (0.25, -0.1, -0.5))

    # ================================================= both live: his puppets
    elif name in ("plead", "name", "eyes"):
        T_ = t - at("eyes")
        turned = smooth(0.0, 0.9, t - TURN)
        gy = HP.y + 1.05
        kneel(man, 1.0, 0.0, gy, (0, -1), GIANT, True, t * 0.45)
        man.turn("spine_01", (1, 0, 0), 34)
        man.turn("spine_03", (1, 0, 0), 10)
        man.turn("Head", (1, 0, 0), 6 if name != "name" else -18)
        talk(man, t, s_man, 1.6)
        for w, x in ((ana, -0.50), (ash, 0.50)):
            kneel(w, 1.0, x, HP.y - 0.35, (-0.10 * x, -1), 1.0, True, t * 0.6 + x, 0.35)
            w.turn("spine_01", (1, 0, 0), mix(16, 2, turned))
            w.turn("Head", (1, 0, 0), mix(12, -4, turned) + (4 * math.sin(t * 40) * (0 < t - TURN < 0.6)))
            w.face.set(t, worry=1.0 * (1 - turned), seed=x, look=(0, -4 * (1 - turned)))
            for b in EYE[w.name]:
                b.inputs["Emission Color"].default_value = (0.25, 1.0, 0.35, 1)
                b.inputs["Emission Strength"].default_value = 7.0 * turned
        for sd, w in (("l", ash), ("r", ana)):
            top = bone(w, "Head", (0.0, 0.06, 0.24))
            man.reach(sd, top + Vector((0, 0.24, 0.04)), smooth(0.2, 1.8, u) if name == "plead" else 1.0, fingers=(0, -1, -0.25), palm=(0, 0, -1))
            man.open_hand(sd, 0.6)
        ana.turn("Head", (0, 0, 1), 26 * (name == "eyes") * (1 - turned))
        talk(ana, t, s_ana, 1.4)
        c0 = Vector((0, HP.y - 0.35, 0.85))
        glow.location, glow.data.energy = Vector((0, HP.y - 0.4, 1.9)), 60 + 60 * turned
        lamp(rim, Vector((1.8, gy + 1.8, 4.4)), (0, gy, 2.4), 200)
        lamp(key, Vector((-2.4, HP.y - 3.2, 2.6)), (0, HP.y, 1.4), 80)
        lamp(fill, Vector((2.4, HP.y - 2.4, 0.9)), c0, 24)
        if name == "plead":
            F.aim(cam, Vector((mix(0.55, 0.15, q), HP.y - mix(5.4, 4.7, q), 0.75)), Vector((0, HP.y + 0.4, mix(1.62, 1.66, q))), 27, c0, 4.0, t=t)
        elif name == "name":
            h = bone(man, "Head", (0, -0.4, 0.3))
            F.aim(cam, Vector((mix(0.75, 0.5, q), h.y - mix(2.7, 2.2, q), h.z - 0.85)), h + Vector((0.12, 0, -0.10)), 36, h, 2.6, shake=0.005, t=t)
        else:
            F.aim(cam, Vector((0.0, c0.y - mix(2.7, 2.25, q), 0.86)), c0 + Vector((0, 0, 0.06)), 40, c0 + Vector((0, 0, 0.1)), 2.4, shake=0.02 * (0 < t - TURN < 0.5), t=t)
    elif name in ("reach", "army"):
        walk = name == "army"
        for w, x in ((ana, -0.44), (ash, 0.44)):
            stand(w, t if not walk else 0.4, x, HP.y - 0.3 if not walk else HP.y - 1.2, (0, -1), x, rate=0.5)
            w.face.set(1.0, worry=0.0)
            w.turn("Head", (1, 0, 0), -3)
            for b in EYE[w.name]:
                b.inputs["Emission Color"].default_value = (0.25, 1.0, 0.35, 1)
                b.inputs["Emission Strength"].default_value = 7.0
        if not walk:                  # out of habit the fingers look for each other, and then forget why
            k = smooth(0.5, 1.9, u) * (1 - smooth(2.9, 3.5, u))
            mid = Vector((0, HP.y - 0.36, 0.66))
            for w, sd, s_ in ((ana, "l", -1), (ash, "r", 1)):
                w.reach(sd, mid + Vector((s_ * mix(0.24, 0.125, k), 0, mix(-0.03, 0.02, k))), 1.0, fingers=(-s_ * mix(0.05, 0.9, k), -0.05, mix(-1, -0.45, k)), palm=(-s_ * 0.3, 0.6, -0.6))
                w.open_hand(sd, 0.55)
            lamp(key, mid + Vector((-1.2, -1.7, 0.9)), mid, 24)
            lamp(fill, mid + Vector((1.2, -1.3, 0.2)), mid, 10)
            lamp(rim, mid + Vector((0.2, 1.8, 0.9)), mid, 40)
            glow.location, glow.data.energy = mid + Vector((0, 1.2, 0.4)), 40
            F.aim(cam, mid + Vector((0.05, -1.45, 0.05)), mid + Vector((0, 0, 0.04)), 46, mid, 2.0, t=t)
        else:
            man.hide(False)
            man.place(0.0, HP.y + 0.7, 0.0, (0, -1), GIANT)
            man.play("Idle_Loop", t * 0.45)
            man.turn("Head", (1, 0, 0), 12)
            talk(man, t, s_man, 1.6)
            for i, (z, (x, y)) in enumerate(zip(CROWD, ((-1.9, 0.2), (2.0, 0.4), (-3.1, 1.6), (3.3, 1.8), (-1.5, 2.6), (1.7, 2.9)))):
                z.hide(False)
                z.place(x, HP.y + y, 0, (-x * 0.04, -1))
                z.play(z.idle, t * 0.7 + i)
            glow.location, glow.data.energy = Vector((0, HP.y - 0.6, 2.6)), 130 * pulse
            lamp(key, Vector((-3.4, HP.y - 5.0, 3.6)), (0, HP.y, 1.4), 190)
            lamp(rim, Vector((2.6, HP.y + 4.6, 4.6)), (0, HP.y, 2.0), 300)
            lamp(fill, Vector((3.4, HP.y - 4.2, 1.2)), (0, HP.y, 1.4), 50)
            F.aim(cam, Vector((mix(0.7, 0.2, q), HP.y - mix(5.6, 7.4, q), mix(0.75, 1.15, q))), Vector((0, HP.y, mix(1.95, 2.05, q))), 25, None, t=t)

    # ================================================= both die: he is left alone
    elif name in ("side", "blow"):
        T_ = t - at("side")
        k = smooth(BLOW - 1.1, BLOW - 0.45, t)
        dn = smooth(BLOW - 0.22, BLOW, t)
        man.hide(False)
        man.place(0.0, HP.y + 2.2, 0.0, (0, -1), GIANT)
        man.play("Idle_Loop", t * 0.45)
        man.turn("spine_01", (1, 0, 0), 12 - 22 * k + 46 * dn)
        man.turn("Head", (1, 0, 0), 14)
        for sd, x in (("l", 0.28), ("r", -0.28)):
            up_ = Vector((x, HP.y + 1.9, 5.0)).lerp(Vector((x, HP.y + 0.2, 1.2)), dn)
            man.reach(sd, up_, max(k, dn), pole=(1 if sd == "l" else -1, 0, 0.2))
            man.fist(sd, 60)
        for w, x in ((ana, -0.30), (ash, 0.30)):
            kneel(w, 1.0, x, HP.y - 0.6, (0, -1), 1.0, True, t * 0.6 + x, 0.3)     # beaten, side by side
            w.turn("spine_01", (1, 0, 0), 8)
            w.turn("Head", (0, 0, 1), (22 if x < 0 else -22) * (1 - 0.4 * smooth(5.4, 6.2, T_)))
            w.face.set(t, worry=0.8, look=(10 if x < 0 else -10, 0), smile=0.6 * smooth(3.2, 4.4, T_), seed=x + 1, shut=T_ > 6.4)
        hand = Vector((0, HP.y - 0.74, 0.42))
        ana.reach("l", hand + Vector((-0.03, 0, 0.03)), 1.0, fingers=(0.2, -0.2, -1), palm=(1, 0, 0))
        ash.reach("r", hand + Vector((0.03, 0, 0.03)), 1.0, fingers=(-0.2, -0.2, -1), palm=(-1, 0, 0))
        talk(ana, t, s_ana)
        talk(ash, t, s_ash)
        c0 = Vector((0, HP.y - 0.6, 0.72))
        lamp(key, c0 + Vector((-1.9, -2.4, 1.4)), c0, 64)
        lamp(fill, c0 + Vector((2.2, -1.8, 0.2)), c0, 30)
        lamp(rim, c0 + Vector((1.4, 5.2, 3.6)), (0, HP.y + 1.5, 2.2), 240)
        glow.location, glow.data.energy = Vector((0, HP.y + 0.9, 2.6)), 110 * pulse
        if name == "side":
            F.aim(cam, c0 + Vector((mix(0.35, 0.1, q), mix(-3.3, -2.9, q), -0.10)), c0 + Vector((0, 0, mix(0.22, 0.26, q))), 38, c0, 2.8, t=t)
        else:
            F.aim(cam, c0 + Vector((0.6, -4.6, -0.55)), Vector((0, HP.y + 0.6, 2.05)), 27, None, shake=0.10 * smooth(BLOW - 0.02, BLOW, t) * math.exp(-max(0, t - BLOW) * 3), t=t)
    elif name == "still":
        glow.data.energy = 0
        for w, x, r_ in ((ana, -0.46, 1), (ash, 0.46, -1)):
            w.hide(False)
            w.place(x, HP.y, 0.0, (0, -1))
            w.play("Death01", 99, False)
            w.face.set(0.5, shut=True)
        a_, b_ = bone(ana, "upperarm_l"), bone(ash, "upperarm_r")
        mid = Vector(((a_.x + b_.x) / 2, (a_.y + b_.y) / 2 - 0.26, 0.05))
        ana.reach("l", mid + Vector((-0.065, 0, 0.02)), 1.0, fingers=(1, 0.05, 0.0), palm=(0, 0.1, 1))
        ash.reach("r", mid + Vector((0.075, 0.01, 0.055)), 1.0, fingers=(-1, 0.05, -0.1), palm=(0, 0, -1))
        ash.fist("r", 16)
        ana.open_hand("l", 0.5)
        lamp(key, mid + Vector((-1.0, 1.2, 1.3)), mid, 26)
        lamp(fill, mid + Vector((1.1, -1.2, 0.9)), mid, 9)
        life.location, life.data.energy = mid + Vector((0, -0.05, 0.35)), 5.0 * (1 - smooth(1.5, 4.5, u))
        motes(t, mid, mid + Vector((0, 0, 0.1)), 0.30 * (1 - smooth(1.5, 4.5, u)), 0.12, 0.9)
        F.aim(cam, mid + Vector((mix(0.10, 0.03, q), mix(-0.95, -1.15, q), mix(0.55, 0.80, q))), mid + Vector((0, 0.06, 0.03)), 42, mid, 2.6, t=t)
    elif name in ("keepsake", "alone"):
        giant(t, 1.0, 30 if name == "keepsake" else 34, 26)
        talk(man, t, s_man, 1.2)
        if name == "keepsake":
            c1 = bone(man, "spine_03", (0.0, -1.10, -0.20))
            man.reach("l", c1 + Vector((0.20, 0.22, -0.02)), 1.0, fingers=(-0.75, -0.65, 0.05), palm=(0, -0.25, 1))
            man.fist("l", 12)
            palm = bone(man, "middle_01_l", (0.0, -0.02, 0.12))
            put_locket(palm + Vector((-0.02, -0.06, 0.34)), 0.36, 0.1, 2.2 * smooth(0.4, 1.8, u), (palm + Vector((-0.12, -0.12, -0.02)), palm + Vector((0.20, -0.02, -0.02))), 0.03, -0.55)
            lamp(key, palm + Vector((-1.2, -1.5, 1.2)), palm, 34)
            lamp(fill, palm + Vector((1.4, -1.5, 0.5)), palm, 20)
            lamp(rim, GP + Vector((2.0, 1.6, 3.6)), GP + Vector((0, 0, 2)), 150)
            glow.data.energy = 30
            life.location, life.data.energy = palm + Vector((-0.1, -0.35, 0.35)), 3.0 * smooth(0.8, 2, u)
            F.aim(cam, palm + Vector((mix(0.55, 0.38, q), mix(-2.6, -2.3, q), 0.42)), palm + Vector((0, 0, mix(0.22, 0.30, q))), 44, palm + Vector((0, 0, 0.1)), 3.0, t=t)
        else:
            lamp(key, GP + Vector((-3, -5, 5)), GP + Vector((0, 0, 1.6)), 200)
            lamp(rim, GP + Vector((2.6, 3.4, 4.6)), GP + Vector((0, 0, 1.6)), 260)
            glow.data.energy = 200 * pulse
            F.aim(cam, (mix(0.8, 0.4, q), mix(9.6, 4.6, q), mix(1.5, 3.0, q)), (0, 17, mix(1.7, 3.6, q)), 28, None, t=t)

    cp = cam.location
    fwd = cam.rotation_euler.to_matrix() @ Vector((0, 0, -1))
    if raining:
        rain.o.hide_render = False
        rain.update(t, cp + fwd * 4.5 + Vector((0, 0, 0.5)), (0.9, -0.5, -9.0), 0.022, keep=lambda x, y, z: (Vector((x, y, z)) - cp).length > 1.7)
    else:
        rain.o.hide_render = True
    fwd.z = 0
    splashes(t, cp + fwd * 3.6, raining)
    if DAWN:
        if name != "two_cups":
            flakes.o.hide_render = True
        else:
            flakes.o.hide_render = False
        NEWSTAR.hide_render = name != "star"
        for o in [fire.light] + [f_[0] for f_ in fire.o + fire.sparks] if name != "two_cups" else []:
            o.hide_render = True
    for w in CAST:
        F.sync(w)
    if name in ("fallen", "spirit", "still") or (name == "let_go" and gone is ana):   # the braid is stiff: it would stick out when she bends or lies
        for o in F.find(ana, "Ana_Braid"):
            o.hide_render = True
    return name, u


BODY = Vector((0.15, 14.0, 0.0))      # where the fallen hero lies

# ------------------------------------------------------------------ render
os.makedirs(A.out, exist_ok=True)
json.dump({"scene": "hampi_finale", "film": FILM, "caption": CAPTION, "end": "white" if FILM == "sacrifice" else "black", "fps": F.FPS, "total": TOTAL, "shots": SHOTS, "lines": LINES,
           "start": {k: v_[0] for k, v_ in START.items()}, "gone": A.gone, "ghost": G if FILM in ("sacrifice", "farewell") else "", "white": GIVE if FILM == "sacrifice" else NEVER,
           "impact": at("light", 1.95) if FILM == "sacrifice" else BLOW, "kneel": KNEEL, "break": BREAK, "blow": BLOW, "turn": TURN, "lightning": LIGHTNING}, open(os.path.join(A.out, "meta.json"), "w"))
if __name__ == "__main__":
    F.render_frames(A, TOTAL, stage, cam, WHO)
