class_name HeroAnim
extends RefCounted
## Two-layer hero animation: the legs play idle / jog / death, and attacks, throws, heals and
## flinches play on the upper body only (spine_02 and up), so a hero can run and attack without
## sliding. Built in code on top of the clips already in the hero's GLB.

const BASE := ["Idle", "Jog_Fwd", "Death01", "Sitting_Idle"]
## upper-body actions: [how long they show, play speed]
const ACTIONS := {
	"Sword_Attack": [0.6, 2.4], "OverhandThrow": [0.55, 2.4], "Spell_Simple_Shoot": [0.32, 1.6],
	"Hit_Chest": [0.3, 1.6], "Interact": [0.3, 1.0], "Pistol_Aim_Neutral": [0.3, 1.0], "Punch_Cross": [0.36, 2.2],  # last = Ash's guard
}

var tree: AnimationTree
var upper: AnimationNodeAnimation
var base := "Idle"
var base_scale := 1.0
var action := ""
var action_t := 0.0
var seq := 0
var mix := 0.0


static func make(hero: Node3D) -> HeroAnim:
	var h := HeroAnim.new()
	var ap: AnimationPlayer = hero.find_child("AnimationPlayer", true, false)
	var sk: Skeleton3D = hero.find_child("Skeleton3D", true, false)
	ap.stop()
	var bt := AnimationNodeBlendTree.new()
	var trans := AnimationNodeTransition.new()
	trans.xfade_time = 0.15
	trans.input_count = BASE.size()
	bt.add_node("base", trans)
	for i in BASE.size():
		trans.set_input_name(i, BASE[i])
		trans.set_input_reset(i, true)
		var a := AnimationNodeAnimation.new()
		a.animation = BASE[i]
		bt.add_node(BASE[i], a)
		if BASE[i] == "Jog_Fwd":  # can run backwards when facing away from where you move
			bt.add_node("jog_scale", AnimationNodeTimeScale.new())
			bt.connect_node("jog_scale", 0, "Jog_Fwd")
			bt.connect_node("base", i, "jog_scale")
		else:
			bt.connect_node("base", i, BASE[i])
	h.upper = AnimationNodeAnimation.new()
	h.upper.animation = "Spell_Simple_Shoot"
	bt.add_node("upper", h.upper)
	bt.add_node("seek", AnimationNodeTimeSeek.new())
	bt.connect_node("seek", 0, "upper")
	bt.add_node("uscale", AnimationNodeTimeScale.new())
	bt.connect_node("uscale", 0, "seek")
	var blend := AnimationNodeBlend2.new()
	blend.filter_enabled = true
	var sk_path := String(hero.get_path_to(sk)) if hero.is_inside_tree() else "Armature/Skeleton3D"
	var top := sk.find_bone("spine_02")
	for b in sk.get_bone_count():
		var p := b
		while p >= 0 and p != top:
			p = sk.get_bone_parent(p)
		if p == top:
			blend.set_filter_path(NodePath("%s:%s" % [sk_path, sk.get_bone_name(b)]), true)
	bt.add_node("mix", blend)
	bt.connect_node("mix", 0, "base")
	bt.connect_node("mix", 1, "uscale")
	bt.connect_node("output", 0, "mix")
	h.tree = AnimationTree.new()
	hero.add_child(h.tree)
	h.tree.anim_player = h.tree.get_path_to(ap)
	h.tree.tree_root = bt
	h.tree.active = true
	h.tree.set("parameters/jog_scale/scale", 1.0)
	h.tree.set("parameters/uscale/scale", 1.0)
	return h


## Legs: "Idle", "Jog_Fwd" (scale -1 runs it backwards) or "Death01".
func set_base(clip: String, scale := 1.0) -> void:
	if clip != base:
		base = clip
		tree.set("parameters/base/transition_request", clip)
	if scale != base_scale:
		base_scale = scale
		tree.set("parameters/jog_scale/scale", scale)


## Upper body: start an action from the beginning (or keep a held one going).
func act(clip: String, restart := true) -> void:
	if not ACTIONS.has(clip):
		return
	if clip == action and action_t > 0.05 and not restart:
		action_t = ACTIONS[clip][0]
		return
	action = clip
	action_t = ACTIONS[clip][0]
	seq += 1
	upper.animation = clip
	tree.set("parameters/uscale/scale", ACTIONS[clip][1])
	tree.set("parameters/seek/seek_request", 0.0)


func busy(clips: Array) -> bool:
	return action_t > 0.0 and action in clips


func process(delta: float) -> void:
	action_t -= delta
	var want := 1.0 if action_t > 0.0 and base != "Death01" else 0.0
	mix = move_toward(mix, want, delta * 10.0)
	tree.set("parameters/mix/blend_amount", mix)


## For the network: what the partner's game needs to copy this hero's animation.
func state() -> Array:
	return [base, base_scale, action, seq]


func apply_state(st: Array) -> void:
	set_base(st[0], st[1])
	if int(st[3]) != seq and st[2] != "":
		act(st[2])
		seq = int(st[3])
