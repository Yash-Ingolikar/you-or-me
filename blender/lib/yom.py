"""Shared helpers for the You or Me? Blender build scripts (Blender 5.x, runs headless via bpy)."""
import os
import bpy
from mathutils import Matrix, Vector

PACKS = os.environ.get("YOM_PACKS", "/home/claude/packs")
UBC = f"{PACKS}/ubc/Universal Base Characters[Standard]"
PATHS = {
    "male": f"{UBC}/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf",
    "female": f"{UBC}/Base Characters/Godot - UE/Superhero_Female_FullBody.gltf",
    "hair": f"{UBC}/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)",
    "ual1": f"{PACKS}/ual1/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb",
    "ual2": f"{PACKS}/ual2/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb",
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_gltf(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def armature_of(objs):
    return next(o for o in objs if o.type == "ARMATURE")


def remove(objs):
    for o in list(objs):
        bpy.data.objects.remove(o, do_unlink=True)


def load_base(gender):
    """Import a Universal Base Characters body. Returns (armature, body, extras dict)."""
    objs = import_gltf(PATHS[gender])
    arm = armature_of(objs)
    meshes = [o for o in objs if o.type == "MESH"]
    body = max(meshes, key=lambda o: len(o.data.vertices))
    extras = {o.name.split(".")[0]: o for o in meshes if o is not body}
    if "Icosphere" in extras:  # stray helper mesh in the source file
        remove([extras.pop("Icosphere")])
    arm.name = "Armature"
    return arm, body, extras


def attach_rigged(arm, path):
    """Import a mesh that is rigged to the same skeleton (hair, outfit) and bind it to `arm`."""
    objs = import_gltf(path)
    src = armature_of(objs)
    meshes = [o for o in objs if o.type == "MESH"]
    for m in meshes:
        mw = m.matrix_world.copy()
        m.parent = arm
        m.matrix_world = mw
        for mod in m.modifiers:
            if mod.type == "ARMATURE":
                mod.object = arm
    remove([o for o in objs if o not in meshes])
    return meshes


# ---------------------------------------------------------------- animation library + retarget

def load_library_actions():
    """Import UAL1 + UAL2 and return (source armature, {clip name: action}). Mannequin meshes removed."""
    actions = {}
    src = None
    for key in ("ual1", "ual2"):
        before = set(bpy.data.actions)
        objs = import_gltf(PATHS[key])
        a = armature_of(objs)
        for act in bpy.data.actions:
            if act not in before:
                act.use_fake_user = True
                clean = act.name.split("_Armature")[0].split(".")[0]
                if clean not in actions:
                    act.name = "src_" + clean
                    actions[clean] = act
        if src is None:
            src = a
            remove([o for o in objs if o is not a])
        else:
            remove(objs)
    if src.animation_data:
        src.animation_data.action = None
    return src, actions


def _assign(obj, action):
    ad = obj.animation_data or obj.animation_data_create()
    ad.action = action
    if hasattr(ad, "action_slot") and getattr(action, "slots", None) and len(action.slots):
        ad.action_slot = action.slots[0]


def _parent_chain_order(arm):
    order = []
    def walk(b):
        order.append(b.name)
        for c in b.children:
            walk(c)
    for b in arm.data.bones:
        if b.parent is None:
            walk(b)
    return order


def retarget(src, dst, action, name=None, root_bones=("root",), hip="pelvis"):
    """Bake `action` (playing on src) onto dst as a new action, matching each bone's
    world-space rotation change from rest (P_dst = P_src * R_src^-1 * R_dst). The hip's
    translation from rest is scaled by the hip-height ratio. Returns the new action."""
    scene = bpy.context.scene
    _assign(src, action)
    f0, f1 = (int(round(v)) for v in action.frame_range)
    order = [b for b in _parent_chain_order(dst) if b in src.data.bones]
    rest_s = {b.name: b.matrix_local.copy() for b in src.data.bones}
    rest_d = {b.name: b.matrix_local.copy() for b in dst.data.bones}
    scale = rest_d[hip].translation.z / max(1e-6, rest_s[hip].translation.z)
    new = bpy.data.actions.new(name or action.name)
    new.use_fake_user = True
    _assign(dst, new)
    for pb in dst.pose.bones:
        pb.rotation_mode = "QUATERNION"
    for f in range(f0, f1 + 1):
        scene.frame_set(f)
        world = {}
        for bn in order:
            ps = src.pose.bones[bn].matrix  # armature space, posed
            rot = (ps.to_quaternion() @ rest_s[bn].to_quaternion().inverted() @ rest_d[bn].to_quaternion())
            if bn == hip:
                loc = rest_d[bn].translation + (ps.translation - rest_s[bn].translation) * scale
            elif bn in root_bones:
                loc = rest_d[bn].translation.copy()
            else:
                parent = dst.data.bones[bn].parent
                # keep the destination's bone offsets: child position follows the posed parent
                off = rest_d[parent.name].inverted() @ rest_d[bn]
                loc = (world[parent.name] @ off).translation
            world[bn] = Matrix.Translation(loc) @ rot.to_matrix().to_4x4()
        for bn in order:
            bone = dst.data.bones[bn]
            if bone.parent:
                basis = (rest_d[bn].inverted() @ rest_d[bone.parent.name]
                         @ world[bone.parent.name].inverted() @ world[bn])
            else:
                basis = rest_d[bn].inverted() @ world[bn]
            pb = dst.pose.bones[bn]
            pb.matrix_basis = basis
            pb.keyframe_insert("rotation_quaternion", frame=f, group=bn)
            if bn == hip or bn in root_bones:
                pb.keyframe_insert("location", frame=f, group=bn)
    src.animation_data.action = None
    return new


def push_to_nla(arm, actions):
    """One NLA track per clip so the glTF exporter writes each as its own animation."""
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = None
    for act in actions:
        tr = ad.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, int(act.frame_range[0]), act)
        if hasattr(st, "action_slot") and getattr(act, "slots", None) and len(act.slots):
            st.action_slot = act.slots[0]
        tr.mute = True


def export_glb(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_apply=True,
                              export_yup=True, export_skins=True, export_materials="EXPORT")


def finish(arm, meshes, clips, out_path):
    """Retarget the listed library clips onto `arm`, one NLA track each, and export the GLB."""
    src, acts = load_library_actions()
    missing = [c for c in clips if c not in acts]
    if missing:
        raise SystemExit(f"FAIL: clips not in the library: {missing}")
    baked = [retarget(src, arm, acts[c], name=c) for c in clips]
    push_to_nla(arm, baked)
    remove([src])
    for p in arm.pose.bones:
        p.matrix_basis.identity()
    export_glb(out_path, [arm] + list(meshes))
    return baked
