"""Film helpers for the story cutscenes: actors posed from the game's own GLBs, sets, snow, fire, fog, camera.

Nothing is keyframed. A cutscene is a function of time: for each frame it poses the actors, moves the camera
and renders, so any range of frames can be rendered on its own (see cutscenes/README.md)."""
import json
import math
import os
import random
import sys
import time

import bpy
import bmesh
from mathutils import Matrix, Quaternion, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, "..", "..", "game", "assets")
FPS = 24


def smooth(a, b, t):
    """0 before a, 1 after b, eased in between."""
    if b <= a:
        return float(t >= b)
    x = min(1.0, max(0.0, (t - a) / (b - a)))
    return x * x * (3 - 2 * x)


def mix(a, b, k):
    return a + (b - a) * k


# ------------------------------------------------------------------ materials
FOG = []  # the (colour, density, start) nodes of every material, so one call can change the weather


def _fog(mat):
    """Distance fog inside the material (camera rays only): no noise and almost no render cost."""
    nt = mat.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    if not out.inputs["Surface"].links:
        return
    src = out.inputs["Surface"].links[0].from_socket
    N, L = nt.nodes.new, nt.links.new
    cam, path = N("ShaderNodeCameraData"), N("ShaderNodeLightPath")
    sub, mul, exp, inv, gate = (N("ShaderNodeMath") for _ in range(5))
    sub.operation, mul.operation, exp.operation, inv.operation, gate.operation = "SUBTRACT", "MULTIPLY", "EXPONENT", "SUBTRACT", "MULTIPLY"
    mx = N("ShaderNodeMath")
    mx.operation = "MAXIMUM"
    mx.inputs[1].default_value = 0.0
    em, mixs = N("ShaderNodeEmission"), N("ShaderNodeMixShader")
    L(cam.outputs["View Distance"], sub.inputs[0])
    L(sub.outputs[0], mx.inputs[0])
    L(mx.outputs[0], mul.inputs[0])
    L(mul.outputs[0], exp.inputs[0])
    inv.inputs[0].default_value = 1.0
    L(exp.outputs[0], inv.inputs[1])
    L(inv.outputs[0], gate.inputs[0])
    L(path.outputs["Is Camera Ray"], gate.inputs[1])
    fac = gate.outputs[0]
    b = src.node if src.node.type == "BSDF_PRINCIPLED" else None
    if b and b.inputs["Alpha"].links:       # the see-through parts of leaf and grass cards stay clear in the fog
        cut = N("ShaderNodeMath")
        cut.operation = "MULTIPLY"
        L(fac, cut.inputs[0])
        L(b.inputs["Alpha"].links[0].from_socket, cut.inputs[1])
        fac = cut.outputs[0]
    L(fac, mixs.inputs[0])
    L(src, mixs.inputs[1])
    L(em.outputs[0], mixs.inputs[2])
    L(mixs.outputs[0], out.inputs["Surface"])
    FOG.append((em, mul, sub))


def fog_all():
    for m in bpy.data.materials:
        if m.node_tree and not m.get("film_fog") and not m.get("film_nofog"):
            _fog(m)
            m["film_fog"] = True


def set_fog(color, density, start=0.0):
    for em, mul, sub in FOG:
        em.inputs[0].default_value = (*color, 1)
        mul.inputs[1].default_value = -density
        sub.inputs[1].default_value = start


