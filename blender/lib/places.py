"""Helpers for building places (level arenas) by script: asset templates, scattering into chunked
GPU instances, ground textures painted from world-space noise, baked ambient occlusion and the
marker nodes the game reads (spawns, gates, colliders, lamps).

Coordinates: game space has x to the right, z towards the default camera (south) and y up.
`G(x, z, y)` converts to Blender space (x, -z, y); the glTF exporter turns that back into (x, y, z)."""
import json
import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

OUT_TEX = os.environ.get("YOM_TEX_OUT", "/tmp/yom_textures")


def G(x, z, y=0.0):
    return Vector((x, -z, y))


def scene_root(name):
    """An empty at the origin that every exported object of the place hangs from."""
    ob = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ------------------------------------------------------------------ templates (source meshes)

def join_to_template(objs, name, base_origin=True):
    """Merge mesh objects into one new mesh object (unlinked, used as a template). Transforms are
    applied; the origin is moved to the centre of the base so scale and rotation act at ground level."""
    bm = bmesh.new()
    mats = []
    for o in objs:
        if o.type != "MESH":
            continue
        tmp = bmesh.new()
        tmp.from_mesh(o.data)
        tmp.transform(o.matrix_world)
        remap = []
        for m in o.data.materials:
            if m not in mats:
                mats.append(m)
            remap.append(mats.index(m))
        for f in tmp.faces:
            f.material_index = remap[f.material_index] if remap else 0
        me = bpy.data.meshes.new("tmp")
        tmp.to_mesh(me)
        tmp.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    if base_origin:
        xs = [v.co for v in bm.verts]
        lo = Vector((min(c.x for c in xs), min(c.y for c in xs), min(c.z for c in xs)))
        hi = Vector((max(c.x for c in xs), max(c.y for c in xs), max(c.z for c in xs)))
        bmesh.ops.translate(bm, verts=bm.verts, vec=-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    me.validate(clean_customdata=False)
    return bpy.data.objects.new(name, me)


def load_blend(path, name):
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = src.objects
    objs = [o for o in dst.objects if o is not None]
    t = join_to_template([o for o in objs if o.type == "MESH"], name)
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    t.name = t.data.name = name
    return t


def load_gltf(path, name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    t = join_to_template([o for o in objs if o.type == "MESH"], name)
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    t.name = t.data.name = name
    return t


def mesh_template(name, build, mats):
    """Make a template from a bmesh builder function: build(bm) fills the bmesh, using
    material indices into `mats`."""
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    return bpy.data.objects.new(name, me)


def tri_count_mesh(me):
    me.calc_loop_triangles()
    return len(me.loop_triangles)


# ------------------------------------------------------------------ materials

def principled(name, color=(0.8, 0.8, 0.8), rough=0.8, metal=0.0, image=None, alpha_clip=False,
               emission=None, strength=1.0, alpha=None, cull=True):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type not in ("OUTPUT_MATERIAL",):
            nt.nodes.remove(n)
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    p = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(p.outputs[0], out.inputs["Surface"])
    p.inputs["Base Color"].default_value = (*color, 1.0)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if image is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.links.new(tex.outputs["Color"], p.inputs["Base Color"])
        if alpha_clip:
            rnd = nt.nodes.new("ShaderNodeMath")
            rnd.operation = "ROUND"
            nt.links.new(tex.outputs["Alpha"], rnd.inputs[0])
            nt.links.new(rnd.outputs[0], p.inputs["Alpha"])
    if alpha is not None:
        p.inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
    if emission:
        p.inputs["Emission Color"].default_value = (*emission, 1.0)
        p.inputs["Emission Strength"].default_value = strength
    m.use_backface_culling = cull
    return m


def load_image(path):
    return bpy.data.images.load(path, check_existing=True)


def save_image(name, rgb, alpha=None):
    """Save an sRGB float array (h, w, 3) in [0, 1] as a PNG and return the Blender image."""
    h, w = rgb.shape[:2]
    a = np.ones((h, w, 1), np.float32) if alpha is None else alpha[..., None].astype(np.float32)
    img = bpy.data.images.get(name) or bpy.data.images.new(name, w, h, alpha=alpha is not None)
    img.pixels.foreach_set(np.concatenate([np.clip(rgb, 0, 1), a], -1).astype(np.float32).ravel())
    os.makedirs(OUT_TEX, exist_ok=True)
    img.filepath_raw = os.path.join(OUT_TEX, name + ".png")
    img.file_format = "PNG"
    img.save()
    return img


def image_pixels(img):
    a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)


# ------------------------------------------------------------------ world-space noise

def _hash(ix, iz, seed):
    h = (ix.astype(np.int64) * 374761393 + iz.astype(np.int64) * 668265263 + seed * 1013904223) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float32) / float(0xFFFFFF)


