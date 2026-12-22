class_name Save
extends RefCounted
## What the game remembers between sessions, on this PC: the furthest level reached and the music setting.
## The host's save decides where a game together can start.

const PATH := "user://save.json"


static func read() -> Dictionary:
	var d := {"furthest": 0, "mute": false}
	if FileAccess.file_exists(PATH):
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if got is Dictionary:
			d.merge(got, true)
	d.furthest = clampi(int(d.furthest), 0, Combat.LEVELS.size() - 1)
	d.mute = bool(d.mute)
	return d


static func write(d: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


## A level was cleared: the next one can be picked on the title screen from now on.
static func reach(level: int) -> Dictionary:
	var d := read()
	d.furthest = clampi(maxi(int(d.furthest), level), 0, Combat.LEVELS.size() - 1)
	write(d)
	return d


static func set_mute(on: bool) -> void:
	var d := read()
	d.mute = on
	write(d)


## Build 20: which of the four endings this PC has seen (the credits say "n / 4 endings discovered").
const ENDING_KINDS := ["good_ash", "good_ana", "villain_puppet", "villain_kill"]


static func see_ending(kind: String) -> int:
	var d := read()
	var seen: Array = d.get("endings", []) if d.get("endings", []) is Array else []
	if kind in ENDING_KINDS and not kind in seen:
		seen.append(kind)
	d.endings = seen
	write(d)
	return seen.filter(func(k): return k in ENDING_KINDS).size()