def mat(name, color, rough=0.8, metal=0.0, emit=None, strength=0.0, alpha=1.0, bump=0.0, bump_scale=6.0, vary=0.0, sss=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Alpha"].default_value = alpha
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = strength
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
    if bump or vary:
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = bump_scale
        nz.inputs["Detail"].default_value = 2.0
        nt.links.new(geo.outputs["Position"], nz.inputs["Vector"])
        if bump:
            bp = nt.nodes.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = bump
            bp.inputs["Distance"].default_value = 0.12
            nt.links.new(nz.outputs[0], bp.inputs["Height"])
            nt.links.new(bp.outputs[0], b.inputs["Normal"])
        if vary:
            r = nt.nodes.new("ShaderNodeValToRGB")
            r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = 0.3, 0.7
            r.color_ramp.elements[0].color = (*[c * (1 - vary) for c in color], 1)
            r.color_ramp.elements[1].color = (*[min(1, c * (1 + vary)) for c in color], 1)
            nt.links.new(nz.outputs[0], r.inputs[0])
            nt.links.new(r.outputs[0], b.inputs["Base Color"])
    return m


def ice_mat(name="Ice", clear=0.62):
    """Cheap clear ice: see-through face on, bright at the edges, with white frost veins (no refraction)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.5, 0.76, 0.95, 1)
    b.inputs["Roughness"].default_value = 0.12
    b.inputs["Emission Color"].default_value = (0.25, 0.6, 1.0, 1)
    b.inputs["Emission Strength"].default_value = 0.10
    tr = N("ShaderNodeBsdfTransparent")
    tr.inputs[0].default_value = (0.86, 0.95, 1.0, 1)
    geo, vor, ramp, lw = N("ShaderNodeNewGeometry"), N("ShaderNodeTexVoronoi"), N("ShaderNodeValToRGB"), N("ShaderNodeLayerWeight")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 2.3
    nz = N("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 3.0
    add = N("ShaderNodeMixRGB")
    add.inputs[0].default_value = 0.35
    L(geo.outputs["Position"], nz.inputs["Vector"])
    L(geo.outputs["Position"], add.inputs[1])
    L(nz.outputs["Color"], add.inputs[2])
    L(add.outputs[0], vor.inputs["Vector"])
    ramp.color_ramp.elements[0].color = (1, 1, 1, 1)
    ramp.color_ramp.elements[1].color = (0, 0, 0, 1)
    ramp.color_ramp.elements[1].position = 0.03
    L(vor.outputs["Distance"], ramp.inputs[0])
    lw.inputs[0].default_value = 0.35
    mx = N("ShaderNodeMath")
    mx.operation = "MAXIMUM"
    scale = N("ShaderNodeMath")
    scale.operation = "MULTIPLY"
    scale.inputs[1].default_value = 0.6 - 0.45 * clear
    L(ramp.outputs[0], scale.inputs[0])
    L(lw.outputs["Facing"], mx.inputs[0])
    L(scale.outputs[0], mx.inputs[1])
    plus = N("ShaderNodeMath")
    plus.operation = "ADD"
    plus.use_clamp = True
    plus.inputs[1].default_value = 1.0 - clear - 0.2
    L(mx.outputs[0], plus.inputs[0])
    ms = N("ShaderNodeMixShader")
    L(plus.outputs[0], ms.inputs[0])
    L(tr.outputs[0], ms.inputs[1])
    L(b.outputs[0], ms.inputs[2])
    L(ms.outputs[0], out.inputs["Surface"])
    return m


# ------------------------------------------------------------------ meshes
def obj(name, bm, mats, smooth_shade=False, loc=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in (mats if isinstance(mats, (list, tuple)) else [mats]):
        me.materials.append(m)
    if smooth_shade:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me)
    o.location = loc
    bpy.context.scene.collection.objects.link(o)
    return o


def rock(name, seed, size, material, detail=3, rough=0.35, flat=True, loc=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1.0)
    off = Vector((seed * 7.13, seed * 3.7, seed * 1.9))
    for v in bm.verts:
        n = noise.noise(v.co * 1.1 + off) * rough * 1.6 + noise.noise(v.co * 2.7 + off) * rough * 0.6
        v.co = v.co * (1 + n)
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return obj(name, bm, material, not flat, loc)


def shard(name, seed, size, material, loc=(0, 0, 0)):
    """A broken slab of ice: a bevelled, skewed box."""
    r = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co += Vector((r.uniform(-.16, .16), r.uniform(-.16, .16), r.uniform(-.16, .16) + (0.12 if v.co.x > 0 and v.co.z > 0 else 0)))
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(size) * 0.09, segments=1, affect="EDGES")
    return obj(name, bm, material, False, loc)


def icicle(bm, x, y, z, r, h, seed=0):
    rr = random.Random(seed)
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=0.004, radius2=r, depth=h,
                                matrix=Matrix.Translation((x, y, z - h / 2)))
    for v in res["verts"]:
        v.co.x += rr.uniform(-.12, .12) * r
        v.co.y += rr.uniform(-.12, .12) * r


def tube(bm, pts, r, segs=6, matidx=0):
    """A round rope or pole through the points."""
    rings = []
    for i, p in enumerate(pts):
        d = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
        a = d.orthogonal().normalized()
        b = d.cross(a)
        rad = r[i] if isinstance(r, (list, tuple)) else r
        rings.append([bm.verts.new(Vector(p) + (a * math.cos(k / segs * math.tau) + b * math.sin(k / segs * math.tau)) * rad) for k in range(segs)])
    for u, w in zip(rings, rings[1:]):
        for k in range(segs):
            bm.faces.new((u[k], u[(k + 1) % segs], w[(k + 1) % segs], w[k])).material_index = matidx
    for ring in (rings[0], rings[-1]):
        bm.faces.new(ring).material_index = matidx


# ------------------------------------------------------------------ actors
class Actor:
    """A game character: its clips are sampled once, then mixed and bent by hand per frame."""

    def __init__(self, path, clips, name, height_fix=0.0):
        before, acts0 = set(bpy.data.objects), set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ASSETS, path))
        new = [o for o in bpy.data.objects if o not in before]
        for o in [o for o in new if o.name.startswith("Icosphere")]:
            new.remove(o)
            bpy.data.objects.remove(o)
        self.name, self.objs = name, new
        self.arm = next(o for o in new if o.type == "ARMATURE")
        self.arm.name = name
        self.meshes = [o for o in new if o.type == "MESH"]
        ad = self.arm.animation_data
        acts = {a.name.split(".")[0]: a for a in bpy.data.actions if a not in acts0}
        self.clips = {}
        while ad.nla_tracks:
            ad.nla_tracks.remove(ad.nla_tracks[0])
        sc = bpy.context.scene
        for c in clips:
            a = acts[c]
            ad.action = a
            if a.slots:
                ad.action_slot = a.slots[0]
            n = int(round(a.frame_range[1]))
            fr = []
            for f in range(n + 1):
                sc.frame_set(f)
                fr.append([(pb.location.copy(), pb.rotation_quaternion.copy()) for pb in self.arm.pose.bones])
            self.clips[c] = fr
        ad.action = None
        for a in acts.values():
            bpy.data.actions.remove(a)
        self.arm.rotation_mode = "XYZ"
        self.base_scale = self.arm.scale.copy()
        self.hide(True)

    def hide(self, h=True):
        for o in self.objs:
            o.hide_render = h

    def place(self, x, y, z=0.0, face=(0, -1), scale=1.0):
        self.arm.location = (x, y, z)
        self.arm.rotation_euler = (0, 0, math.atan2(face[0], -face[1]))
        self.arm.scale = self.base_scale * scale

    def _sample(self, clip, t, loop):
        fr = self.clips[clip]
        n = len(fr) - 1
        f = t * FPS_CLIP
        f = f % n if loop else min(max(f, 0), n)
        i = int(f)
        j = min(i + 1, n)
        k = f - i
        return [(a[0].lerp(b[0], k), a[1].slerp(b[1], k)) for a, b in zip(fr[i], fr[j])]

    def play(self, clip, t, loop=True, other=None, k=0.0, t2=0.0, loop2=True, upper=False):
        """Pose from one clip, or a mix of two (k of the other). upper: the second only moves the upper body."""
        p = self._sample(clip, t, loop)
        q = self._sample(other, t2, loop2) if other and k > 0 else None
        for i, pb in enumerate(self.arm.pose.bones):
            l, r = p[i]
            if q and not (upper and not self._is_upper(pb.name)):
                l, r = l.lerp(q[i][0], k), r.slerp(q[i][1], k)
            pb.location, pb.rotation_quaternion, pb.scale = l, r, (1, 1, 1)  # scale too, or bending drifts over frames
        bpy.context.view_layer.update()

    @staticmethod
    def _is_upper(n):
        return not (n in ("root", "pelvis", "spine_01") or n.startswith(("thigh", "calf", "foot", "ball")))

    def head(self, bone="Head", up=0.0):
        return self.arm.matrix_world @ self.arm.pose.bones[bone].head + Vector((0, 0, up))

    def turn(self, bone, axis, deg):
        """Turn a bone (and all it carries) round a world axis through its joint. axis is in the actor's own
        frame: x = to the actor's left, y = back, z = up."""
        pb = self.arm.pose.bones[bone]
        h = pb.head.copy()
        R = Matrix.Rotation(math.radians(deg), 4, Vector(axis))
        pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()

    def _aim(self, bone, tip, to):
        pb = self.arm.pose.bones[bone]
        h = pb.head.copy()
        cur = (self.arm.pose.bones[tip].head - h).normalized()
        q = cur.rotation_difference((to - h).normalized())
        pb.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()

    def reach(self, side, target, k=1.0, pole=None, fingers=None, palm=None):
        """Two-bone reach: put the wrist at a world point (k blends in). fingers / palm: world directions."""
        P = self.arm.pose.bones
        u, l, h = f"upperarm_{side}", f"lowerarm_{side}", f"hand_{side}"
        inv = self.arm.matrix_world.inverted()
        W = P[h].head.copy()
        T = W.lerp(inv @ Vector(target), k)
        S = P[u].head.copy()
        a, b = (P[l].head - S).length, (W - P[l].head).length
        d = T - S
        dist = min(d.length, (a + b) * 0.995)
        d.normalize()
        pole = Vector(pole) if pole else Vector(((0.5 if side == "l" else -0.5), 0.4, -1))
        pole = (pole - d * pole.dot(d)).normalized()
        ca = max(-1, min(1, (a * a + dist * dist - b * b) / (2 * a * dist)))
        E = S + d * a * ca + pole * a * math.sqrt(max(0, 1 - ca * ca))
        self._aim(u, l, E)
        self._aim(l, h, S + d * dist)
        r3 = inv.to_3x3()
        if fingers:
            f = (r3 @ Vector(fingers)).normalized()
            hd = P[h].head.copy()
            cur = (P[f"middle_01_{side}"].head - hd).normalized()
            self._aim(h, f"middle_01_{side}", hd + cur.lerp(f, k).normalized())
        if palm:
            n = (r3 @ Vector(palm)).normalized()
            hd = P[h].head.copy()
            ax = (P[f"middle_01_{side}"].head - hd).normalized()
            across = P[f"index_01_{side}"].head - P[f"pinky_01_{side}"].head
            cur = ax.cross(across) * (-1 if side == "r" else 1)
            cur = (cur - ax * cur.dot(ax)).normalized()
            n = (n - ax * n.dot(ax)).normalized()
            ang = math.atan2(cur.cross(n).dot(ax), cur.dot(n)) * k
            pb = P[h]
            pb.matrix = Matrix.Translation(hd) @ Matrix.Rotation(ang, 4, ax) @ Matrix.Translation(-hd) @ pb.matrix
            bpy.context.view_layer.update()

    def open_hand(self, side, k=1.0):
        """Straighten the fingers towards the rest pose."""
        for pb in self.arm.pose.bones:
            if pb.name.endswith("_" + side) and pb.name.split("_")[0] in ("index", "middle", "ring", "pinky", "thumb"):
                pb.rotation_quaternion = pb.rotation_quaternion.slerp(Quaternion(), k)
        bpy.context.view_layer.update()

    def fist(self, side, deg=55):
        for f in ("index", "middle", "ring", "pinky"):
            for j in ("01", "02", "03"):
                pb = self.arm.pose.bones.get(f"{f}_{j}_{side}")
                if pb:
                    self.curl(pb, side, deg)

    def curl(self, pb, side, deg):
        P = self.arm.pose.bones
        across = (P[f"index_01_{side}"].head - P[f"pinky_01_{side}"].head).normalized()
        h = pb.head.copy()
        R = Matrix.Rotation(math.radians(deg) * (-1 if side == "r" else 1), 4, across)
        pb.matrix = Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()


FPS_CLIP = 24.0  # the clips were imported at the scene rate


# ------------------------------------------------------------------ weather and fire
class Snow:
    """A box of flakes that follows the camera and wraps, so it is never empty and never pops."""

    def __init__(self, n=900, box=(14, 14, 8), size=0.016, seed=1, strength=0.6):
        self.r = random.Random(seed)
        self.box = box
        self.p = [(self.r.random() * box[0], self.r.random() * box[1], self.r.random() * box[2],
                   self.r.uniform(0.6, 1.5), self.r.uniform(0, 6.28)) for _ in range(n)]
        self.size = size
        m = mat("Snowflake", (1, 1, 1), 0.9, emit=(0.8, 0.9, 1.0), strength=strength)
        self.me = bpy.data.meshes.new("Snow")
        self.me.materials.append(m)
        faces = []
        for i in range(n):
            b = i * 6
            faces += [(b, b + 2, b + 4), (b + 2, b + 1, b + 4), (b + 1, b + 3, b + 4), (b + 3, b, b + 4),
                      (b + 2, b, b + 5), (b + 1, b + 2, b + 5), (b + 3, b + 1, b + 5), (b, b + 3, b + 5)]
        self.me.from_pydata([(0, 0, 0)] * (n * 6), [], faces)
        self.o = bpy.data.objects.new("Snow", self.me)
        self.o.visible_shadow = False
        bpy.context.scene.collection.objects.link(self.o)

    def update(self, t, center, wind=(0.3, 0.0, -0.8), streak=0.0, keep=None):
        """keep(x, y, z) -> False drops a flake (no snow inside the cave)."""
        bx, by, bz = self.box
        cx, cy, cz = center[0] - bx / 2, center[1] - by / 2, center[2] - bz / 2
        w = Vector(wind)
        s = w * streak
        co = []
        for (x, y, z, v, ph) in self.p:
            x = (x + w.x * v * t + 0.18 * math.sin(t * 1.3 + ph) - cx) % bx + cx
            y = (y + w.y * v * t + 0.18 * math.cos(t * 1.1 + ph) - cy) % by + cy
            z = (z + w.z * v * t - cz) % bz + cz
            r = self.size * v
            if (keep and not keep(x, y, z)) or (Vector((x, y, z)) - Vector(CAM_POS)).length < 0.7:
                r = 0.0
            e = s * v if r else Vector()
            co += [x - r, y, z, x + r, y, z, x, y - r, z, x, y + r, z, x + e.x, y + e.y, z + r + e.z, x - e.x, y - e.y, z - r - e.z]
        self.me.vertices.foreach_set("co", co)
        self.me.update()


CAM_POS = [0.0, 0.0, 0.0]


class Fire:
    """Layered flame tongues plus a flickering light."""

    def __init__(self, name, size=0.5, tongues=9, seed=2, power=120, light=True):
        self.r = random.Random(seed)
        self.size, self.power = size, power
        self.o = []
        cols = (((1.0, 0.20, 0.0), 1.5), ((1.0, 0.36, 0.0), 2.6), ((1.0, 0.62, 0.06), 5.0))
        self.mats = [self._flame(f"{name}_{i}", c, s) for i, (c, s) in enumerate(cols)]
        for i in range(tongues):
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=20, radius=1.0)
            for v in bm.verts:
                h = (v.co.z + 1) / 2
                w = math.sin(math.pi * min(1, h * 0.92 + 0.08)) ** 0.8 * (1 - h * 0.75)
                n = Vector((v.co.x, v.co.y, 0))
                n = n.normalized() if n.length > 1e-4 else n
                v.co = Vector((n.x * w, n.y * w, h))
            o = obj(f"{name}_t{i}", bm, self.mats[min(2, i * 3 // tongues)], True)
            o.visible_shadow = False
            a, d = self.r.uniform(0, 6.28), self.r.uniform(0.2, 1.0) * (1 - i / tongues)
            self.o.append((o, math.cos(a) * d * 0.42, math.sin(a) * d * 0.42, self.r.uniform(0, 9), 1 - i / tongues * 0.55))
        sm = mat(f"{name}_spark", (0, 0, 0), 1.0, emit=(1.0, 0.45, 0.08), strength=9)
        self.sparks = []
        for i in range(int(26 * size)):
            bm = bmesh.new()
            bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.008)
            o = obj(f"{name}_s{i}", bm, sm)
            o.visible_shadow = False
            self.sparks.append((o, self.r.uniform(0, 5), self.r.uniform(.5, 1.1), self.r.uniform(0, 6.28)))
        ld = bpy.data.lights.new(name, "POINT")
        ld.color, ld.shadow_soft_size = (1.0, 0.5, 0.18), 0.18 * size / 0.5
        self.light = bpy.data.objects.new(name, ld)
        bpy.context.scene.collection.objects.link(self.light)

    @staticmethod
    def _flame(name, color, strength):
        """Glowing gas: thin at the outline and the tip, so the tongues melt into each other."""
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        N, L = nt.nodes.new, nt.links.new
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        nt.nodes.remove(nt.nodes["Principled BSDF"])
        em, tr, ms, lw, tc, sep = (N(k) for k in ("ShaderNodeEmission", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader", "ShaderNodeLayerWeight",
                                                  "ShaderNodeTexCoord", "ShaderNodeSeparateXYZ"))
        em.inputs[0].default_value, em.inputs[1].default_value = (*color, 1), strength
        inv, tip, mul = N("ShaderNodeMath"), N("ShaderNodeMapRange"), N("ShaderNodeMath")
        inv.operation, mul.operation = "SUBTRACT", "MULTIPLY"
        inv.inputs[0].default_value = 1.0
        lw.inputs[0].default_value = 0.5
        L(lw.outputs["Facing"], inv.inputs[1])
        L(tc.outputs["Object"], sep.inputs[0])
        L(sep.outputs["Z"], tip.inputs[0])
        tip.inputs[1].default_value, tip.inputs[2].default_value = 0.25, 1.0
        tip.inputs[3].default_value, tip.inputs[4].default_value = 0.95, 0.15
        L(inv.outputs[0], mul.inputs[0])
        L(tip.outputs[0], mul.inputs[1])
        L(mul.outputs[0], ms.inputs[0])
        L(tr.outputs[0], ms.inputs[1])
        L(em.outputs[0], ms.inputs[2])
        L(ms.outputs[0], out.inputs["Surface"])
        m["film_nofog"] = True
        return m

    def update(self, t, pos, amount=1.0, wind=(0, 0)):
        pos = Vector(pos)
        fl = 0.85 + 0.15 * math.sin(t * 11) * math.sin(t * 7.3 + 1) + 0.08 * math.sin(t * 23)
        self.light.data.energy = self.power * amount * fl
        self.light.location = pos + Vector((wind[0] * 0.3, wind[1] * 0.3, self.size * 0.9))
        self.light.hide_render = amount < 0.01
        for o, ph, v, a in self.sparks:
            k = ((t * v + ph) % 1.6) / 1.6
            o.hide_render = amount < 0.3 or k > 0.92
            h = self.size * (0.6 + 4.2 * k)
            o.location = pos + Vector((math.cos(a) * self.size * .3 + 0.10 * math.sin(t * 3 + a) * k + wind[0] * h, math.sin(a) * self.size * .3 + wind[1] * h, h))
            o.scale = (1.15 - k,) * 3
        for o, x, y, ph, s in self.o:
            o.hide_render = amount < 0.02
            w = self.size
            h = w * 1.75 * s * (0.75 + 0.35 * math.sin(t * 9 + ph) * math.sin(t * 5.1 + ph * 2)) * amount
            rad = w * 0.27 * s * (0.9 + 0.1 * math.sin(t * 13 + ph)) * (0.4 + 0.6 * amount)
            sx, sy = wind[0] + 0.12 * math.sin(t * 6 + ph), wind[1] + 0.12 * math.cos(t * 5 + ph)
            m = Matrix(((rad, 0, sx * h, pos.x + x * w), (0, rad, sy * h, pos.y + y * w), (0, 0, h, pos.z), (0, 0, 0, 1)))
            o.matrix_world = m


class Burst:
    """A puff of snow and ice bits thrown from a place at time t0."""

    def __init__(self, name, n, at, t0, material, speed=3.5, up=3.0, size=0.05, seed=5, spread=0.8):
        r = random.Random(seed)
        self.t0, self.at = t0, Vector(at)
        self.b = []
        for i in range(n):
            a = r.uniform(0, 6.28)
            self.b.append((Vector((math.cos(a) * r.uniform(.2, 1) * speed, math.sin(a) * r.uniform(.2, 1) * speed, r.uniform(.2, 1) * up)),
                           Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * spread, r.uniform(.4, 1.3) * size, r.uniform(-6, 6)))
        me = bpy.data.meshes.new(name)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(material)
        self.o = []
        for i in range(n):
            o = bpy.data.objects.new(f"{name}{i}", me)
            bpy.context.scene.collection.objects.link(o)
            self.o.append(o)

    def update(self, t):
        d = t - self.t0
        for o, (v, p, s, w) in zip(self.o, self.b):
            on = d > 0
            o.hide_render = not on
            if on:
                drag = (1 - math.exp(-1.6 * d)) / 1.6
                q = self.at + p + v * drag + Vector((0, 0, -4.2 * d * d * 0.5))
                q.z = max(q.z, 0.02 + s * 0.3)
                o.location, o.scale = q, (s, s, s)
                o.rotation_euler = (w * d, w * d * .7, 0) if q.z > 0.1 else o.rotation_euler


# ------------------------------------------------------------------ camera, lights, render
def light(kind, loc, energy, color, size=1.0, target=None, spot=None):
    d = bpy.data.lights.new("L", kind)
    d.energy, d.color = energy, color
    if kind == "AREA":
        d.size = size
    elif kind == "SUN":
        d.angle = size
    else:
        d.shadow_soft_size = size
    if spot:
        d.spot_size, d.spot_blend = math.radians(spot), 0.6
    o = bpy.data.objects.new("L", d)
    o.location = loc
    if target is not None:
        o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    return o


def argv():
    """The script's own arguments: all of them under python, only those after -- under blender -b -P script.py."""
    return sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [] if bpy.app.binary_path else sys.argv[1:]


def pick_device():
    """YOM_GPU=1 renders on the graphics card (OptiX if it can, else CUDA, HIP); the default is the CPU."""
    if not os.environ.get("YOM_GPU"):
        return "CPU"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "HIP"):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        prefs.get_devices()
        cards = [d for d in prefs.devices if d.type == kind]
        for d in prefs.devices:
            d.use = d in cards
        if cards:
            print("GPU:", kind, [d.name for d in cards], flush=True)
            return "GPU"
    print("GPU: none found, using the CPU", flush=True)
    return "CPU"


def setup(res=(1280, 720), samples=24):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.render.fps = FPS
    s.render.resolution_x, s.render.resolution_y = res
    c = s.cycles
    c.device, c.samples = pick_device(), samples
    c.use_adaptive_sampling, c.adaptive_threshold = True, 0.05
    c.use_denoising, c.denoiser = True, "OPENIMAGEDENOISE"
    if c.device == "GPU" and hasattr(c, "denoising_use_gpu"):
        c.denoising_use_gpu = True
    c.max_bounces, c.diffuse_bounces, c.glossy_bounces = 2, 1, 1
    c.transparent_max_bounces, c.transmission_bounces = 32, 1
    c.caustics_reflective = c.caustics_refractive = False
    c.sample_clamp_indirect = 3.0
    s.render.use_persistent_data = True
    s.view_settings.view_transform = "AgX"
    s.view_settings.look = "AgX - Medium High Contrast"
    s.render.image_settings.file_format = "JPEG"
    s.render.image_settings.quality = 95
    cd = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cd)
    s.collection.objects.link(cam)
    s.camera = cam
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    s.world = w
    return cam


