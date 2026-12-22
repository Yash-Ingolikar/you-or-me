"""Still art for the promo posters, posed and rendered from the same sets and heroes as the story cutscenes.

  python posters/scenes.py NAME --shape tall|wide|square --out FILE.png [--scale 1.0] [--samples 48]

NAME: always   Ash and Ana back to back in cursed Cubbon Park
      masked   the masked man opens his hand
      storm    hand in hand under the stone giant at Hampi
      walk_cubbon, walk_mumbai, walk_manali, walk_hampi   one identical walk in four places (posters/layout cuts them into one)
      card_ash, card_ana   court-card figures on a clear background
      manager  the IT manager with his laptop
No story secrets: nobody is named and nobody dies in these pictures."""
import argparse
import math
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import film as F  # noqa: E402
from film import smooth  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("name")
ap.add_argument("--shape", default="tall", choices=("tall", "wide", "square"))
ap.add_argument("--out", required=True)
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--samples", type=int, default=48)
A = ap.parse_args()
SIZE = {"tall": (1080, 1920), "wide": (1920, 1080), "square": (1200, 1200)}[A.shape]
TALL = A.shape == "tall"


def render(cast, clear=False):
    for w in cast:
        F.sync(w)
    s = bpy.context.scene
    if A.shape == "wide":
        s.camera.data.shift_x = -0.17        # the figures stand right of the middle and leave room for the title
    s.render.resolution_x, s.render.resolution_y = (int(v * A.scale) for v in SIZE)
    s.cycles.samples, s.cycles.adaptive_threshold = A.samples, 0.02
    s.render.film_transparent = clear
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA" if clear else "RGB"
    s.render.filepath = os.path.abspath(A.out)
    bpy.ops.render.render(write_still=True)


def film_set(script, pose, *args):
    """Build a cutscene's set and cast, then take one picture of it instead of rendering the film."""
    def hook(_args, _total, stage, cam, who):
        pose(stage.__globals__, cam)
    F.render_frames = hook
    sys.argv = [script, "--out", os.path.join(os.path.dirname(os.path.abspath(A.out)), "meta"), *args]
    runpy.run_path(os.path.join(HERE, "..", "cutscenes", script), run_name="__main__")


def lamp(kind, pos, to, energy, color, size=1.2):
    o = F.light(kind, pos, energy, color, size, to)
    o.visible_camera = False
    return o


def walk_pose(ash, ana, x=0.0, y=0.0):
    """The one step every walk picture shares, so the four places line up."""
    for who, dx, turn in ((ash, -0.27, 5), (ana, 0.27, -5)):
        who.hide(False)
        who.place(x + dx, y, 0.0, (0, -1))
        who.play("Walk_Loop", 0.30)
        who.turn("Head", (0, 0, 1), turn)
        who.turn("Head", (1, 0, 0), -4)
    at = Vector((x, y - 0.03, 0.66))
    ash.reach("l", at + Vector((-0.012, 0, 0.055)), 1.0, fingers=(0.25, -0.25, -1), palm=(1, 0, 0))
    ana.reach("r", at + Vector((0.020, 0, 0.060)), 1.0, fingers=(-0.25, -0.25, -1), palm=(-1, 0, 0))
    for who in (ash, ana):
        if getattr(who, "face", None):
            who.face.set(1.0, worry=0.15, look=(0, 1), smile=0.5)


def walk_camera(cam, x, y):
    if TALL:
        F.aim(cam, (x, y - 4.0, 1.00), (x, y, 1.06), 42, (x, y, 1.0), 4.0)
    else:
        F.aim(cam, (x, y - 4.0, 0.98), (x, y, 0.96), 52, (x, y, 1.0), 4.0)


