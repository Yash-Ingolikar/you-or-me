class_name Net
extends Node
## Room-code co-op: the host asks the lobby Worker for a code, the partner joins with it, the lobby
## passes the WebRTC offer/answer/ICE between them, then the two PCs talk directly (WebRTC data
## channels via Godot's multiplayer API). The host is peer 1 and runs the game; the partner is peer 2.

signal status_changed(text: String)
signal partner_connected
signal partner_left

const DEFAULT_SERVER := "wss://you-or-me-lobby.example.workers.dev"
const ICE := {"iceServers": [{"urls": ["stun:stun.cloudflare.com:3478"]}]}

var server := DEFAULT_SERVER
var code := ""
var is_host := false
var online := false
var ws := WebSocketPeer.new()
var rtc: WebRTCMultiplayerPeer
var conn: WebRTCPeerConnection
var _ws_was_open := false
var _trying := false  # a host/join is under way (so a never-opened socket is a real failure)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server="):
			server = arg.trim_prefix("--server=")
	var f := OS.get_executable_path().get_base_dir().path_join("server.txt")
	if server == DEFAULT_SERVER and FileAccess.file_exists(f):
		server = FileAccess.get_file_as_string(f).strip_edges()
	multiplayer.peer_connected.connect(func(_id): online = true; _say("Connected to your partner"); partner_connected.emit())
	multiplayer.peer_disconnected.connect(func(_id): online = false; _say("Partner left"); partner_left.emit())


func host() -> void:
	if online:
		_say("You are already playing together")
		return
	_reset()
	is_host = true
	code = ""
	_open(server + "/host")


func join(room: String) -> void:
	if online:
		_say("You are already playing together")
		return
	var c := room.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if c.length() < 4:  # build 18: an empty box used to try "/join/" and say the lobby could not be reached
		_say("Type the room code your partner sent you first")
		return
	_reset()
	is_host = false
	code = c
	_open(server + "/join/" + code)


## Build 18: a fresh try forgets the last one (an old room, half-made connection), so the roles never mix.
func _reset() -> void:
	if ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		ws.close()
	if conn != null:
		conn.close()
	conn = null
	rtc = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _open(url: String) -> void:
	ws = WebSocketPeer.new()
	_ws_was_open = false
	_trying = true
	var err := ws.connect_to_url(url)
	_say("Connecting to the lobby..." if err == OK else "Cannot reach the lobby (error %d)" % err)


func _process(_delta: float) -> void:
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			_ws_was_open = true
			while ws.get_available_packet_count() > 0:
				var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				if msg is Dictionary:
					_on_signal(msg)
		WebSocketPeer.STATE_CLOSED:
			if _trying and not _ws_was_open and not online:
				_say("Cannot reach the lobby. Check the internet, then try again")
			_trying = false


func _on_signal(msg: Dictionary) -> void:
	# build 23 (security check): the lobby's messages are checked for the right types before use,
	# and messages that need a connection are ignored until there is one
	var kind: Variant = msg.get("type", "")
	if not kind is String:
		return
	match kind:
		"code":
			if not msg.get("code") is String:
				return
			code = msg.code
			_setup_rtc(1)
			_say("Room code: %s  (waiting for your partner)" % code)
		"joined":
			_setup_rtc(2)
			_say("Joined room %s, connecting..." % code)
		"peer_joined":
			if conn == null:
				return
			_say("Partner found, connecting...")
			conn.create_offer()
		"offer", "answer":
			if conn == null or not msg.get("sdp") is String:
				return
			conn.set_remote_description(kind, msg.sdp)
		"ice":
			var idx: Variant = msg.get("index")
			if conn == null or not msg.get("mid") is String or not msg.get("name") is String or not (idx is float or idx is int):
				return
			conn.add_ice_candidate(msg.mid, int(idx), msg.name)
		"peer_left":
			if not online:
				_say("Partner left the room")
		"error":
			var why: String = str(msg.get("reason", ""))
			_say({"no_room": "No room with that code", "room_full": "That room is full",
				"code_taken": "Try Host again", "too_many_tries": "Too many tries. Wait a minute, then try again",
				"room_expired": "That room timed out. Create a new one"}.get(why, "Lobby error: %s" % why.left(60)))


func _setup_rtc(my_id: int) -> void:
	rtc = WebRTCMultiplayerPeer.new()
	if my_id == 1:
		rtc.create_server()
	else:
		rtc.create_client(my_id)
	conn = WebRTCPeerConnection.new()
	conn.initialize(ICE)
	conn.session_description_created.connect(func(type: String, sdp: String):
		conn.set_local_description(type, sdp)
		_send({"type": type, "sdp": sdp}))
	conn.ice_candidate_created.connect(func(mid: String, index: int, name: String):
		_send({"type": "ice", "mid": mid, "index": index, "name": name}))
	rtc.add_peer(conn, 2 if my_id == 1 else 1)
	multiplayer.multiplayer_peer = rtc


func _send(msg: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))


func _say(text: String) -> void:
	print("net: ", text)
	status_changed.emit(text)