def rest_viewport():
    """Only skeletons, lights and the camera stay live between renders. Posing updates the scene dozens of times a
    frame, and skinning every character each time cost more than the render itself. The render still sees all."""
    for o in bpy.data.objects:
        o.hide_viewport = o.type == "MESH"


def sky(color, strength=1.0):
    b = bpy.context.scene.world.node_tree.nodes["Background"]
    b.inputs[0].default_value = (*color, 1)
    b.inputs[1].default_value = strength


def aim(cam, pos, at, lens=35, focus=None, fstop=2.8, shake=0.0, t=0.0, roll=0.0):
    p = Vector(pos)
    a = Vector(at)
    if shake:
        a += Vector((math.sin(t * 31), math.sin(t * 27 + 1), math.sin(t * 37 + 2))) * shake
    # a slow hand-held drift, so no shot is dead still
    a += Vector((math.sin(t * .7), math.cos(t * .53), math.sin(t * .61 + 1))) * 0.012
    cam.location = p
    q = (a - p).to_track_quat("-Z", "Y")
    cam.rotation_euler = (q @ Quaternion((0, 0, 1), math.radians(roll))).to_euler()
    cam.data.lens = lens
    CAM_POS[:] = p
    cam.data.dof.use_dof = focus is not None
    if focus is not None:
        cam.data.dof.focus_distance = (Vector(focus) - p).length
        cam.data.dof.aperture_fstop = fstop


