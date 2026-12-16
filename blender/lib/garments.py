"""Clothes, hair colours and props made by script on top of the Universal Base Characters bodies.
Coordinates are the rest (T-pose) armature space: +Z up, the character faces -Y, +X is its left."""
import math
import os
import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT_TEX = os.environ.get("YOM_TEX_OUT", "/tmp/yom_textures")


# ------------------------------------------------------------------ materials and textures

def material(name, color, rough=0.75, metal=0.0, emission=None, strength=1.0, image=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*color, 1.0)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if emission:
        p.inputs["Emission Color"].default_value = (*emission, 1.0)
        p.inputs["Emission Strength"].default_value = strength
    if image is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.links.new(tex.outputs["Color"], p.inputs["Base Color"])
    m.use_backface_culling = False
    return m


def base_color_image(mat):
    """The image node that feeds Base Color, searching back through any mix nodes."""
    p = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    stack = [l.from_node for l in p.inputs["Base Color"].links]
    while stack:
        n = stack.pop()
        if n.type == "TEX_IMAGE":
            return n
        for inp in n.inputs:
            stack += [l.from_node for l in inp.links]
    return next((n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and "Normal" not in n.image.name), None)


def _pixels(img):
    a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)


def _save(img_name, arr):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(img_name, w, h, alpha=True)
    img.pixels.foreach_set(arr.astype(np.float32).ravel())
    os.makedirs(OUT_TEX, exist_ok=True)
    img.filepath_raw = os.path.join(OUT_TEX, img_name + ".png")
    img.file_format = "PNG"
    img.save()
    return img


def recolor(mat, new_name, color, keep_detail=1.0):
    """Hair-style recolour: keep the texture's light/dark detail, replace its hue with `color`."""
    node = base_color_image(mat)
    src = _pixels(node.image)
    lum = src[..., :3] @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    lum = lum / max(1e-4, float(np.percentile(lum, 60)))
    detail = 1.0 + (lum - 1.0) * keep_detail
    out = src.copy()
    out[..., :3] = np.clip(detail[..., None] * np.array(color, dtype=np.float32), 0, 1)
    m = mat.copy()
    m.name = new_name
    base_color_image(m).image = _save(new_name + "_BaseColor", out)
    return m


def tint_skin(mat, new_name, mult=(1, 1, 1), blotch=0.0, seed=3):
    """Multiply the skin texture; `blotch` adds dark low-frequency patches (decay)."""
    node = base_color_image(mat)
    src = _pixels(node.image)
    out = src.copy()
    out[..., :3] *= np.array(mult, dtype=np.float32)
    if blotch:
        rng = np.random.default_rng(seed)
        h, w = out.shape[:2]
        noise = np.zeros((h, w), np.float32)
        for scale, amp in ((16, 1.0), (32, 0.5), (64, 0.25)):
            grid = rng.random((scale + 1, scale + 1)).astype(np.float32)
            ys, xs = np.linspace(0, scale, h), np.linspace(0, scale, w)
            y0, x0 = np.floor(ys).astype(int).clip(0, scale - 1), np.floor(xs).astype(int).clip(0, scale - 1)
            fy, fx = (ys - y0)[:, None], (xs - x0)[None, :]
            fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)  # smoothstep, no blocky squares
            a, b = grid[y0][:, x0], grid[y0][:, x0 + 1]
            c2, d = grid[y0 + 1][:, x0], grid[y0 + 1][:, x0 + 1]
            noise += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c2 * (1 - fx) + d * fx) * fy)
        noise = (noise - noise.min()) / (noise.max() - noise.min())
        k = np.clip((noise - 0.55) * 3.0, 0, 1) * blotch
        out[..., :3] *= (1 - k[..., None] * np.array([0.55, 0.45, 0.6], np.float32))
    m = mat.copy()
    m.name = new_name
    base_color_image(m).image = _save(new_name + "_BaseColor", np.clip(out, 0, 1))
    return m


# ------------------------------------------------------------------ mesh helpers

def _link_like(body, ob):
    body.users_collection[0].objects.link(ob)
    ob.parent = body.parent
    ob.matrix_parent_inverse = body.matrix_parent_inverse.copy()
    ob.matrix_world = body.matrix_world.copy()
    for m in body.modifiers:
        if m.type == "ARMATURE":
            ob.modifiers.new("Armature", "ARMATURE").object = m.object


def _set_material(ob, mat):
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.material_index = 0