# ------------------------------------------------------------------ pictures from the cutscene sets
def always(g, cam):
    g["stage"](g["START"]["ready"][0] + 4.2)
    ash, ana, y = g["ash"], g["ana"], -24.0
    ash.turn("Head", (0, 0, 1), 16)
    ash.turn("Head", (1, 0, 0), -8)
    ana.turn("Head", (0, 0, 1), 6)
    g["ana"].face.set(1.0, worry=0.1, anger=0.5)
    g["ash"].face.set(1.0, anger=0.9)
    for z, x, d, f in zip(g["jogs"], (-1.75, 0.95, 1.9) if TALL else (-2.6, 1.25, 2.9), (3.4, 6.2, 3.6), (.45, -.1, -.5)):
        z.place(x, y + d, 0, (f, -1))
    lamp("AREA", (1.6, y + 2.2, 2.6), (0, y, 1.1), 150, (0.35, 1.0, 0.55))
    lamp("AREA", (-1.8, y + 1.8, 2.4), (0, y, 1.1), 90, (0.45, 0.8, 1.0))
    g["key"].data.energy = 62
    if TALL:
        F.aim(cam, (0.05, y - 3.6, 0.80), (0.02, y, 1.02), 40, (0, y - .1, 1.05), 2.8)
    else:
        F.aim(cam, (0.05, y - 3.1, 0.92), (0.02, y, 0.98), 42, (0, y - .1, 1.05), 2.4)
    render(g["CAST"])


def masked(g, cam):
    g["stage"](g["START"]["watcher"][0] + 3.3)
    x, y = -13.2, -7.6
    g["curse"].data.energy = 34
    g["key"].data.energy = 26
    lamp("AREA", (x + 1.5, y + 1.6, 2.6), (x, y, 1.2), 150, (0.6, 0.35, 1.0))
    if TALL:
        F.aim(cam, (x + 1.1, y - 2.7, 0.80), (x + .20, y, 1.36), 46, (x + .4, y - .3, 1.2), 2.4)
    else:
        F.aim(cam, (x + 1.1, y - 2.7, 0.80), (x + .16, y, 1.16), 44, (x + .4, y - .3, 1.2), 2.4)
    render(g["CAST"])


def storm(g, cam):
    g["stage"](g["START"]["ask"][0] + 2.0)
    hp = g["HP"]
    lamp("AREA", hp + Vector((-1.5, -2.4, 2.0)), hp + Vector((0, 0, 1.15)), 85, (1.0, 0.80, 0.62))
    lamp("AREA", hp + Vector((1.9, -2.0, 1.6)), hp + Vector((0, 0, 1.15)), 60, (0.72, 0.84, 1.0))
    if TALL:
        F.aim(cam, hp + Vector((0.0, -5.4, 0.55)), hp + Vector((0, 0, 1.42)), 40, hp + Vector((0, 0, 1.1)), 4.0)
    else:
        F.aim(cam, hp + Vector((0.0, -4.4, 0.60)), hp + Vector((0, 0, 1.42)), 40, hp + Vector((0, 0, 1.1)), 4.0)
    render(g["CAST"])


def walk_cubbon(g, cam):
    y = -17.0
    g["stage"](g["START"]["walk"][0] + 2.0)
    walk_pose(g["ash"], g["ana"], 0, y)
    g["key"].location = (-1.2, y - 2.8, 2.1)
    g["look_at"](g["key"], (0, y, 1.0))
    g["key"].data.energy = 90
    walk_camera(cam, 0, y)
    render(g["CAST"])


def walk_hampi(g, cam):
    g["stage"](g["START"]["ask"][0] + 2.35)
    y = g["HP"].y
    g["man"].hide(True)
    walk_pose(g["ash"], g["ana"], 0, y)
    g["lamp"](g["key"], Vector((-1.8, y - 2.6, 2.4)), Vector((0, y, 1.1)), 85)
    g["lamp"](g["rim"], Vector((1.2, y + 2.0, 2.6)), Vector((0, y, 1.2)), 110)
    g["lamp"](g["fill"], Vector((2.2, y - 1.8, 1.0)), Vector((0, y, 1.0)), 46)
    walk_camera(cam, 0, y)
    render(g["CAST"])