# ------------------------------------------------------------------ close-up wardrobe
# The game models are built for a high camera. For close-ups the cutscenes round the clothes off, swap the
# simple beanies and collars for fuller ones, and give the eyes and brows a little movement.
def _box_of(o):
    v = [x.co for x in o.data.vertices]
    lo = Vector([min(c[i] for c in v) for i in range(3)])
    hi = Vector([max(c[i] for c in v) for i in range(3)])
    return (lo + hi) / 2, hi - lo


def _knit(name, color, bands=70.0):
    m = mat(name, color, 0.95)
    nt = m.node_tree
    tc, wv, bp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeTexWave"), nt.nodes.new("ShaderNodeBump")
    wv.inputs["Scale"].default_value = bands / 20
    wv.inputs["Distortion"].default_value = 0.6
    nt.links.new(tc.outputs["UV"], wv.inputs["Vector"])
    nt.links.new(wv.outputs[0], bp.inputs["Height"])
    bp.inputs["Strength"].default_value = 0.6
    bp.inputs["Distance"].default_value = 0.01
    nt.links.new(bp.outputs[0], nt.nodes["Principled BSDF"].inputs["Normal"])
    return m


def _lathe(name, prof, material, sx=1.0, sy=1.0, segs=48, lump=0.0, seed=0, rib=0.0):
    """Turn a profile of (radius, z) round the z axis, with an optional lumpy, folded surface and knit ribs."""
    bm = bmesh.new()
    rings = []
    for (r, z) in prof:
        ring = []
        for k in range(segs):
            a = k / segs * math.tau
            n = 1 + lump * noise.noise(Vector((math.cos(a) * 1.6 + seed, math.sin(a) * 1.6, z * 14))) + rib * (1 if k % 2 else -1)
            ring.append(bm.verts.new((math.cos(a) * r * sx * n, math.sin(a) * r * sy * n, z + lump * 0.05 * math.sin(a * 2 + seed))))
        rings.append(ring)
    for u, w in zip(rings, rings[1:]):
        for k in range(segs):
            bm.faces.new((u[k], u[(k + 1) % segs], w[(k + 1) % segs], w[k]))
    if prof[-1][0] < 0.02:
        bm.faces.new(rings[-1])
    return obj(name, bm, material, True)