def shell(body, name, keep, offset, mat, cuts=(), drop=None, smooth_iter=0):
    """Copy the body surface where keep(face centre) is true, cut cleanly along `cuts`
    (list of (point, normal)), push it out by `offset` metres. Keeps skin weights.
    `drop(centre)` removes extra faces (an open jacket front, holes)."""
    me = body.data.copy()
    me.name = name
    ob = bpy.data.objects.new(name, me)
    _link_like(body, ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    for co, no in cuts:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    dead = [f for f in bm.faces if not keep(f.calc_center_median()) or (drop and drop(f.calc_center_median()))]
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    # weld UV-seam duplicates first, or the offset opens cracks along every seam
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    relax_boundary(bm, 6)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * offset
    for _ in range(smooth_iter):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=0.5,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(me)
    bm.free()
    _set_material(ob, mat)
    return ob


def relax_boundary(bm, iterations=6, factor=0.5):
    """Smooth open edges (hems, necklines) along themselves so they don't zig-zag across triangles."""
    for _ in range(iterations):
        moves = {}
        for v in bm.verts:
            nb = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
            if len(nb) == 2:
                moves[v] = v.co.lerp((nb[0].co + nb[1].co) / 2, factor)
        for v, co in moves.items():
            v.co = co


def hide_under(body, covered):
    """Delete body faces fully hidden by clothes (no poke-through, fewer triangles)."""
    bm = bmesh.new()
    bm.from_mesh(body.data)
    dead = [f for f in bm.faces if all(covered(v.co) for v in f.verts)]
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()


def _bvh(body):
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.faces.ensure_lookup_table()
    return bm, BVHTree.FromBMesh(bm)


def transfer_weights(ob, body, only=None):
    """Give a generated mesh the skin weights of the nearest body surface point."""
    bm, tree = _bvh(body)
    dl = bm.verts.layers.deform.verify()
    names = {g.index: g.name for g in body.vertex_groups}
    for g in body.vertex_groups:
        if g.name not in ob.vertex_groups:
            ob.vertex_groups.new(name=g.name)
    for v in ob.data.vertices:
        loc, nrm, idx, dist = tree.find_nearest(v.co)
        f = bm.faces[idx]
        acc = {}
        ws = [1.0 / max(1e-4, (fv.co - loc).length) for fv in f.verts]
        tot = sum(ws)
        for fv, w in zip(f.verts, ws):
            for gi, gw in fv[dl].items():
                acc[names[gi]] = acc.get(names[gi], 0) + gw * w / tot
        if only:
            acc = {k: w for k, w in acc.items() if k in only} or {only[0]: 1.0}
        s = sum(acc.values()) or 1
        for k, w in acc.items():
            ob.vertex_groups[k].add([v.index], w / s, "REPLACE")
    bm.free()


def drape_path(body, pts, lift):
    """Project a rough path onto the body surface and lift it off by `lift` metres."""
    bm, tree = _bvh(body)
    out = []
    for p in pts:
        loc, nrm, idx, dist = tree.find_nearest(Vector(p))
        out.append(loc + nrm * lift)
    bm.free()
    return out


def catmull(path, per=4):
    pts = [path[0]] + list(path) + [path[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(path[-1])
    return out


def ribbon(body, name, path, width, mat, thickness=0.006, taper=1.0):
    """A flat strip (scarf tail, bag strap) along a smoothed `path`, facing outwards from the body."""
    path = catmull([Vector(p) for p in path])
    bm = bmesh.new()
    rows = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = t.cross(Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))).normalized()
        w = width * (1 - (1 - taper) * i / max(1, len(path) - 1))
        rows.append([bm.verts.new(p - side * w / 2), bm.verts.new(p + side * w / 2)])
    for a, b in zip(rows, rows[1:]):
        bm.faces.new((a[0], a[1], b[1], b[0]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    _link_like(body, ob)
    if thickness:
        sol = ob.modifiers.new("Solidify", "SOLIDIFY")
        sol.thickness = thickness
        sol.offset = 0
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
    _set_material(ob, mat)
    transfer_weights(ob, body)
    return ob


def ring_mesh(body, name, rings, mat, segs=32, arc=(0, 2 * math.pi), weights=None):
    """Loft of ellipses. rings: [(cx, cy, z, rx, ry)] from top to bottom."""
    bm = bmesh.new()
    a0, a1 = arc
    full = abs((a1 - a0) - 2 * math.pi) < 1e-6
    n = segs if full else segs + 1
    loops = []
    for cx, cy, z, rx, ry in rings:
        loop = []
        for i in range(n):
            a = a0 + (a1 - a0) * i / segs
            loop.append(bm.verts.new((cx + math.sin(a) * rx, cy - math.cos(a) * ry, z)))
        loops.append(loop)
    for la, lb in zip(loops, loops[1:]):
        for i in range(segs):
            j = (i + 1) % n
            bm.faces.new((la[i], la[j], lb[j], lb[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    _link_like(body, ob)
    _set_material(ob, mat)
    if weights:
        for g in body.vertex_groups:
            ob.vertex_groups.new(name=g.name)
        for v in me.vertices:
            for k, w in weights(v.co).items():
                if w > 0:
                    ob.vertex_groups[k].add([v.index], w, "REPLACE")
    else:
        transfer_weights(ob, body)
    return ob


def body_section(body, z, band=0.012, pred=lambda co: True):
    """Ellipse (cx, cy, rx, ry) that fits the body's cross-section at height z."""
    pts = [v.co for v in body.data.vertices if abs(v.co.z - z) < band and pred(v.co)]
    xs = [p.x for p in pts]
    ys = [p.y for p in pts]
    return (0.0, (max(ys) + min(ys)) / 2, max(abs(min(xs)), abs(max(xs))), (max(ys) - min(ys)) / 2)


def box(body, name, center, size, mat, bevel=0.015, only=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector(center)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    _link_like(body, ob)
    if bevel:
        bv = ob.modifiers.new("Bevel", "BEVEL")
        bv.width = bevel
        bv.segments = 2
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
    _set_material(ob, mat)
    transfer_weights(ob, body, only=only)
    return ob


def tear_holes(ob, frac, seed=1, region=lambda co: True):
    """Delete a few random faces for a torn look."""
    rng = np.random.default_rng(seed)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    dead = [f for f in bm.faces if region(f.calc_center_median()) and rng.random() < frac]
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()


def tri_count(objs):
    n = 0
    for o in objs:
        if o.type == "MESH":
            dg = bpy.context.evaluated_depsgraph_get()
            me = o.evaluated_get(dg).to_mesh()
            me.calc_loop_triangles()
            n += len(me.loop_triangles)
            o.evaluated_get(dg).to_mesh_clear()
    return n


def tube(body, name, path, radius, mat, closed=False, sides=10, flat=1.0, weights_only=None):
    """A round tube along `path` (scarf loop, straps). `flat` < 1 squashes it against the body."""
    bm = bmesh.new()
    n = len(path)
    rings = []
    for i, p in enumerate(path):
        a = path[(i - 1) % n] if closed else path[max(i - 1, 0)]
        b = path[(i + 1) % n] if closed else path[min(i + 1, n - 1)]
        t = (b - a).normalized()
        out = Vector((p.x, p.y, 0)).normalized() if Vector((p.x, p.y, 0)).length > 1e-4 else Vector((0, -1, 0))
        up = t.cross(out).normalized()
        out = up.cross(t).normalized()
        ring = []
        for k in range(sides):
            ang = 2 * math.pi * k / sides
            ring.append(bm.verts.new(p + out * math.cos(ang) * radius * flat + up * math.sin(ang) * radius))
        rings.append(ring)
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
    for ra, rb in pairs:
        for k in range(sides):
            bm.faces.new((ra[k], ra[(k + 1) % sides], rb[(k + 1) % sides], rb[k]))
    if not closed:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    _link_like(body, ob)
    _set_material(ob, mat)
    transfer_weights(ob, body, only=weights_only)
    return ob


def split_material(ob, mat, pred):
    """Give faces whose centre matches `pred` a second material (soles, cuffs, trims)."""
    ob.data.materials.append(mat)
    idx = len(ob.data.materials) - 1
    for p in ob.data.polygons:
        if pred(p.center):
            p.material_index = idx


def smooth(ob):
    for p in ob.data.polygons:
        p.use_smooth = True


class WeightSampler:
    """Skin weights of the nearest body surface point, for generated meshes."""
    def __init__(self, body):
        self.bm, self.tree = _bvh(body)
        self.dl = self.bm.verts.layers.deform.verify()
        self.names = {g.index: g.name for g in body.vertex_groups}

    def at(self, co):
        loc, nrm, idx, dist = self.tree.find_nearest(Vector(co))
        f = self.bm.faces[idx]
        ws = [1.0 / max(1e-4, (fv.co - loc).length) for fv in f.verts]
        tot = sum(ws)
        acc = {}
        for fv, w in zip(f.verts, ws):
            for gi, gw in fv[self.dl].items():
                acc[self.names[gi]] = acc.get(self.names[gi], 0) + gw * w / tot
        s = sum(acc.values()) or 1
        return {k: v / s for k, v in acc.items()}


def blend_weights(a, b, t):
    out = {}
    for k, v in a.items():
        out[k] = out.get(k, 0) + v * (1 - t)
    for k, v in b.items():
        out[k] = out.get(k, 0) + v * t
    return out


def hang_path(body, start, steps, step_len=0.06, drift_x=0.0, lift=0.02):
    """Cloth hanging straight down the front from `start`: each point sits `lift` in front of
    the body and never tucks back in under a curve (it falls off the bust like real cloth)."""
    bm, tree = _bvh(body)
    pts, y_front = [], Vector(start).y
    x, z = Vector(start).x, Vector(start).z
    for i in range(steps):
        hit = tree.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))
        surf = hit[0].y - lift if hit[0] is not None else y_front
        y_front = min(y_front, surf)
        pts.append(Vector((x, y_front, z)))
        x += drift_x
        z -= step_len
    bm.free()
    return pts
