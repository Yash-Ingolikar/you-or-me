class_name Music
extends Node
## Background music. Each scene has its own playlist folder under res://assets/music/<scene>/ holding only
## tracks Yash picked. Tracks play one after another; a scene change crossfades. An empty or missing folder
## means silence for that scene, so the game runs fine before any music is added.

const DIR := "res://assets/music/"
const SCENES := ["menu", "cubbon", "cubbon_boss", "mumbai", "mumbai_chaos", "manali", "manali_boss", "hampi", "final", "camp",
	"gameover", "ending"]
const EXTS := ["ogg", "mp3", "wav"]
const FADE := 1.8
const VOLUME_DB := -8.0
const SILENT_DB := -60.0

var scene := ""
var muted := false
var lists := {}   # scene -> sorted track paths
var turn := {}    # scene -> index of the next track to play
var players: Array[AudioStreamPlayer] = []
var tweens: Array = [null, null]
var cur := 0
var bus := -1


func _ready() -> void:
	bus = AudioServer.get_bus_index("Music")
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "Music")
		AudioServer.set_bus_send(bus, "Master")
	for k in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = SILENT_DB
		add_child(p)
		p.finished.connect(_next.bind(k))
		players.append(p)


## The track files for a scene. ResourceLoader.list_directory also works inside the exported game,
## where only the imported copies exist.
func tracks(s: String) -> Array:
	if s == "":  # build 23: a quiet scene (Cubbon's first, morning stage)
		return []
	if not lists.has(s):
		var found := []
		for f in ResourceLoader.list_directory(DIR + s):
			if f.get_extension().to_lower() in EXTS:
				found.append(DIR + s + "/" + f)
		found.sort()
		lists[s] = found
	return lists[s]


## Switch to a scene's playlist with a crossfade. Asking for the scene that is already playing does nothing.
func play(s: String) -> void:
	if s == scene:
		return
	scene = s
	print("music: %s (%d tracks)" % [s, tracks(s).size()])
	_fade(cur, SILENT_DB, true)
	cur = 1 - cur
	_start(cur)


func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(bus, on)


## Build 19: pause holds the music where it is; resume carries on from the same spot.
var held := false
func set_paused(on: bool) -> void:
	if on == held:
		return
	held = on
	for k in players.size():
		if tweens[k] != null and tweens[k].is_valid():
			if on:
				tweens[k].pause()
			else:
				tweens[k].play()
		players[k].stream_paused = on


func now_playing() -> String:
	var p := players[cur]
	return p.stream.resource_path.get_file().get_basename() if p.playing and p.stream else ""


func _start(k: int) -> void:
	var t := tracks(scene)
	if t.is_empty():
		return
	var i: int = turn.get(scene, 0) % t.size()
	turn[scene] = i + 1
	var stream: AudioStream = load(t[i])
	if stream == null:
		return
	if "loop" in stream:
		stream.loop = t.size() == 1  # a single track loops; several play one after another
	var p := players[k]
	p.stream = stream
	p.volume_db = SILENT_DB
	p.play()
	_fade(k, VOLUME_DB, false)
	if held:  # build 23 fix: a scene change during a film or pause started a track underneath it
		p.stream_paused = true
		tweens[k].pause()


func _next(k: int) -> void:  # a track ended: the next one in the same playlist
	if k == cur:
		_start(k)


func _fade(k: int, to: float, stop: bool) -> void:
	if tweens[k] != null and tweens[k].is_valid():
		tweens[k].kill()
	var tw := create_tween()
	tw.tween_property(players[k], "volume_db", to, FADE).set_trans(Tween.TRANS_SINE)
	if stop:
		tw.tween_callback(players[k].stop)
	tweens[k] = tw
