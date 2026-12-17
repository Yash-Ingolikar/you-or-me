extends SceneTree
# godot --headless --path game -s tools/inspect.gd : load each GLB and report what Godot made of it
func _init():
	for p in ["res://assets/places/cubbon.glb", "res://assets/characters/ash.glb", "res://assets/characters/ana.glb", "res://assets/characters/zombie_jogger.glb"]:
		var ps: PackedScene = load(p)
		if ps == null:
			print("FAIL load ", p); continue
		var root := ps.instantiate()
		var counts := {}
		var metas := []
		var stack := [root]
		while stack.size() > 0:
			var n: Node = stack.pop_back()
			counts[n.get_class()] = counts.get(n.get_class(), 0) + 1
			if n.has_meta("extras") and metas.size() < 4:
				metas.append("%s=%s" % [n.name, str(n.get_meta("extras")).left(80)])
			for c in n.get_children():
				stack.append(c)
		var anims := []
		var ap := root.find_child("AnimationPlayer", true, false)
		if ap:
			anims = ap.get_animation_list()
		print(p, " ", counts, " anims=", anims.size(), " ", anims.slice(0, 5), " meta: ", metas)
		root.free()
	quit()