def _ring_prof(r, z, thick, tall, n=12):
    return [(r + math.cos(i / n * math.tau) * thick, z + math.sin(i / n * math.tau) * tall) for i in range(n + 1)]


def carry(actor, o, bone):
    """Hang a prop, built in the actor's rest pose, on one bone."""
    if not hasattr(actor, "props"):
        actor.props = []
    actor.props.append((o, bone, actor.arm.data.bones[bone].matrix_local.inverted()))
    actor.objs.append(o)


def sync(actor):
    for o, bone, inv in getattr(actor, "props", ()):
        o.matrix_world = actor.arm.matrix_world @ actor.arm.pose.bones[bone].matrix @ inv
    if getattr(actor, "skirt", None):
        actor.skirt.update()


def find(actor, prefix):
    return [o for o in actor.meshes if o.name.startswith(prefix)]


def drop(actor, prefix):
    for o in find(actor, prefix):
        actor.meshes.remove(o)
        actor.objs.remove(o)
        bpy.data.objects.remove(o)


def round_off(o, puff=0.0, rows=16.0, thick=0.012, calm=3):
    """More polygons, soft edges and (puff) the quilted rows of a down jacket."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    for _ in range(calm):  # calm the torn hem and collar edges
        edge = [v for v in bm.verts if v.is_boundary]
        new = {v: sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary), Vector()) / max(1, sum(e.is_boundary for e in v.link_edges)) for v in edge}
        for v, c in new.items():
            v.co = v.co.lerp(c, 0.6)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=1, use_grid_fill=True)
    bm.normal_update()
    if puff:
        for v in bm.verts:
            v.co += v.normal * puff * (math.sin(v.co.z * rows * math.pi) ** 2 - 0.05)
    bm.to_mesh(o.data)
    bm.free()
    o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
    if o.data.has_custom_normals:
        with bpy.context.temp_override(object=o, active_object=o, selected_editable_objects=[o]):
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
    so = o.modifiers.new("Thick", "SOLIDIFY")
    so.thickness, so.offset = thick, 1.0


def beanie(actor, prefix, color, fold, pom):
    b = find(actor, prefix + "_BeanieFold")[0]
    c, d = _box_of(b)
    m1, m2 = _knit(prefix + "Knit", color), _knit(prefix + "Fold", fold)
    rx, ry, z0 = d.x * 0.47, d.y * 0.45, c.z - 0.012
    h = 0.135
    dome = [(math.cos(i / 12 * math.pi / 2) ** 0.8, z0 + math.sin(i / 12 * math.pi / 2) * h) for i in range(12)] + [(0.01, z0 + h)]
    o1 = _lathe(prefix + "Dome", [(r, z) for r, z in dome], m1, rx, ry, 72, rib=0.008)
    o2 = _lathe(prefix + "Brim", [(1.0 + 0.09 * math.cos(i / 12 * math.tau), z0 + 0.03 * math.sin(i / 12 * math.tau)) for i in range(13)], m2, rx, ry, 72, rib=0.012)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=0.042)
    for v in bm.verts:
        v.co *= 1 + 0.22 * noise.noise(v.co * 90)
    o3 = obj(prefix + "Pom", bm, mat(prefix + "Pom", pom, 1.0), True, (0, 0, 0))
    o3.data.transform(Matrix.Translation((0, 0, z0 + h + 0.022)))
    for o in (o1, o2, o3):
        o.data.transform(Matrix.Translation((c.x, c.y, 0)))
        if o is not o2:
            o.data.transform(Matrix.Translation((0, 0.004, 0)))
        carry(actor, o, "Head")
    drop(actor, prefix + "_Beanie")


def neck_wrap(actor, name, material, r, z, thick, tall, bone="neck_01", lump=0.12, seed=3, y=0.0, sx=1.0, sy=0.92):
    o = _lathe(name, _ring_prof(r, 0, thick, tall), material, sx, sy, 56, lump, seed)
    n = actor.arm.data.bones["neck_01"].matrix_local.translation
    o.data.transform(Matrix.Translation((n.x, n.y + y, n.z + z)))
    carry(actor, o, bone)
    return o


class Skirt:
    """The kurta below the waist as one cloth: it hangs from the hips and is pushed out by the legs, so there
    are no seams or holes when she walks, runs or turns."""
    SEGS, ROWS = 72, 26

    def __init__(self, actor, top, cloth, trim, z0=0.80, z1=0.37, hem=(0.215, 0.185)):
        self.a, self.z0, self.z1 = actor, z0, z1
        B = actor.arm.data.bones
        self.inv = {b: B[b].matrix_local.inverted() for b in ("pelvis", "spine_01")}
        self.dirs = [(math.cos(k / self.SEGS * math.tau), math.sin(k / self.SEGS * math.tau)) for k in range(self.SEGS)]
        pts = [v.co for v in top.data.vertices if abs(v.co.x) < 0.22]
        cy = sum(p.y for p in pts if p.z < z0) / max(1, sum(p.z < z0 for p in pts))
        self.cy = cy
        self.zs = [mix(z0, z1, i / (self.ROWS - 1)) for i in range(self.ROWS)]
        self.base = []
        zlow = min(p.z for p in pts) + 0.03
        for z in self.zs:
            near = [p for p in pts if abs(p.z - max(z, zlow)) < 0.022]
            row = [max(p.x * c + (p.y - cy) * s for p in near) for c, s in self.dirs]
            k = 0.0 if z > zlow else (zlow - z) / (zlow - z1)
            off = 0.014 * smooth(0, 0.07, z0 - z) - 0.002
            self.base.append([mix(b + off, max(b + off, math.hypot(hem[0] * c, hem[1] * s)), k ** 0.8) for b, (c, s) in zip(row, self.dirs)])
        faces, mats = [], []
        for i in range(self.ROWS - 1):
            for k in range(self.SEGS):
                n = (k + 1) % self.SEGS
                faces.append((i * self.SEGS + k, (i + 1) * self.SEGS + k, (i + 1) * self.SEGS + n, i * self.SEGS + n))
                mats.append(1 if i >= self.ROWS - 3 else 0)
        me = bpy.data.meshes.new(actor.name + "Skirt")
        me.from_pydata([(0, 0, 0)] * (self.ROWS * self.SEGS), [], faces)
        me.materials.append(cloth)
        me.materials.append(trim)
        me.polygons.foreach_set("material_index", mats)
        me.polygons.foreach_set("use_smooth", [True] * len(faces))
        self.o = bpy.data.objects.new(actor.name + "Skirt", me)
        bpy.context.scene.collection.objects.link(self.o)
        actor.objs.append(self.o)

    def update(self):
        P = self.a.arm.pose.bones
        hip, spine = P["pelvis"].matrix @ self.inv["pelvis"], P["spine_01"].matrix @ self.inv["spine_01"]
        back = hip.inverted()
        legs = []
        for sd in ("l", "r"):
            j = [back @ P[f"{b}_{sd}"].head for b in ("thigh", "calf", "foot")]
            for a, b, ra, rb in ((j[0], j[1], 0.095, 0.086), (j[1], j[2], 0.086, 0.060)):
                legs += [(a.lerp(b, i / 9), mix(ra, rb, i / 9)) for i in range(10)]
        R = []
        for i, z in enumerate(self.zs):
            row = list(self.base[i])
            if z < 0.77:
                for p, rad in legs:
                    w = 1 - smooth(0.02, 0.09, abs(p.z - z))
                    if w > 0:
                        for k, (c, s) in enumerate(self.dirs):
                            need = p.x * c + (p.y - self.cy) * s + rad + 0.012
                            if need > row[k]:
                                row[k] = mix(row[k], need, w)
            if i and z < 0.72:      # below a raised knee the cloth hangs, it does not curl back in
                row = [max(a, b - 0.004) for a, b in zip(row, R[i - 1])]
            R.append(row)
        floor = [list(row) for row in R]
        for _ in range(3):      # cloth has no sharp dents: even out along and round, but keep the waist
            R = [R[0]] + [[(R[i - 1][k] + R[i][k] * 2 + R[min(i + 1, self.ROWS - 1)][k] + R[i][k - 1] + R[i][(k + 1) % self.SEGS]) / 6 for k in range(self.SEGS)] for i in range(1, self.ROWS)]
            R = [[max(a, b - 0.006) for a, b in zip(u, v)] for u, v in zip(R, floor)]
        co = []
        for i, z in enumerate(self.zs):
            q = i / (self.ROWS - 1)
            w = smooth(0.70, self.z0, z)
            for k, (c, s) in enumerate(self.dirs):
                f = 1 + 0.045 * q * q * math.sin(k / self.SEGS * math.tau * 9 + 0.8 * math.sin(q * 3))
                v = Vector((c * R[i][k] * f, self.cy + s * R[i][k] * f, z))
                co += list((hip @ v).lerp(spine @ v, w))
        self.o.data.vertices.foreach_set("co", co)
        self.o.data.update()
        self.o.matrix_world = self.a.arm.matrix_world


class Face:
    """Brows that worry, eyes that look and blink. The game faces have no other moving parts."""

    def __init__(self, actor, skin):
        self.a = actor
        self.brow = find(actor, "Eyebrows")[0]
        self.eyes = find(actor, "Eyes")[0]
        self.b0 = [v.co.copy() for v in self.brow.data.vertices]
        self.e0 = [v.co.copy() for v in self.eyes.data.vertices]
        head = max((o for o in actor.meshes if o.name.lower().startswith("superhero") or "Superhero" in o.data.materials[0].name), key=lambda o: len(o.data.vertices))
        mz = sum(p.z for p in self.e0) / len(self.e0) - 0.083     # the line of the lips
        self.skin, self.h0 = head.data, [v.co.copy() for v in head.data.vertices]
        self.smiled = 0.0
        self.lip = []       # (vertex, side, pull towards the corner of the mouth)
        for i, p in enumerate(self.h0):
            w = math.exp(-((abs(p.x) - 0.027) / 0.013) ** 2 - ((p.z - mz) / 0.016) ** 2)
            if w > 0.02 and p.y < -0.05:
                self.lip.append((i, 1 if p.x > 0 else -1, w))
        self.c = {}
        for s in (1, -1):
            pts = [p for p in self.e0 if p.x * s > 0]
            lo = Vector([min(p[i] for p in pts) for i in range(3)])
            hi = Vector([max(p[i] for p in pts) for i in range(3)])
            self.c[s] = ((lo + hi) / 2, (hi - lo).length / math.sqrt(3) / 2)
        self.lids = []
        m = mat(actor.name + "Lid", skin, 0.6)
        for s in (1, -1):
            c, r = self.c[s]
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=r * 1.035, matrix=Matrix.Translation(c))
            o = obj(actor.name + "Lid", bm, m, True)
            carry(actor, o, "Head")
            self.lids.append(o)

    def set(self, t, worry=0.0, look=(0.0, 0.0), seed=0.0, shut=False, anger=0.0, smile=0.0):
        """look: degrees to the actor's left and up."""
        if smile != self.smiled:
            for i, s, w in self.lip:
                self.skin.vertices[i].co = self.h0[i] + Vector((s * 0.004, 0.002, 0.0085)) * w * smile
            self.skin.update()
            self.smiled = smile
        co = []
        for p in self.b0:
            inner = max(0.0, 1 - abs(p.x) / 0.055)
            co += [p.x, p.y, p.z + worry * (0.011 * inner - 0.003) - anger * 0.007 * inner]
        self.brow.data.vertices.foreach_set("co", co)
        self.brow.data.update()
        co = []
        R = Matrix.Rotation(math.radians(look[0]), 3, "Z") @ Matrix.Rotation(math.radians(-look[1]), 3, "X")
        for p in self.e0:
            c, _ = self.c[1 if p.x > 0 else -1]
            co += list(c + R @ (p - c))
        self.eyes.data.vertices.foreach_set("co", co)
        self.eyes.data.update()
        blink = shut or ((t + seed) % 3.1) < 0.12
        for o in self.lids:
            o.hide_render = not blink