def noise(X, Z, freq, seed=0):
    """Smooth value noise in [0, 1], continuous across textures because it is a function of world x, z."""
    x, z = X * freq, Z * freq
    ix, iz = np.floor(x), np.floor(z)
    fx, fz = x - ix, z - iz
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    a, b = _hash(ix, iz, seed), _hash(ix + 1, iz, seed)
    c, d = _hash(ix, iz + 1, seed), _hash(ix + 1, iz + 1, seed)
    return (a + (b - a) * fx) * (1 - fz) + (c + (d - c) * fx) * fz


def fbm(X, Z, freq, octaves=4, seed=0):
    total, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total = total + noise(X, Z, freq * (2 ** o), seed + o * 17) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    """Blend colour arrays/tuples a -> b by weight t (h, w)."""
    a = np.asarray(a, np.float32)
    b = np.asarray(b, np.float32)
    return a + (b - a) * t[..., None]


def polyline_distance(X, Z, pts, reach):
    """Distance from each texel (world X, Z grids) to a polyline, computed only within `reach`
    metres of it (farther texels get `reach`). X, Z are regular grids (X varies along axis 1)."""
    d = np.full(X.shape, reach, np.float32)
    x0, dx = X[0, 0], X[0, 1] - X[0, 0]
    z0, dz = Z[0, 0], Z[1, 0] - Z[0, 0]
    h, w = X.shape
    for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
        lo_x, hi_x = min(ax, bx) - reach, max(ax, bx) + reach
        lo_z, hi_z = min(az, bz) - reach, max(az, bz) + reach
        ca, cb = sorted(((lo_x - x0) / dx, (hi_x - x0) / dx))
        ra, rb = sorted(((lo_z - z0) / dz, (hi_z - z0) / dz))   # dz < 0: rows run north to south
        c0, c1 = max(0, int(ca)), min(w, int(cb) + 2)
        r0, r1 = max(0, int(ra)), min(h, int(rb) + 2)
        if c0 >= c1 or r0 >= r1:
            continue
        px, pz = X[r0:r1, c0:c1], Z[r0:r1, c0:c1]
        vx, vz = bx - ax, bz - az
        L2 = max(vx * vx + vz * vz, 1e-9)
        t = np.clip(((px - ax) * vx + (pz - az) * vz) / L2, 0, 1)
        dd = np.hypot(px - (ax + t * vx), pz - (az + t * vz))
        d[r0:r1, c0:c1] = np.minimum(d[r0:r1, c0:c1], dd)
    return d


def catmull(pts, per=8):
    """Catmull-Rom spline through (x, z) points."""
    P = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = (np.array(P[j], float) for j in (i - 1, i, i + 1, i + 2))
        for k in range(per):
            t = k / per
            out.append(tuple(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                    + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)))
    out.append(tuple(pts[-1]))
    return out


