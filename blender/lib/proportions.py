"""Re-proportion a Universal Base Characters body before clothes are built: bigger head,
shorter limbs, smaller overall. Bone directions stay the same, so retargeted animations
still fit; only bone positions and lengths change.

Each bone gets its own scale: a number along the bone (its length, e.g. legs 0.84) or a
uniform scale that its children inherit (e.g. Head 1.3, hands 0.95). Every mesh skinned to
the armature is moved with the same per-bone transforms (linear blend by its weights), then
the edit bones are moved to match, then the whole character is set back on the ground and
scaled to its new height."""
import bpy
from mathutils import Matrix, Vector

GROUPS = {
    "legs": ["thigh_l", "calf_l", "thigh_r", "calf_r"],
    "arms": ["upperarm_l", "lowerarm_l", "upperarm_r", "lowerarm_r"],
    "spine": ["spine_01", "spine_02", "spine_03"],
    "pelvis": ["pelvis"],
    "clavicles": ["clavicle_l", "clavicle_r"],
    "hands": ["hand_l", "hand_r"],
    "neck": ["neck_01"],
    "head": ["Head"],
}
# a bone's shape: uni = uniform scale its children inherit; len = along the bone; thick = across
# the bone; wide = side to side (armature x). The base bodies are muscular "superhero" builds,
# so cute needs slimmer limbs and a narrower chest as well as a bigger head.
PRESETS = {
    "adult": dict(),
    # A: a touch softer
    "A": dict(head=dict(uni=1.15), legs=dict(len=0.92, thick=0.95), arms=dict(len=0.95, thick=0.9),
              spine=dict(len=0.96, wide=0.94), clavicles=dict(len=0.92), neck=dict(len=0.9), height=0.92, eyes=1.05),
    # B: smaller and cute (recommended)
    "B": dict(head=dict(uni=1.3), legs=dict(len=0.84, thick=0.9), arms=dict(len=0.9, thick=0.8),
              spine=dict(len=0.92, wide=0.86, thick=0.95), pelvis=dict(wide=0.92), clavicles=dict(len=0.82),
              neck=dict(len=0.8, thick=0.88), hands=dict(uni=0.9), height=0.86, eyes=1.1,
              face=dict(jaw=0.14, chin=0.1, brow=0.007, brows_thin=0.75)),
    # C: closest to a storybook child
    "C": dict(head=dict(uni=1.45), legs=dict(len=0.74, thick=0.86), arms=dict(len=0.84, thick=0.74),
              spine=dict(len=0.86, wide=0.8, thick=0.92), pelvis=dict(wide=0.88), clavicles=dict(len=0.75),
              neck=dict(len=0.65, thick=0.85), hands=dict(uni=0.85), height=0.78, eyes=1.15),
}


def _own(preset):
    own = {}
    for key, val in preset.items():
        if key in GROUPS:
            for b in GROUPS[key]:
                own[b] = val
    return own


def _chain(arm):
    order = []
    def walk(b):
        order.append(b)
        for c in b.children:
            walk(c)
    for b in arm.data.bones:
        if b.parent is None:
            walk(b)
    return order


def bone_affines(arm, preset):
    """{bone name: (new head, 3x3 linear part)} mapping rest-space points of that bone to the new shape.
    Only the uniform part is inherited by children; along/across scales stay with their own bone."""
    own = _own(preset)
    out, iso = {}, {}
    for b in _chain(arm):
        h = b.head_local.copy()
        R = b.matrix_local.to_3x3()
        shape = own.get(b.name, {})
        p = b.parent
        iso_p = iso[p.name] if p else 1.0
        iso[b.name] = iso_p * shape.get("uni", 1.0)
        t, ln, w = shape.get("thick", 1.0), shape.get("len", 1.0), shape.get("wide", 1.0)
        lin = Matrix.Diagonal((w, 1, 1)) @ (R @ Matrix.Diagonal((t, ln, t)) @ R.transposed()) * iso[b.name]
        if p:
            ph, plin = out[p.name]
            new_h = ph + plin @ (h - p.head_local)
        else:
            new_h = h
        out[b.name] = (new_h, lin)
    return out


def _move(aff, b_name, co, bones):
    new_h, lin = aff[b_name]
    return new_h + lin @ (co - bones[b_name].head_local)