def one_material(o):
    """The small trim patches of the game jacket read as holes up close: paint them like the rest."""
    for i in range(1, len(o.data.materials)):
        o.data.materials[i] = o.data.materials[0]


def sky_wall(name, low, mid, high, z0, z1, strength=1.0):
    """A glowing backdrop material that runs from the horizon colour up to the high sky."""
    m = mat(name, (0, 0, 0), 1.0, emit=low, strength=strength)
    nt = m.node_tree
    geo, sep, mr, ramp = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeSeparateXYZ", "ShaderNodeMapRange", "ShaderNodeValToRGB"))
    mr.inputs[1].default_value, mr.inputs[2].default_value = z0, z1
    e = ramp.color_ramp.elements
    e[0].color, e[1].color = (*low, 1), (*high, 1)
    e.new(0.38).color = (*mid, 1)
    nt.links.new(geo.outputs["Position"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs[0])
    nt.links.new(mr.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], nt.nodes["Principled BSDF"].inputs["Emission Color"])
    m["film_nofog"] = True
    return m


def cheap_light():
    """Glowing things are lit by real lights already, and ice casts no shadow: a third of the render time."""
    for m in bpy.data.materials:
        m.cycles.emission_sampling = "NONE"
    for o in bpy.data.objects:
        if o.type == "MESH" and any(m and m.name.startswith(("Ice", "Snowflake", "Star", "Bulb")) for m in o.data.materials):
            o.visible_shadow = False


