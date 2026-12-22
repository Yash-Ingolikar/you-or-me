"""Mumbai arena (Level 2, stage 1): Andheri station forecourt at evening rush hour. A 60 x 60 m play
area: the station platform with a stopped local train to the north, a concrete forecourt, a 4-lane
road with stalled traffic across the south, office blocks on both sides with blue screens, tech-park
towers behind the tracks, orange streetlights. Run: python -I places/mumbai.py <out.glb>"""
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import bpy  # noqa: E402,F401
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import places as P  # noqa: E402
from places import G  # noqa: E402

OUT = sys.argv[-1] if sys.argv[-1].endswith(".glb") else "/tmp/mumbai.glb"
PACKS = os.environ.get("YOM_PACKS", "/home/claude/packs")
CITY = f"{PACKS}/downtown/Exports/glTF (Godot)"
ZK = f"{PACKS}/zombiekit/Zombie Apocalypse Kit - March 2024"
TRAIN = f"{PACKS}/train/Train Pack - April 2019/Blends"
T0 = time.time()
PLAY = 30.0
ROAD_Z = 15.0        # the road runs east-west, 18 m wide with its pavements (z 6..24)

bpy.ops.wm.read_factory_settings(use_empty=True)
root = P.scene_root("Mumbai")
S = P.Scatter(root, chunk=24.0)
colliders = {"circles": [], "boxes": []}

# ------------------------------------------------------------------ materials
plaza = P.principled("MI_Plaza", (0.3, 0.29, 0.28), rough=0.95)
platform_m = P.principled("MI_Platform", (0.42, 0.4, 0.37), rough=0.9)
edge_m = P.principled("MI_Platform_Edge", (0.85, 0.68, 0.1), rough=0.7)
steel = P.principled("MI_Station_Steel", (0.16, 0.24, 0.22), rough=0.5, metal=0.6)
roof_m = P.principled("MI_Station_Roof", (0.3, 0.33, 0.32), rough=0.6, metal=0.4)
maroon = P.principled("MI_Station_Maroon", (0.36, 0.05, 0.07), rough=0.6)
board_m = P.principled("MI_Board_Yellow", (0.95, 0.75, 0.05), rough=0.5)
ink = P.principled("MI_Board_Ink", (0.02, 0.02, 0.02), rough=0.6)
wood = P.principled("MI_Stall_Wood", (0.35, 0.2, 0.1), rough=0.85)
tin = P.principled("MI_Stall_Steel", (0.7, 0.7, 0.72), rough=0.3, metal=0.9)
canvas = P.principled("MI_Stall_Canvas", (0.8, 0.22, 0.08), rough=0.8, cull=False)
wall_m = P.principled("MI_Boundary_Wall", (0.5, 0.47, 0.42), rough=0.95)
screen_b = P.principled("MI_Screen_Lamp_Glow", (0.2, 0.5, 1.0), rough=0.3, emission=(0.25, 0.55, 1.0), strength=1.0)
neon_p = P.principled("MI_Neon_Lamp_Glow", (1.0, 0.25, 0.65), rough=0.3, emission=(1.0, 0.2, 0.6), strength=1.0)
street_glow = P.principled("MI_Street_Lamp_Glow", (1.0, 0.75, 0.45), rough=0.3, emission=(1.0, 0.55, 0.2), strength=1.0)


