class_name Instancing
## Runs when a place loads: many copies of the same mesh under one chunk (trees, grass, fences)
## become one MultiMeshInstance3D, so each chunk's copies draw in a single call. Grass and flower
## cards stop casting shadows (cheap on integrated graphics). Done at load time, not import time,
## because a headless import cannot store MultiMesh transforms.

const MIN_COPIES := 3
const NO_SHADOW := ["grass", "flower", "tuft", "impostor", "card"]

static func merge(scene: Node) -> void:
	var groups := {}
	_collect(scene, scene, groups)
	var merged := 0
	var copies := 0
	for key in groups:
		var list: Array = groups[key]
		if list.size() < MIN_COPIES:
			continue
		var first: MeshInstance3D = list[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first.mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, _to_root(scene, list[i]))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "MM_%s_%d" % [first.get_parent().name, merged]
		mmi.multimesh = mm
		var lname := (String(first.get_parent().name) + String(first.name)).to_lower()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for word in NO_SHADOW:
			if lname.contains(word):
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(mmi)
		for n in list:
			n.get_parent().remove_child(n)
			n.free()
		merged += 1
		copies += list.size()
	print("instancing: %d multimeshes from %d copies" % [merged, copies])

static func _collect(root: Node, n: Node, groups: Dictionary) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null and c.get_child_count() == 0:
			var key := "%d_%d" % [c.mesh.get_instance_id(), n.get_instance_id()]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(c)
		_collect(root, c, groups)

static func _to_root(root: Node, n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p != null and p != root:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t