def dress(ana, ash, man):
    """The Manali film wardrobe."""
    one_material(find(ana, "Ana_Puffer")[0])
    one_material(find(ash, "Ash_Jacket")[0])
    red = _knit("ScarfKnit", (0.62, 0.03, 0.05), 90)
    drop(ana, "Ana_Scarf")
    round_off(find(ana, "Ana_Puffer")[0], 0.016, 17)
    round_off(find(ana, "Ana_Jeans")[0], 0, thick=0.004)
    beanie(ana, "Ana", (0.60, 0.05, 0.08), (0.42, 0.03, 0.06), (0.92, 0.88, 0.82))
    neck_wrap(ana, "AnaScarf1", red, 0.098, -0.004, 0.038, 0.034, "spine_03", 0.10, 3, -0.018, 1.04, 1.0)
    neck_wrap(ana, "AnaScarf2", red, 0.092, 0.034, 0.032, 0.028, "neck_01", 0.12, 8, -0.014, 1.05, 1.0)
    n = ana.arm.data.bones["neck_01"].matrix_local.translation
    for i, (x, l, a) in enumerate(((0.035, 0.27, 0.10), (0.085, 0.21, 0.22))):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=7, use_grid_fill=True)
        for v in bm.verts:
            k = 0.5 - v.co.z
            v.co = Vector((v.co.x * (0.062 + 0.012 * k) + x + a * k * l, v.co.y * 0.022 - 0.128 - 0.028 * math.sin(k * 2.6) + 0.006 * math.sin(k * 9 + i),
                           -k * l - 0.01))
        o = obj(f"AnaTail{i}", bm, red, True)
        o.data.transform(Matrix.Translation(n))
        carry(ana, o, "spine_03")
    for p in ("Ash_Jacket",):
        round_off(find(ash, p)[0], 0.018, 15)
    round_off(find(ash, "Ash_Chinos")[0], 0, thick=0.004)
    drop(ash, "Ash_Collar")
    beanie(ash, "Ash", (0.16, 0.30, 0.52), (0.10, 0.20, 0.38), (0.85, 0.87, 0.9))
    jm = mat("AshCollar", (0.72, 0.27, 0.07), 0.75)
    neck_wrap(ash, "AshCollar1", jm, 0.118, -0.02, 0.036, 0.036, "spine_03", 0.05, 4, -0.010, 1.16, 1.05)
    neck_wrap(ash, "AshCollar2", jm, 0.100, 0.026, 0.026, 0.028, "neck_01", 0.05, 6, -0.006, 1.08, 1.0)
    drop(ash, "Ash_Tee")
    for who, col in ((ana, (0.42, 0.03, 0.06)), (ash, (0.10, 0.20, 0.38))):  # knit cuffs close the wide sleeves
        cm = _knit(who.name + "Cuff", col)
        for sd in ("l", "r"):
            b = who.arm.data.bones[f"lowerarm_{sd}"].matrix_local.translation
            h = who.arm.data.bones[f"hand_{sd}"].matrix_local.translation
            o = _lathe(who.name + "Cuff" + sd, [(0.044, -0.05), (0.047, -0.03), (0.046, 0.0), (0.036, 0.012), (0.026, 0.006)], cm, 1, 1, 32, rib=0.02)
            q = (h - b).to_track_quat("Z", "Y")
            o.data.transform(Matrix.Translation(h - (h - b).normalized() * 0.012) @ q.to_matrix().to_4x4())
            carry(who, o, f"lowerarm_{sd}")
    v = find(man, "Villain_Visor")
    c, d = _box_of([o for o in v if not o.name.startswith("Villain_VisorCrack")][0])
    drop(man, "Villain_Visor")
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=1.0)
    bmesh.ops.delete(bm, geom=[x for x in bm.verts if x.co.y > -0.12 or abs(x.co.z) > 0.93], context="VERTS")
    for x in bm.verts:
        x.co = Vector((x.co.x * d.x * 0.50 + c.x, x.co.y * d.y * 1.18 + c.y + d.y * 0.62, x.co.z * d.z * 0.56 + c.z))
    vm = mat("VisorFilm", (0.01, 0.03, 0.02), 0.12, 0.3, emit=(0.1, 1.0, 0.35), strength=1.0)
    nt = vm.node_tree  # dark glass with glowing cracks
    geo, vor, ramp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeTexVoronoi"), nt.nodes.new("ShaderNodeValToRGB")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 11
    ramp.color_ramp.elements[0].color = (6, 6, 6, 1)
    ramp.color_ramp.elements[1].color = (0.10, 0.10, 0.10, 1)
    ramp.color_ramp.elements[1].position = 0.035
    nt.links.new(geo.outputs["Object"], vor.inputs["Vector"])
    nt.links.new(vor.outputs["Distance"], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], nt.nodes["Principled BSDF"].inputs["Emission Strength"])
    carry(man, obj("VisorFilm", bm, vm, True), "Head")
    round_off(find(man, "Villain_Top")[0], 0, thick=0.006)
    for who, name in ((ana, "Ana_Jeans"), (ash, "Ash_Chinos")):  # keep the waist inside the jacket
        me = find(who, name)[0].data
        top = max(v.co.z for v in me.vertices)
        nrm = [v.normal.copy() for v in me.vertices]
        for v, n in zip(me.vertices, nrm):
            v.co -= n * 0.022 * smooth(top - 0.24, top - 0.14, v.co.z)
    for m in bpy.data.materials:  # winter boots: the tan shoes read as bare feet up close
        if m.name.startswith(("MI_Ana_Shoes", "MI_Ash_Shoes")):
            b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            for l in list(b.inputs["Base Color"].links):
                m.node_tree.links.remove(l)
            b.inputs["Base Color"].default_value = (0.075, 0.035, 0.02, 1)
    ana.face = Face(ana, (0.36, 0.17, 0.09))
    ash.face = Face(ash, (0.42, 0.21, 0.11))