def _scale_eyes(ob, f):
    """Grow each eyeball about its own centre (left and right split by x)."""
    for sign in (1, -1):
        vs = [v for v in ob.data.vertices if v.co.x * sign > 0]
        if not vs:
            continue
        c = sum((v.co for v in vs), Vector()) / len(vs)
        for v in vs:
            v.co = c + (v.co - c) * f


def _smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def soften_face(body, eyes, brows, jaw=0.14, chin=0.1, brow=0.007, brows_thin=0.75):
    """Younger, softer face on the muscular base head: narrower jaw and chin pulled in under the
    eyes, a lighter brow ridge, thinner eyebrows. Works in the body's own space (front is -y)."""
    ev = [v.co for v in eyes.data.vertices]
    ez = sum(c.z for c in ev) / len(ev)
    ey = sum(c.y for c in ev) / len(ev)
    cy = ey + 0.06  # roughly the middle of the head, front to back
    head = body.vertex_groups["Head"].index
    for v in body.data.vertices:
        w = next((g.weight for g in v.groups if g.group == head), 0.0)
        if w <= 0.0:
            continue
        co = v.co
        front = _smooth(cy + 0.02, ey, co.y)          # 1 at the face, 0 behind the ears
        below = ez - 0.015 - co.z
        if below > 0:
            k = _smooth(0.0, 0.11, below) * (1 - _smooth(0.13, 0.18, below)) * (0.35 + 0.65 * front) * w
            co.x *= 1 - jaw * k
            co.y = cy + (co.y - cy) * (1 - chin * k)
        above = co.z - ez
        if 0.0 < above < 0.05:
            bump = 1 - abs(above - 0.025) / 0.025
            co.y += brow * bump * front * w
    body.data.update()
    if brows is not None:
        bv = brows.data.vertices
        bz = sum(v.co.z for v in bv) / len(bv)
        for v in bv:
            v.co.z = bz + (v.co.z - bz) * brows_thin
            v.co.y += brow * 0.8
        brows.data.update()


def reshape(arm, meshes, name="B", ground_mesh=None):
    """Apply preset `name` to `arm` and the meshes skinned to it. Returns the new standing height."""
    preset = PRESETS[name]
    if not preset:
        return None
    bones = arm.data.bones
    aff = bone_affines(arm, preset)
    inv_arm = arm.matrix_world.inverted()
    moved = {}
    for ob in meshes:
        to_arm = inv_arm @ ob.matrix_world
        names = {g.index: g.name for g in ob.vertex_groups}
        cos = []
        for v in ob.data.vertices:
            p = to_arm @ v.co
            acc, wsum = Vector(), 0.0
            for g in v.groups:
                bn = names.get(g.group)
                if g.weight > 0 and bn in aff:
                    acc += _move(aff, bn, p, bones) * g.weight
                    wsum += g.weight
            cos.append(acc / wsum if wsum > 0 else p)
        moved[ob] = (to_arm, cos)
    ground = ground_mesh or meshes[0]
    zmin = min(c.z for c in moved[ground][1])
    k = preset.get("height", 1.0)
    # new standing height relative to the source: scale about the origin after dropping to the ground
    glob = lambda p: Vector((p.x * k, p.y * k, (p.z - zmin) * k))
    for ob, (to_arm, cos) in moved.items():
        back = to_arm.inverted()
        for v, c in zip(ob.data.vertices, cos):
            v.co = back @ glob(c)
        ob.data.update()
        if ob.name.split(".")[0] == "Eyes" and preset.get("eyes", 1.0) != 1.0:
            _scale_eyes(ob, preset["eyes"])
    if "face" in preset:
        by_name = {o.name.split(".")[0]: o for o in meshes}
        if "Eyes" in by_name:
            soften_face(ground, by_name["Eyes"], by_name.get("Eyebrows"), **preset["face"])
    # edit bones: same transforms, roll kept (directions do not change)
    view = bpy.context.view_layer
    for o in view.objects:
        if o is not None:
            o.select_set(False)
    view.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    new = {}
    for b in bones:
        new_h, lin = aff[b.name]
        tail = new_h + lin @ (b.tail_local - b.head_local)
        if b.name == "root":
            new[b.name] = (b.head_local * k, b.tail_local * k)
        else:
            new[b.name] = (glob(new_h), glob(tail))
    for bn, (h, t) in new.items():
        e = eb[bn]
        roll = e.roll
        e.head, e.tail = h, t
        e.roll = roll
    bpy.ops.object.mode_set(mode="OBJECT")
    return max(v.co.z for v in ground.data.vertices)