def card(name):
    def pose(g, cam):
        g["stage"](g["START"]["two"][0] + 1.0)
        for o in bpy.data.objects:
            o.hide_render = True
        who = g[name.lower()]
        who.hide(False)
        s = 1 if name == "Ana" else -1
        who.place(0, 0, 0, (0.30 * s, -1))
        who.play("Idle_Loop", 0.2)
        who.turn("Head", (0, 0, 1), -12 * s)
        for o in who.face.lids:
            o.hide_render = True
        F.set_fog((0, 0, 0), 0, 0)
        if name == "Ana":
            cards = card_fan()
            who.reach("l", (0.27, -0.30, 1.10), 1.0, fingers=(-.15, -.35, 1), palm=(-.2, 1, .1))
            who.fist("l", 22)
            p = who.arm.matrix_world @ who.arm.pose.bones["middle_01_l"].head
            cards.location = p + Vector((-0.01, -0.03, 0.01))
            who.reach("r", (-0.06, -0.21, 1.00), 1.0, fingers=(1, 0, .25), palm=(0, 1, 0))
        else:
            who.reach("r", (-0.27, -0.30, 1.00), 1.0, fingers=(.35, -1, .15), palm=(1, .35, 0))
            who.fist("r", 52)
            who.reach("l", (0.23, -0.10, 0.80), 1.0, fingers=(-.8, -.6, -.1), palm=(-.5, .8, 0))
            p = who.arm.matrix_world @ who.arm.pose.bones["middle_01_r"].head
            staff(p + Vector((0.025, -0.02, 0)))
        who.face.set(1.0, worry=0.0, anger=0.25 if name == "Ash" else 0.1, smile=0.5)
        for pos, e, c in (((-1.5, -2.2, 2.2), 95, (1.0, 0.93, 0.84)), ((1.9, -1.4, 1.2), 40, (0.8, 0.86, 1.0)), ((-1.2, 1.5, 2.2), 90, (1.0, 0.75, 0.45)), ((1.3, 1.5, 2.2), 90, (1.0, 0.75, 0.45))):
            lamp("AREA", pos, (0, 0, 1.15), e, c, 1.2)
        F.sky((0.55, 0.52, 0.50), 0.6)
        F.aim(cam, (0, -3.2, 1.12), (0, 0, 1.12), 82)
        render([who], clear=True)
    return pose


def staff(at):
    """Ash's first weapon, the stick from the park, held upright like a king's sword."""
    bm = bmesh.new()
    F.tube(bm, [(0.010 * math.sin(i * 1.3), 0.012 * math.cos(i * 0.9), -0.42 + i * 0.105) for i in range(12)], [0.017 + 0.0016 * i + 0.002 * math.sin(i * 2.1) for i in range(12)], 12)
    F.tube(bm, [(0.01, 0, 0.42), (0.05, .01, 0.50), (0.075, .015, 0.56)], [0.013, 0.010, 0.005], 8)
    o = F.obj("Stick", bm, F.mat("StickWood", (0.30, 0.17, 0.08), 0.9, bump=0.6, bump_scale=30, vary=0.35), True)
    o.matrix_world = Matrix.Translation(Vector(at) + Vector((-0.03, 0, 0.05))) @ Matrix.Rotation(math.radians(-9), 4, "Y")
    return o


def card_fan():
    bm = bmesh.new()
    for i in range(5):
        m = Matrix.Rotation(-(i - 2) * 0.24, 4, "Y") @ Matrix.Translation((0, -0.002 * i, 0.10))
        bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((0.072, 0.0014, 0.108, 1)))
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((0.026, 0.0024, 0.026, 1)))
        for f in {f for v in r["verts"] for f in v.link_faces}:
            f.material_index = 1
    return F.obj("Cards", bm, [F.mat("CardFace", (0.93, 0.90, 0.82), 0.5), F.mat("CardPip", (0.65, 0.03, 0.05), 0.5)])