def min_dist_to_polylines(x, z, lines):
    best = 1e9
    for pts in lines:
        for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
            vx, vz = bx - ax, bz - az
            L2 = max(vx * vx + vz * vz, 1e-9)
            t = min(1, max(0, ((x - ax) * vx + (z - az) * vz) / L2))
            best = min(best, math.hypot(x - ax - t * vx, z - az - t * vz))
    return best


# ------------------------------------------------------------------ ground meshes

def ground_grid(name, half, step, uv_half, hole=None, height=None):
    """A square grid of `half` metres around the origin (game space). UVs map world x, z in
    [-uv_half, uv_half] to [0, 1]. `hole` cuts out a central square; `height(x, z)` lifts vertices."""
    bm = bmesh.new()
    n = int(round(2 * half / step))
    verts = {}
    for j in range(n + 1):
        for i in range(n + 1):
            x, z = -half + i * step, -half + j * step
            y = height(x, z) if height else 0.0
            verts[i, j] = bm.verts.new(G(x, z, y))
    uv = bm.loops.layers.uv.new("UVMap")
    for j in range(n):
        for i in range(n):
            cx, cz = -half + (i + 0.5) * step, -half + (j + 0.5) * step
            if hole and abs(cx) < hole and abs(cz) < hole:
                continue
            f = bm.faces.new([verts[i, j], verts[i, j + 1], verts[i + 1, j + 1], verts[i + 1, j]])
            for loop in f.loops:
                co = loop.vert.co
                loop[uv].uv = ((co.x + uv_half) / (2 * uv_half), 1 - (-co.y + uv_half) / (2 * uv_half))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.normal_update()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def texel_grid(res, uv_half):
    """World X, Z coordinates of each texel centre of a res x res texture covering [-uv_half, uv_half].
    Row 0 of a Blender image is the bottom (v = 0), which is world z = +uv_half (south)."""
    c = (np.arange(res, dtype=np.float32) + 0.5) / res
    xs = -uv_half + c * 2 * uv_half
    zs = uv_half - c * 2 * uv_half
    return np.meshgrid(xs, zs)


# ------------------------------------------------------------------ scattering

class Scatter:
    """Linked duplicates of template meshes, grouped under one empty per (kind, chunk) so the glTF
    exporter writes each group as a single EXT_mesh_gpu_instancing node and the game can cull chunks."""

    def __init__(self, root, chunk=16.0):
        self.root, self.chunk = root, chunk
        self.groups = {}
        self.count = {}
        self.tris = 0

    def add(self, kind, template, x, z, rot=0.0, scale=1.0, y=0.0, sxyz=None):
        key = (kind, math.floor(x / self.chunk), math.floor(z / self.chunk))
        parent = self.groups.get(key)
        if parent is None:
            parent = bpy.data.objects.new(f"{kind}_{key[1]}_{key[2]}", None)
            bpy.context.scene.collection.objects.link(parent)
            parent.parent = self.root
            self.groups[key] = parent
        ob = bpy.data.objects.new(kind, template.data)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = parent
        s = sxyz or (scale, scale, scale)
        ob.matrix_world = Matrix.Translation(G(x, z, y)) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Diagonal((*s, 1))
        self.count[kind] = self.count.get(kind, 0) + 1
        self.tris += tri_count_mesh(template.data)
        return ob


def place(root, template, name, x, z, rot=0.0, scale=1.0, y=0.0):
    """A single (non-instanced) copy of a template."""
    ob = bpy.data.objects.new(name, template.data)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = root
    ob.matrix_world = Matrix.Translation(G(x, z, y)) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Diagonal((scale, scale, scale, 1))
    return ob


def poisson(rng, count, sample, accept, min_d, tries=40):
    """Up to `count` points from sample() that pass accept(x, z) and keep `min_d` apart."""
    pts = []
    for _ in range(count * tries):
        if len(pts) >= count:
            break
        x, z = sample()
        if not accept(x, z):
            continue
        if all((x - a) ** 2 + (z - b) ** 2 >= min_d ** 2 for a, b in pts):
            pts.append((x, z))
    return pts