def box(bm, center, size, mat=0):
    m = Matrix.Translation(center) @ Matrix.Diagonal((*size, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = mat


def cyl(bm, base, r1, r2, h, segs=8, mat=0):
    m = Matrix.Translation(Vector(base) + Vector((0, 0, h / 2)))
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat


def plane(name, x0, x1, z0, z1, mat, tile=4.0, y=0.0):
    bm = bmesh.new()
    vs = [bm.verts.new(G(x, z, y)) for x, z in ((x0, z0), (x0, z1), (x1, z1), (x1, z0))]
    f = bm.faces.new(vs)
    uv = bm.loops.layers.uv.new("UVMap")
    for loop in f.loops:
        co = loop.vert.co
        loop[uv].uv = (co.x / tile, -co.y / tile)
    f.normal_update()
    if f.normal.z < 0:
        f.normal_flip()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = root
    return ob


def city(name):
    return P.load_gltf(f"{CITY}/{name}.gltf", name)


def zk(sub, name):
    return P.load_gltf(f"{ZK}/{sub}/glTF/{name}.gltf", name)


def swap_material(t, old, new):
    for i, m in enumerate(t.data.materials):
        if m and m.name.startswith(old):
            t.data.materials[i] = new


# ------------------------------------------------------------------ ground: forecourt, road, pavement south
plane("Ground_North", -80, 80, -80, 6.0, plaza, y=-0.03)
plane("Ground_South", -80, 80, 24.0, 80, plaza, y=-0.03)
road = city("Street_4Lane")
for k in range(-13, 14):
    S.add("Road", road, k * 6.0, ROAD_Z, y=-0.15)  # the kit pieces stand 0.15 proud: sink them so the top is the ground (y 0)
paving = city("Sidewalk_NoCurb_3m")  # paving slabs on the forecourt and the south pavement
for i in range(-12, 12):
    x = i * 3.0 + 1.5
    for j in range(-11, 2):           # forecourt, z -31.5 .. 7.5 (under the road's own kerb)
        S.add("Paving", paving, x, j * 3.0 + 1.5 - 0.0, y=-0.15)
    for j in range(8, 15):            # south pavement, z 24 .. 45
        S.add("Paving", paving, x, j * 3.0 + 1.5, y=-0.15)

# ------------------------------------------------------------------ station: platform, canopy, board, train, tracks
def build_station(bm):
    box(bm, G(0, -36.5, 0.45), (84, 7.0, 0.9), 0)                  # platform
    box(bm, G(0, -33.15, 0.91), (84, 0.3, 0.02), 1)                # yellow edge line
    for x in range(-40, 41, 8):
        for z in (-34.0, -39.0):
            cyl(bm, G(x, z, 0.9), 0.16, 0.16, 4.3, 10, 2)
    box(bm, G(0, -36.5, 5.3), (86, 9.5, 0.25), 3)                  # roof
    box(bm, G(0, -31.8, 4.95), (86, 0.18, 0.75), 4)                # maroon fascia
    box(bm, G(0, -31.7, 5.38), (86, 0.1, 0.1), 5)                  # pink neon strip
    box(bm, G(0, -31.95, 3.9), (7.2, 0.12, 1.4), 6)                # station name board
    for x in (-3.0, 3.0):
        cyl(bm, G(x, -32.0, 4.6), 0.04, 0.04, 0.4, 6, 2)
    box(bm, G(0, -47.5, 1.4), (170, 0.5, 2.8), 7)                  # boundary wall behind the tracks
station = P.mesh_template("Station", build_station, [platform_m, edge_m, steel, roof_m, maroon, neon_p, board_m, wall_m])
P.place(root, station, "Station", 0, 0)

cu = bpy.data.curves.new("BoardText", "FONT")
cu.body = "ANDHERI"
cu.align_x = "CENTER"
cu.align_y = "CENTER"
cu.size = 1.0
cu.extrude = 0.02
tob = bpy.data.objects.new("BoardText", cu)
bpy.context.scene.collection.objects.link(tob)
me = bpy.data.meshes.new_from_object(tob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
bpy.data.objects.remove(tob, do_unlink=True)
me.materials.clear()
me.materials.append(ink)
me.transform(Matrix.Rotation(math.radians(90), 4, "X"))
text = bpy.data.objects.new("BoardText", me)
P.place(root, text, "BoardText", 0, -31.85, y=3.9)

track = P.load_blend(f"{TRAIN}/RailwayTrack_Straight.blend", "Track")
for k in range(-3, 4):
    S.add("Track", track, k * 27.0, -42.5, sxyz=(1.5, 1.5, 1.5))
cream = P.principled("MI_Train_Cream", (0.8, 0.72, 0.52), rough=0.5)
train_maroon = P.principled("MI_Train_Maroon", (0.42, 0.06, 0.08), rough=0.5)
front = P.load_blend(f"{TRAIN}/HighSpeed_Front.blend", "TrainFront")
wagon = P.load_blend(f"{TRAIN}/HighSpeed_Wagon.blend", "TrainWagon")
for t in (front, wagon):
    swap_material(t, "White", cream)
    swap_material(t, "Blue", train_maroon)
P.place(root, front, "TrainFront", 44.0, -42.5, scale=1.5)
for k in range(4):
    S.add("Wagon", wagon, 26.0 - k * 17.0, -42.5, sxyz=(1.5, 1.5, 1.5))

# ------------------------------------------------------------------ buildings: offices both sides, tech park behind the tracks
big = city("Building_Large_2")
mid = city("Building_Medium_2_001")
small = city("Building_Small_1")
for x in (-34.0, -8.0, 44.0):
    P.place(root, big if x in (-8.0, 44.0) else mid, f"Tower_{x:.0f}", x, -62.0)
for side in (-1, 1):
    rot = math.radians(-90 if side > 0 else 90)
    P.place(root, small, f"Block_N_{side}", side * 39.5, -23.0, rot=rot)
    P.place(root, mid, f"Block_M_{side}", side * 38.5, -6.0, rot=rot)
    P.place(root, small, f"Block_S_{side}", side * 39.5, 33.0, rot=rot)
def build_south(bm):  # plain low blocks south of the road (mostly behind the camera; cheap)
    for x in (-36.0, -12.0, 12.0, 36.0):
        box(bm, G(x, 52.0, 5.0), (20.0, 14.0, 10.0), 0)
        box(bm, G(x, 44.9, 3.2), (14.0, 0.2, 2.0), 1)
south = P.mesh_template("SouthBlocks", build_south, [wall_m, screen_b])
P.place(root, south, "SouthBlocks", 0, 0)

# blue screens and hoardings on the side blocks, facing the forecourt
def build_screens(bm):
    for side in (-1, 1):
        for z, y in ((-23.0, 8.5), (-6.0, 11.0), (33.0, 7.0)):
            box(bm, G(side * 31.9, z, y), (0.15, 6.0, 3.2), 0)
screens = P.mesh_template("Screens", build_screens, [screen_b])
P.place(root, screens, "Screens", 0, 0)

# ------------------------------------------------------------------ street: lights, stalled traffic, barriers, a chai stall
lamp = zk("Environment", "StreetLights")
swap_material(lamp, "Light", street_glow)
for x in (-24.0, -8.0, 8.0, 24.0):
    S.add("StreetLight", lamp, x, 6.6)
    colliders["circles"].append([x, 6.6, 0.25])
for x in (-16.0, 0.0, 16.0):
    S.add("StreetLight", lamp, x, 23.4, rot=math.pi)
    colliders["circles"].append([x, 23.4, 0.25])
for x in (-20.0, 20.0):  # forecourt lights
    S.add("StreetLight", lamp, x, -12.0, rot=math.pi / 2)
    colliders["circles"].append([x, -12.0, 0.25])

cars = {"Sports": (zk("Vehicles", "Vehicle_Sports"), 1.34, 2.83),
        "Truck": (zk("Vehicles", "Vehicle_Truck"), 1.35, 2.62),
        "Pickup": (zk("Vehicles", "Vehicle_Pickup"), 1.16, 2.6)}
for kind, x, z, rot in (("Sports", -13.0, 11.5, 1.35), ("Truck", 14.0, 18.0, 1.62), ("Pickup", 2.5, 9.5, 0.55),
                        ("Sports", 25.0, 12.5, 2.1), ("Pickup", -25.0, 19.0, -1.2)):
    t, hx, hz = cars[kind]
    P.place(root, t, f"Car_{kind}_{x:.0f}", x, z, rot=rot)
    colliders["boxes"].append([x, z, hx, hz, round(rot, 3)])
barrier = zk("Environment", "TrafficBarrier_1")
cone = zk("Environment", "TrafficCone_1")
for x, z, rot in ((-6.0, 14.0, 0.3), (8.0, 21.0, -0.2), (-19.0, 8.5, 1.4)):
    S.add("Barrier", barrier, x, z, rot=rot)
    colliders["boxes"].append([x, z, 0.78, 0.44, rot])
for x, z in ((-4.5, 15.5), (-3.2, 16.8), (9.6, 20.0), (19.5, 15.0), (-17.0, 21.5)):
    S.add("Cone", cone, x, z)

bulb = P.principled("MI_Bulb_Lamp_Glow", (1.0, 0.85, 0.55), rough=0.3, emission=(1.0, 0.75, 0.4), strength=1.0)
canvas2 = P.principled("MI_Stall_Canvas_Blue", (0.08, 0.3, 0.75), rough=0.8, cull=False)
canvas3 = P.principled("MI_Stall_Canvas_Green", (0.1, 0.55, 0.25), rough=0.8, cull=False)


def build_stall(bm):  # a chai and vada pav cart: wooden counter, steel kettles, a canopy with a bulb under it
    box(bm, G(0, 0, 2.02), (0.16, 0.16, 0.16), 3)
    box(bm, G(0, 0, 0.5), (2.2, 1.1, 1.0), 0)
    for dx in (-0.6, 0.0, 0.6):
        cyl(bm, G(dx, 0.1, 1.0), 0.16, 0.12, 0.3, 10, 1)
    for dx in (-1.0, 1.0):
        cyl(bm, G(dx, 0.45, 1.0), 0.03, 0.03, 1.3, 6, 1)
    cyl(bm, G(0, 0, 2.3), 1.7, 0.05, 0.55, 12, 2)
stall = P.mesh_template("ChaiStall", build_stall, [wood, tin, canvas, bulb])
stall_b = P.mesh_template("ChaiStallBlue", build_stall, [wood, tin, canvas2, bulb])
stall_g = P.mesh_template("ChaiStallGreen", build_stall, [wood, tin, canvas3, bulb])
for t, x, z, rot in ((stall, -14.0, -10.0, 0.2), (stall, 17.0, -4.0, -0.4),     # the evening market along both sides
                     (stall_b, -25.5, -21.0, 1.57), (stall_g, -25.5, -15.0, 1.57), (stall, -25.5, -2.0, 1.57),
                     (stall_g, 25.5, -19.0, -1.57), (stall_b, 25.5, -9.0, -1.57), (stall_g, 25.5, 1.0, -1.57)):
    P.place(root, t, f"Stall_{x:.0f}_{z:.0f}", x, z, rot=rot)
    colliders["boxes"].append([x, z, 1.1, 0.55, rot])

# ------------------------------------------------------------------ neon: the IT tower, shop signs, string lights
glass = P.principled("MI_IT_Glass", (0.05, 0.09, 0.16), rough=0.12, metal=0.75)
office = P.principled("MI_Office_Lamp_Glow", (0.75, 0.9, 1.0), rough=0.4, emission=(0.7, 0.88, 1.0), strength=1.0)
neon_c = P.principled("MI_NeonCyan_Lamp_Glow", (0.2, 0.95, 1.0), rough=0.3, emission=(0.1, 0.9, 1.0), strength=1.0)
neon_v = P.principled("MI_NeonViolet_Lamp_Glow", (0.6, 0.25, 1.0), rough=0.3, emission=(0.55, 0.2, 1.0), strength=1.0)
neon_o = P.principled("MI_NeonOrange_Lamp_Glow", (1.0, 0.5, 0.1), rough=0.3, emission=(1.0, 0.45, 0.05), strength=1.0)
neon_g = P.principled("MI_NeonGreen_Lamp_Glow", (0.3, 1.0, 0.4), rough=0.3, emission=(0.25, 1.0, 0.35), strength=1.0)


def build_it(bm):  # the tech park tower the IT manager runs: dark glass, lit floors, cyan edges, a violet crown
    box(bm, G(0, 0, 24.0), (16.0, 16.0, 48.0), 0)
    for k in range(13):
        y = 3.5 + k * 3.4
        box(bm, G(0, 8.06, y), (15.2, 0.12, 0.8), 1)
        box(bm, G(-8.06, 0, y), (0.12, 15.2, 0.8), 1)
        box(bm, G(8.06, 0, y), (0.12, 15.2, 0.8), 1)
    for sx in (-1, 1):
        box(bm, G(sx * 8.1, 8.1, 24.0), (0.3, 0.3, 48.0), 2)
    box(bm, G(0, 0, 48.7), (16.6, 16.6, 1.4), 3)
    box(bm, G(0, 8.3, 1.9), (8.0, 0.3, 3.8), 1)
it_tower = P.mesh_template("ITTower", build_it, [glass, office, neon_c, neon_v])
P.place(root, it_tower, "ITTower", 20.0, -60.0)


def sign(text, x, z, y, size, mat, rot=0.0):
    cu = bpy.data.curves.new("Sign", "FONT")
    cu.body = text
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.size = size
    cu.extrude = 0.03
    ob = bpy.data.objects.new("Sign", cu)
    bpy.context.scene.collection.objects.link(ob)
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob, do_unlink=True)
    mesh.materials.clear()
    mesh.materials.append(mat)
    mesh.transform(Matrix.Rotation(math.radians(90), 4, "X"))
    P.place(root, bpy.data.objects.new("Sign_" + text, mesh), "Sign_" + text.replace(" ", "_"), x, z, rot=rot, y=y)


sign("DEADLINE DYNAMICS", 20.0, -51.6, 43.5, 1.55, neon_v)   # the IT company (made up)
sign("CHAI 24x7", -31.6, -14.0, 5.2, 1.1, neon_o, rot=math.radians(90))
sign("MOBILE REPAIR", -31.6, 2.0, 4.6, 0.9, neon_c, rot=math.radians(90))
sign("VADA PAV", 31.6, -16.0, 5.2, 1.1, neon_g, rot=math.radians(-90))
sign("CYBER CAFE", 31.6, 4.0, 4.6, 1.0, neon_v, rot=math.radians(-90))


def build_neon(bm):  # vertical strips and shopfront glow on the side blocks, string lights over the market
    cols = (0, 1, 2, 3)
    for side in (-1, 1):
        for i, z in enumerate((-26.0, -18.0, -8.0, 6.0, 12.0)):
            box(bm, G(side * 31.75, z, 6.5), (0.2, 0.2, 5.0), cols[(i + (side > 0)) % 4])
        for i, z in enumerate((-20.0, -6.0, 9.0)):
            box(bm, G(side * 31.8, z, 3.0), (0.1, 7.5, 0.5), cols[(i + 2) % 4])
        for zt in (-24.0, -12.0, 0.0):  # strings from the forecourt lamp to the market front
            a = Vector((side * 20.0, -12.0, 5.6))
            b = Vector((side * 31.4, zt, 7.0))
            for k in range(1, 12):
                f = k / 12.0
                p = a.lerp(b, f)
                p.z -= math.sin(f * math.pi) * 0.9
                box(bm, G(p.x, p.y, p.z), (0.2, 0.2, 0.2), (k + int(zt)) % 4)
neon = P.mesh_template("Neon", build_neon, [neon_o, neon_c, neon_g, neon_v])
P.place(root, neon, "Neon", 0, 0)

# ------------------------------------------------------------------ build 19: black-and-yellow autos, a film-city shoot
import mumbai_props as MP  # noqa: E402
auto = P.mesh_template("Auto", MP.build_auto, MP.auto_materials())
for x, z, dx, dz in ((-6.0, 19.5, 1.0, 0.0), (7.5, 12.8, -1.0, 0.0), (-20.5, 13.2, 1.0, 0.12), (19.5, 20.6, -1.0, 0.05),
                     (-0.5, 9.0, 1.0, -0.2),                                   # stuck in the rush-hour jam
                     (19.8, -26.4, 0.0, 1.0), (22.2, -26.8, 0.1, 1.0), (24.6, -26.3, -0.05, 1.0)):  # the auto stand
    rot = MP.face(dx, dz)
    P.place(root, auto, f"Auto_{x:.0f}_{z:.0f}", x, z, rot=rot)
    colliders["boxes"].append([x, z, 0.68, 1.32, round(rot, 3)])
fm = MP.film_materials()
facade = P.mesh_template("FilmSet", MP.build_facade, fm)
P.place(root, facade, "FilmSet", -21.5, -24.5, rot=MP.face(0, 1))
colliders["boxes"].append([-21.5, -24.4, 4.6, 1.3, 0.0])
studio = P.mesh_template("StudioLight", MP.build_studio_light, fm)
for x, z, dx, dz in ((-17.6, -19.0, -0.35, -1.0), (-25.0, -18.6, 0.3, -1.0), (-12.2, -12.5, -0.6, 1.0)):
    P.place(root, studio, f"StudioLight_{x:.0f}", x, z, rot=MP.face(dx, dz))
    colliders["circles"].append([x, z, 0.5])
camera = P.mesh_template("FilmCamera", MP.build_camera, fm)
P.place(root, camera, "FilmCamera", -21.0, -16.4)
colliders["circles"].append([-21.0, -16.4, 0.75])
crew = P.mesh_template("FilmCrew", MP.build_crew, fm)
P.place(root, crew, "FilmCrew", -16.2, -14.2, rot=MP.face(-0.8, -0.6))
colliders["circles"].append([-16.2, -14.2, 0.55])
neon_r = P.principled("MI_NeonRed_Lamp_Glow", (1.0, 0.15, 0.1), rough=0.3, emission=(1.0, 0.12, 0.08), strength=1.0)
sign("STUDIO 7  SHOOT IN PROGRESS", -21.5, -24.9, 7.1, 0.55, neon_r)

# ------------------------------------------------------------------ markers for the game
P.marker(root, "SPAWN_Ash", -0.7, -3.0, facing=0)
P.marker(root, "SPAWN_Ana", 0.7, -3.0, facing=0)
gates = [(-14.0, -31.0), (0.0, -31.0), (14.0, -31.0), (-31.5, 15.0), (31.5, 15.0)]
for i, (gx, gz) in enumerate(gates):
    P.marker(root, f"GATE_{i}", gx, gz, width=4.0)
P.marker(root, "COLLIDERS", 0, 0, data=colliders)
P.marker(root, "BOUNDS", 0, 0, play=PLAY, fence=PLAY + 1.0)

tris = S.tris + sum(P.tri_count_mesh(o.data) for o in root.children_recursive if o.type == "MESH" and o.parent == root)
P.export_place(OUT, root)
print(f"TRIS {tris}")
print(json.dumps({"counts": S.count, "colliders": {k: len(v) for k, v in colliders.items()}, "gates": len(gates),
                  "seconds": round(time.time() - T0)}))