# ------------------------------------------------------------------ pictures with their own set
def new_scene(place, sky, sky_z, clips, *cast):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cam = F.setup(SIZE, A.samples)
    actors = [F.Actor(f"characters/{f}.glb", clips, n) for f, n in cast]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(F.ASSETS, "places", place + ".glb"))
    land = [o for o in bpy.data.objects if o not in before]
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=64, radius1=190, radius2=190, depth=190, matrix=Matrix.Translation((0, 0, 80)))
    drum = F.obj("SkyDrum", bm, F.sky_wall("Sky", *sky, *sky_z))
    drum.visible_shadow = drum.visible_diffuse = drum.visible_glossy = False
    return cam, actors, land


def glowing(boost):
    """The map's lamp and neon materials shine as they do in the game."""
    for m in bpy.data.materials:
        if m.node_tree and ("Glow" in m.name or "interior" in m.name.lower() or "Screen" in m.name):
            for n in m.node_tree.nodes:
                if "interior" in m.name.lower():
                    boost = 0.7
                if n.type == "BSDF_PRINCIPLED":
                    n.inputs["Emission Strength"].default_value = boost


def mumbai_light(x, y):
    for o in bpy.data.objects:       # the station name would be cut to a few stray letters behind the figures
        if o.type == "MESH" and o.data.name.startswith("BoardText"):
            o.hide_render = True
    glowing(5.0)
    F.sky((0.20, 0.12, 0.34), 0.55)
    F.fog_all()
    F.set_fog((0.16, 0.07, 0.22), 0.010, 9.0)
    lamp("AREA", (x - 1.6, y - 2.8, 2.3), (x, y, 1.1), 80, (1.0, 0.86, 0.78))
    lamp("AREA", (x + 2.0, y + 1.6, 2.5), (x, y, 1.1), 190, (1.0, 0.22, 0.62))
    lamp("AREA", (x - 2.0, y + 1.6, 2.5), (x, y, 1.1), 150, (0.25, 0.55, 1.0))
    for px in (-14, -5, 5, 14):
        lamp("POINT", (px, y + 13, 5), (0, 0, 0), 900, (1.0, 0.55, 0.22), 0.4)
    lamp("AREA", (0, y + 14, 9), (0, 32, 3), 3500, (0.45, 0.45, 1.0), 10)


DUSK = ((0.62, 0.20, 0.36), (0.20, 0.08, 0.28), (0.025, 0.02, 0.075))


def walk_mumbai():
    cam, (ana, ash), land = new_scene("mumbai", DUSK, (-4, 80), ["Walk_Loop"], ("ana_mumbai", "Ana"), ("ash_mumbai", "Ash"))
    F.round_off(F.find(ana, "Ana_TechJacket")[0], 0, thick=0.006, calm=12)
    F.round_off(F.find(ash, "Ash_Jacket")[0], 0, thick=0.006, calm=12)
    ana.face, ash.face = F.Face(ana, (0.36, 0.17, 0.09)), F.Face(ash, (0.42, 0.21, 0.11))
    y = 6.0
    walk_pose(ash, ana, 0, y)
    mumbai_light(0, y)
    F.cheap_light()
    walk_camera(cam, 0, y)
    render([ana, ash])


def walk_manali():
    cam, (ana, ash, man), land = new_scene("manali", ((0.42, 0.56, 0.74), (0.22, 0.36, 0.60), (0.05, 0.11, 0.27)), (-4, 90), ["Walk_Loop"],
                                           ("ana_manali", "Ana"), ("ash_manali", "Ash"), ("villain", "Man"))
    F.dress(ana, ash, man)
    man.hide(True)
    if not getattr(ana, "face", None):
        ana.face, ash.face = F.Face(ana, (0.36, 0.17, 0.09)), F.Face(ash, (0.42, 0.21, 0.11))
    y = -9.0
    for o in land:
        if o.type == "MESH" and o.data.name.startswith("Bunting"):
            o.hide_render = True
    walk_pose(ash, ana, 0, y)
    glowing(6.0)
    F.sky((0.42, 0.58, 0.85), 0.75)
    F.fog_all()
    F.set_fog((0.34, 0.47, 0.66), 0.014, 7.0)
    lamp("AREA", (-1.6, y - 2.8, 2.3), (0, y, 1.1), 62, (1.0, 0.92, 0.84))
    lamp("AREA", (1.6, y + 2.0, 2.6), (0, y, 1.1), 130, (0.55, 0.78, 1.0))
    F.light("SUN", (0, 0, 20), 1.6, (0.75, 0.86, 1.0), 0.1, (6, 14, 0))
    snow = F.Snow(1500, (9, 11, 6), 0.013, 3, 0.8)
    F.cheap_light()
    walk_camera(cam, 0, y)
    snow.update(3.0, (0, y + 1.5, 1.8), (0.9, 0, -0.8), 0.02)
    render([ana, ash])