# ------------------------------------------------------------------ markers

def marker(root, name, x, z, y=0.0, **extras):
    ob = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = root
    ob.location = G(x, z, y)
    for k, v in extras.items():
        ob[k] = json.dumps(v) if isinstance(v, (list, dict)) else v
    return ob


# ------------------------------------------------------------------ baking

def bake_ao(ob, res, distance=4.0, samples=32):
    """Bake ambient occlusion for `ob` (its first UV map) into a res x res array in [0, 1]."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = False
    if sc.world is None:
        sc.world = bpy.data.worlds.new("World")
    sc.world.light_settings.distance = distance
    img = bpy.data.images.new(ob.name + "_AO", res, res, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    mat = ob.data.materials[0]
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    mat.node_tree.nodes.active = node
    for o in bpy.context.scene.objects:
        if o is not None:
            o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    sc.render.bake.margin = 4
    bpy.ops.object.bake(type="AO")
    ao = image_pixels(img)[..., 0].copy()
    mat.node_tree.nodes.remove(node)
    bpy.data.images.remove(img)
    return ao


# ------------------------------------------------------------------ export

def export_place(path, root):
    bpy.ops.object.select_all(action="DESELECT")
    for o in [root] + list(root.children_recursive):
        o.select_set(True)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_extras=True,
                              export_gpu_instances=os.environ.get("YOM_GPU_INSTANCES", "1") == "1", export_materials="EXPORT",
                              export_image_format=os.environ.get("YOM_IMAGE_FORMAT", "WEBP"))


# ------------------------------------------------------------------ impostors (far tree line)

def render_impostor(template, path, res=512, samples=16):
    """Render a template from the side (Cycles, transparent film, soft daylight) into a PNG for a
    distant billboard. Returns (image, card size S, centre height). Call before other objects are linked."""
    sc = bpy.context.scene
    vs = [v.co for v in template.data.vertices]
    w = max(max(c.x for c in vs) - min(c.x for c in vs), max(c.y for c in vs) - min(c.y for c in vs))
    h = max(c.z for c in vs)
    S = max(w, h) * 1.04
    ob = bpy.data.objects.new("imp_src", template.data)
    sc.collection.objects.link(ob)
    cd = bpy.data.cameras.new("imp_cam")
    cd.type, cd.ortho_scale = "ORTHO", S
    cam = bpy.data.objects.new("imp_cam", cd)
    sc.collection.objects.link(cam)
    cam.location = (0, -60, h / 2)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    sun = bpy.data.objects.new("imp_sun", bpy.data.lights.new("imp_sun", "SUN"))
    sun.data.energy = 2.2
    sun.rotation_euler = (math.radians(40), 0, math.radians(-30))
    sc.collection.objects.link(sun)
    if sc.world is None:
        sc.world = bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.85, 0.9, 1.0, 1)
    bg.inputs["Strength"].default_value = 0.9
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising = "CPU", samples, False
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for o in (ob, cam, sun):
        bpy.data.objects.remove(o, do_unlink=True)
    return load_image(path), S, h / 2


def card_template(name, img, S, cy, mat_name):
    """Two crossed alpha-tested quads showing an impostor image, normals pointing up."""
    def build(bm):
        uv = bm.loops.layers.uv.new("UVMap")
        for ax in ((1, 0), (0, 1)):
            dx, dy = ax[0] * S / 2, ax[1] * S / 2
            vs = [bm.verts.new(c) for c in ((-dx, -dy, cy - S / 2), (dx, dy, cy - S / 2), (dx, dy, cy + S / 2), (-dx, -dy, cy + S / 2))]
            f = bm.faces.new(vs)
            for loop, st in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                loop[uv].uv = st
    t = mesh_template(name, build, [principled(mat_name, image=img, alpha_clip=True, rough=1.0, cull=False)])
    t.data.normals_split_custom_set_from_vertices([(0, 0, 1)] * len(t.data.vertices))
    return t