def dress_cubbon(ana, ash, seated=False, open_jacket=False):
    """The Cubbon Park film wardrobe: white kurta and red scarf, denim jacket. seated drops the wide kurta
    skirt, which is a stiff ring that stands up when she sits. open_jacket: his white tee shows down the front,
    for full-length shots; otherwise the jacket is buttoned."""
    red = _knit("ScarfKnit", (0.62, 0.03, 0.05), 90)
    drop(ana, "Ana_Scarf")
    for p in ("Ana_KurtaBack", "Ana_KurtaFront", "Ana_KurtaHem", "Ana_KurtaSkirt"):
        drop(ana, p)
    if not seated:
        top = find(ana, "Ana_Kurta")[0]
        ana.skirt = Skirt(ana, top, mat("KurtaCotton", (0.80, 0.77, 0.72), 0.9), mat("KurtaGold", (0.72, 0.50, 0.18), 0.6))
    round_off(find(ana, "Ana_Kurta")[0], 0, thick=0.006)
    neck_wrap(ana, "AnaScarf1", red, 0.092, 0.000, 0.030, 0.027, "spine_03", 0.10, 3, -0.018, 1.06, 1.0)
    neck_wrap(ana, "AnaScarf2", red, 0.080, 0.032, 0.026, 0.023, "neck_01", 0.12, 8, -0.014, 1.03, 1.0)
    n = ana.arm.data.bones["neck_01"].matrix_local.translation
    for i, (x, l, a) in enumerate(((0.030, 0.25, 0.08), (0.072, 0.19, 0.18))):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=7, use_grid_fill=True)
        for v in bm.verts:
            k = 0.5 - v.co.z
            v.co = Vector((v.co.x * (0.052 + 0.010 * k) + x + a * k * l, v.co.y * 0.016 - 0.112 - 0.062 * math.sin(k * 2.2) + 0.004 * math.sin(k * 9 + i), -k * l - 0.01))
        o = obj(f"AnaTail{i}", bm, red, True)
        o.data.transform(Matrix.Translation(n))
        carry(ana, o, "spine_03")
    if open_jacket:
        me = find(ash, "Ash_Jacket")[0].data
        mid = sum(v.co.y for v in me.vertices) / len(me.vertices)
        bm = bmesh.new()
        bm.from_mesh(me)
        gone = [f for f in bm.faces if abs(f.calc_center_median().x) < 0.058 and f.calc_center_median().y < mid - 0.02 and f.normal.y < -0.2]
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        bm.to_mesh(me)
        bm.free()
    round_off(find(ash, "Ash_Jacket")[0], 0, thick=0.012, calm=26)
    tee = find(ash, "Ash_Tee")[0].data      # tuck the shirt inside the trousers
    nrm = [v.normal.copy() for v in tee.vertices]
    for v, n in zip(tee.vertices, nrm):
        v.co -= n * 0.016 * (1 - smooth(0.750, 0.785, v.co.z))
    round_off(find(ash, "Ash_Tee")[0], 0, thick=0.002)
    drop(ash, "Ash_Collar")
    if not open_jacket:
        tee = find(ash, "Ash_Tee")[0]           # the game jacket has a hole, not an opening: close it and button it up
        tee.data.materials[0] = find(ash, "Ash_Jacket")[0].data.materials[0]
        brass = mat("Button", (0.75, 0.52, 0.22), 0.3, 1.0)
        sp = ash.arm.data.bones["spine_02"].matrix_local.translation
        front = [v.co for v in tee.data.vertices if abs(v.co.x) < 0.03]
        for k in range(4):
            z = sp.z - 0.07 + k * 0.085
            y = min((c.y for c in front if abs(c.z - z) < 0.03), default=sp.y - 0.12)
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=0.0095, matrix=Matrix.Translation((0, y - 0.006, z)) @ Matrix.Diagonal((1, .5, 1, 1)))
            carry(ash, obj("AshButton", bm, brass, True), "spine_02" if k < 2 else "spine_03")
    dm = mat("AshDenim", (0.10, 0.24, 0.48), 0.85, bump=0.25, bump_scale=60)
    neck_wrap(ash, "AshCollar1", dm, 0.104, 0.004, 0.016, 0.034, "spine_03", 0.05, 4, 0.004, 1.14, 1.0)
    ana.face = Face(ana, (0.36, 0.17, 0.09))
    ash.face = Face(ash, (0.42, 0.21, 0.11))


# ------------------------------------------------------------------ the render loop
def render_frames(args, total, stage, cam, who):
    """Render the chosen frames (skipping finished ones) and note where each head is, for the speech bubbles."""
    from bpy_extras.object_utils import world_to_camera_view
    sc = bpy.context.scene
    rest_viewport()
    frames = [int(x) for x in args.frames.split(",")] if args.frames else range(args.f0, min(args.f1, total), args.step)
    for f in frames:
        dst = os.path.join(args.out, f"f{f:05d}.jpg")
        if os.path.exists(dst):
            continue
        t1 = time.time()
        stage(f / FPS)
        t2 = time.time()
        bpy.context.view_layer.update()
        heads = {}
        for n, w in who.items():
            p = world_to_camera_view(sc, cam, w.head("Head", 0.12))
            heads[n] = [round(p.x, 4), round(1 - p.y, 4), round(p.z, 3)]
        with open(dst[:-4] + ".json", "w") as h:
            json.dump(heads, h)
        sc.render.filepath = dst + ".tmp.jpg"
        bpy.ops.render.render(write_still=True)
        os.replace(dst + ".tmp.jpg", dst)
        print(f"FRAME {f} {time.time() - t1:.1f}s (posing {t2 - t1:.1f}s)", flush=True)