def manager():
    cam, (him,), land = new_scene("mumbai", DUSK, (-4, 80), ["Idle_Loop", "OverhandThrow"], ("it_manager", "Manager"))
    y = 6.0
    him.hide(False)
    him.place(0, y, 0, (0.10, -1))
    him.play("Idle_Loop", 0.4)
    him.reach("r", (-0.21, y - 0.27, 0.875), 1.0, fingers=(.45, -.9, 0.1), palm=(.2, 0, 1))
    him.reach("l", (0.21, y - 0.27, 0.875), 1.0, fingers=(-.45, -.9, 0.1), palm=(-.2, 0, 1))
    him.turn("Head", (0, 1, 0), 7)
    bm = bmesh.new()
    for c, s, mi in (((0, 0, 0), (0.36, 0.24, 0.016), 0), ((0, 0.128, 0.125), (0.36, 0.014, 0.25), 0), ((0, 0.01, 0.009), (0.31, 0.12, 0.004), 1)):
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))
        for f in {f for v in r["verts"] for f in v.link_faces}:
            f.material_index = mi
    laptop = F.obj("Laptop", bm, [F.mat("LaptopShell", (0.42, 0.44, 0.48), 0.35, 0.8), F.mat("LaptopKeys", (0.03, 0.03, 0.035), 0.6)])
    p = Vector((0.0, y - 0.40, 0.975))
    laptop.location = p
    laptop.scale = (1.2, 1.2, 1.2)
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((x, 0.1185, z)) for x, z in ((-.165, .02), (.165, .02), (.165, .235), (-.165, .235))])
    uv = bm.loops.layers.uv.new("UV")
    for loop, at in zip(face.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop[uv].uv = at
    m = F.mat("LaptopScreen", (0, 0, 0), 0.3, emit=(1, 1, 1), strength=1.1)
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(HERE, "laptop_screen.png"))
    m.node_tree.links.new(tex.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Emission Color"])
    screen = F.obj("LaptopScreen", bm, m)
    screen.location, screen.scale = laptop.location, laptop.scale
    F.drop(him, "Manager_Lanyard")
    F.drop(him, "Manager_ID")
    mumbai_light(0, y)
    lamp("POINT", p + Vector((-.02, -.02, .22)), p, 5, (0.3, 1.0, 0.5), 0.1)
    F.cheap_light()
    if TALL:
        F.aim(cam, (0.10, y - 3.2, 1.05), (0.02, y, 1.42), 46, (0, y - .1, 1.3), 2.8)
    else:
        F.aim(cam, (0.10, y - 3.2, 1.10), (0.02, y, 1.23), 52, (0, y - .1, 1.3), 2.8)
    render([him])


FILMS = {"always": ("cubbon_morning.py", always), "masked": ("cubbon_morning.py", masked), "walk_cubbon": ("cubbon_morning.py", walk_cubbon),
         "storm": ("hampi_finale.py", storm, "--film", "choice"), "walk_hampi": ("hampi_finale.py", walk_hampi, "--film", "choice"),
         "card_ash": ("hampi_finale.py", card("Ash"), "--film", "choice"), "card_ana": ("hampi_finale.py", card("Ana"), "--film", "choice")}
if A.name in FILMS:
    film_set(*FILMS[A.name])
else:
    {"walk_mumbai": walk_mumbai, "walk_manali": walk_manali, "manager": manager}[A.name]()
print("SAVED", A.out)
