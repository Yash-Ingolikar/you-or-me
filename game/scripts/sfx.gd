class_name Sfx
extends Node
## Sound effects. One folder per bank under res://assets/sfx/<bank>/ (all CC0, see assets/sfx/CREDITS.md); every
## file in a bank is a variation, and play() picks one at random with a small change of pitch. Sounds with a place
## (a hit, a death) play in 3D where they happen; the rest (UI, puzzle, waves) play flat. Ambience loops (wind,
## rain, crowd, campfire) fade in and out with ambience(). Its own "SFX" bus, muted with N.

const ROOT := "res://assets/sfx/"
const VOICES := 28
const FLAT_VOICES := 6
const GAP := 0.06            # the same bank never starts twice within this many seconds (a crowd of hits stays clear)
## loudness per bank in dB (the files are peak-normalised; this balances them by ear)
const VOLUME := {"swing": -6.0, "hit": -4.0, "hit_heavy": -2.0, "thud": -4.0, "card": -8.0, "laser": -9.0,
	"zap": -4.0, "flame": -9.0, "ice": -5.0, "rocket": -5.0, "boom": -1.0, "gun": -11.0, "zombie": -6.0,
	"zombie_die": -4.0, "roar": -2.0, "ash_hurt": -5.0, "ash_down": -2.0, "ana_hurt": -5.0, "ana_down": -2.0,
	"villain": -3.0, "villain_die": 0.0, "dog": -7.0, "dog_die": -5.0, "wolf": -6.0, "bear": -4.0, "drone": -9.0,
	"crumble": -4.0, "poof": -8.0, "clang": -6.0, "power": -4.0, "heal": -9.0, "pickup": -6.0, "drink": -5.0,
	"revive": -3.0, "lantern": -8.0, "wave": -6.0, "clear": -4.0, "fail": -4.0, "pz_ok": -8.0, "pz_wrong": -6.0,
	"pz_lock": -5.0, "pz_done": -3.0, "portal": -2.0, "throw": -8.0, "thunder": -2.0,
	"shatter": -4.0, "click": -12.0, "drop": -8.0, "step_snow": -14.0}
const AMBIENCE := {"amb_wind": -12.0, "amb_rain": -10.0, "amb_crowd": -16.0, "amb_fire": -9.0}

var banks := {}       # bank -> Array of AudioStream
var players: Array = []
var flat: Array = []
var last := {}        # bank -> when it last started (seconds)
var loops := {}       # ambience bank -> AudioStreamPlayer
var muted := false
var bus := -1
var next_voice := 0


func _ready() -> void:
	bus = AudioServer.get_bus_index("SFX")
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "SFX")
		AudioServer.set_bus_send(bus, "Master")
	for d in ResourceLoader.list_directory(ROOT):
		if not d.ends_with("/"):
			continue
		var bank := d.trim_suffix("/")
		var list := []
		for f in ResourceLoader.list_directory(ROOT + bank):
			if f.get_extension().to_lower() == "ogg":
				var st: AudioStream = load(ROOT + bank + "/" + f)
				if st:
					list.append(st)
		if not list.is_empty():
			banks[bank] = list
	for k in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 14.0
		p.max_distance = 80.0
		p.max_polyphony = 1
		add_child(p)
		players.append(p)
	for k in FLAT_VOICES:
		var q := AudioStreamPlayer.new()
		q.bus = "SFX"
		add_child(q)
		flat.append(q)
	print("sfx: %d banks" % banks.size())


## Play a bank at a place in the world (pos = null: flat, for UI sounds). pitch: centre of the random pitch.
func play(bank: String, pos = null, pitch := 1.0, db := 0.0) -> void:
	var list: Array = banks.get(bank, [])
	if list.is_empty() or muted:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(bank, -1.0)) < GAP:
		return
	last[bank] = now
	var stream: AudioStream = list[randi() % list.size()]
	var vol: float = VOLUME.get(bank, -6.0) + db
	var pt := pitch * randf_range(0.92, 1.08)
	if pos is Vector3:
		var p: AudioStreamPlayer3D = _free_voice()
		p.stream = stream
		p.global_position = pos
		p.volume_db = vol
		p.pitch_scale = pt
		p.play()
	else:
		var q: AudioStreamPlayer = flat[0]
		for c in flat:
			if not c.playing:
				q = c
				break
		q.stream = stream
		q.volume_db = vol
		q.pitch_scale = pt
		q.play()


## The ambience loops that should play now (others fade out).
func ambience(want: Array) -> void:
	for bank in AMBIENCE:
		var on: bool = bank in want and not muted
		var p: AudioStreamPlayer = loops.get(bank)
		if p == null:
			if not on or not banks.has(bank):
				continue
			p = AudioStreamPlayer.new()
			p.bus = "SFX"
			var st: AudioStream = banks[bank][0]
			if "loop" in st:
				st.loop = true
			p.stream = st
			p.volume_db = -60.0
			add_child(p)
			loops[bank] = p
		var target: float = AMBIENCE[bank] if on else -60.0
		p.volume_db = move_toward(p.volume_db, target, get_process_delta_time() * 30.0)
		if on and not p.playing:
			p.play()
		elif not on and p.playing and p.volume_db <= -59.0:
			p.stop()


## Build 19: the wind, rain and crowd loops hold while the game is paused.
func set_paused(on: bool) -> void:
	for bank in loops:
		loops[bank].stream_paused = on


func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(bus, on)


func _free_voice() -> AudioStreamPlayer3D:
	for k in players.size():
		var p: AudioStreamPlayer3D = players[(next_voice + k) % players.size()]
		if not p.playing:
			next_voice = (next_voice + k + 1) % players.size()
			return p
	next_voice = (next_voice + 1) % players.size()  # all busy: take the oldest-started one in turn
	return players[next_voice]
