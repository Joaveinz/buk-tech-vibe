extends Node
## All networking in one place: starting a server, joining one, and every RPC.
## Naming: c_* are calls from a client to the server, s_* are calls from the server to a client.
## The c_* functions only forward to GameServer, which does all the checking.
## When a player hosts from the menu, server and client live in the same program (peer id 1),
## so those calls are made directly instead of over the network.

signal connected
signal connect_failed
signal disconnected

enum Mode { NONE, CLIENT, HOST, DEDICATED }

const DEFAULT_PORT := 9080
const BUFFER_SIZE := 1 << 20      ## the 64 KB default overflows with a crowd, and messages are lost
const MAX_BACKLOG := 4096         ## a player this far behind gets no more positions until caught up

var mode := Mode.NONE
var server: GameServer
var client: GameClient


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): connected.emit())
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


# ---------------------------------------------------------------- starting and stopping

func start_dedicated(port: int, save_path: String, mentor_code: String, bind := "*") -> Error:
	return _start_server(Mode.DEDICATED, port, save_path, mentor_code, bind)


func start_host(port: int, save_path: String, mentor_code: String) -> Error:
	var err := _start_server(Mode.HOST, port, save_path, mentor_code)
	if err == OK:
		client = GameClient.new()
		client.name = "Client"
		add_child(client)
	return err


func _start_server(new_mode: Mode, port: int, save_path: String, mentor_code: String, bind := "*") -> Error:
	stop()
	var peer := WebSocketMultiplayerPeer.new()
	peer.outbound_buffer_size = BUFFER_SIZE
	var err := peer.create_server(port, bind)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	server = GameServer.new()
	server.name = "Server"
	server.setup(save_path, mentor_code)
	server.sender = Callable(self, "to_client")
	server.kicker = Callable(self, "_kick")
	add_child(server)
	mode = new_mode
	return OK


## Address looks like "192.168.1.20", "192.168.1.20:9080", "ws://host:9080", "wss://host" or "localhost".
## No port means 9080 on desktop. In the browser it means the page's own port (80 or 443).
func join(address: String) -> Error:
	stop()
	var host := address.strip_edges()
	var scheme := "wss" if Web.is_https() else "ws"
	# Forgive what people paste: http://, https://, ws://, wss:// and a trailing slash.
	for prefix in ["ws://", "wss://", "http://", "https://"]:
		if host.begins_with(prefix):
			if prefix == "wss://" or prefix == "https://":
				scheme = "wss"
			elif prefix == "ws://" or prefix == "http://":
				scheme = "ws"
			host = host.trim_prefix(prefix)
	host = host.get_slice("/", 0)
	# No port typed: desktop uses 9080. In the browser use the port of the page we came from.
	var port := DEFAULT_PORT
	if Web.available():
		var page_host := Web.origin_host()
		port = int(page_host.get_slice(":", 1)) if ":" in page_host else (443 if scheme == "wss" else 80)
	if ":" in host:
		port = int(host.get_slice(":", 1))
		host = host.get_slice(":", 0)
	if host == "" or port <= 0:
		return ERR_INVALID_PARAMETER
	var peer := WebSocketMultiplayerPeer.new()
	peer.inbound_buffer_size = BUFFER_SIZE
	var err := peer.create_client("%s://%s:%d" % [scheme, host, port])
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	client = GameClient.new()
	client.name = "Client"
	add_child(client)
	mode = Mode.CLIENT
	return OK


func stop() -> void:
	if server != null:
		server.save_now()
		server.queue_free()
		server = null
	if client != null:
		client.queue_free()
		client = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	mode = Mode.NONE


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if server != null:
			server.save_now()


func is_server() -> bool:
	return mode == Mode.HOST or mode == Mode.DEDICATED


func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


# ---------------------------------------------------------------- routing

func to_server(method: String, args: Array) -> void:
	if mode == Mode.CLIENT:
		var peer := multiplayer.multiplayer_peer
		if peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			callv("rpc_id", [1, method] + args)
	elif mode == Mode.HOST:
		callv(method, args)


func to_client(peer: int, method: String, args: Array) -> void:
	if peer == 1 and mode == Mode.HOST:
		callv(method, args)
	elif peer != 1:
		# A WebSocket delivers everything in order, so old positions queued for a slow
		# player would only delay the new ones.
		if method == "s_snapshot" and _backlog(peer) > MAX_BACKLOG:
			return
		callv("rpc_id", [peer, method] + args)


func _backlog(peer: int) -> int:
	var socket := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if socket == null or peer not in multiplayer.get_peers():
		return 0
	return socket.get_peer(peer).get_current_outbound_buffered_amount()


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _kick(peer: int) -> void:
	if peer != 1 and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.disconnect_peer(peer)


func _on_peer_connected(peer: int) -> void:
	if server != null:
		server.on_peer_connected(peer)


func _on_peer_disconnected(peer: int) -> void:
	if server != null:
		server.on_peer_disconnected(peer)


func _on_connection_failed() -> void:
	connect_failed.emit()


func _on_server_disconnected() -> void:
	disconnected.emit()


## Called by the title screen once connected. Host mode joins itself without a network.
func send_join(player_id: String, display_name: String, color: int, os_name: String, mentor_code: String) -> void:
	if client != null:
		client.os_name = os_name
	if mode == Mode.HOST:
		server.on_peer_connected(1)
	to_server("c_join", [player_id, display_name, color, os_name, mentor_code, GameServer.PROTOCOL])


# ---------------------------------------------------------------- client -> server

@rpc("any_peer", "call_remote", "reliable")
func c_join(player_id: String, display_name: String, color: int, os_name: String, code: String, protocol: int) -> void:
	if server != null:
		server.on_join(_sender(), player_id, display_name, color, os_name, code, protocol)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_input(dir: Vector2) -> void:
	if server != null:
		server.on_input(_sender(), dir)


@rpc("any_peer", "call_remote", "reliable")
func c_chat(text: String) -> void:
	if server != null:
		server.on_chat(_sender(), text)


@rpc("any_peer", "call_remote", "reliable")
func c_emote(index: int) -> void:
	if server != null:
		server.on_emote(_sender(), index)


@rpc("any_peer", "call_remote", "reliable")
func c_hand(up: bool) -> void:
	if server != null:
		server.on_hand(_sender(), up)


@rpc("any_peer", "call_remote", "reliable")
func c_set_step(lesson: String, index: int, ticked: bool) -> void:
	if server != null:
		server.on_set_step(_sender(), lesson, index, ticked)


@rpc("any_peer", "call_remote", "reliable")
func c_submit(lesson: String, answer: Variant) -> void:
	if server != null:
		server.on_submit(_sender(), lesson, answer)


@rpc("any_peer", "call_remote", "reliable")
func c_finish(lesson: String) -> void:
	if server != null:
		server.on_finish(_sender(), lesson)


@rpc("any_peer", "call_remote", "reliable")
func c_pickup(kind: String, key: String) -> void:
	if server != null:
		server.on_pickup(_sender(), kind, key)


@rpc("any_peer", "call_remote", "reliable")
func c_set_hat(hat: String) -> void:
	if server != null:
		server.on_set_hat(_sender(), hat)


@rpc("any_peer", "call_remote", "reliable")
func c_hint(target: int, lesson: String, index: int) -> void:
	if server != null:
		server.on_hint(_sender(), target, lesson, index)


# ---------------------------------------------------------------- server -> client

@rpc("authority", "call_remote", "reliable")
func s_welcome(id: int, mentor: bool, pos: Vector2, state: Dictionary, _areas: int) -> void:
	if client != null:
		client.on_welcome(id, mentor, pos, state)


@rpc("authority", "call_remote", "reliable")
func s_rejected(reason: String) -> void:
	if client != null:
		client.rejected.emit(reason)


@rpc("authority", "call_remote", "unreliable_ordered")
func s_snapshot(data: PackedByteArray) -> void:
	if client != null:
		client.on_snapshot(data)


@rpc("authority", "call_remote", "reliable")
func s_state(state: Dictionary) -> void:
	if client != null:
		client.on_state(state)


@rpc("authority", "call_remote", "reliable")
func s_roster(entries: Array, team: Dictionary) -> void:
	if client != null:
		client.on_roster(entries, team)


@rpc("authority", "call_remote", "reliable")
func s_chat(peer: int, text: String) -> void:
	if client != null:
		client.chat_received.emit(peer, text)


@rpc("authority", "call_remote", "reliable")
func s_emote(peer: int, emote: int) -> void:
	if client != null:
		client.emote_received.emit(peer, emote)


@rpc("authority", "call_remote", "reliable")
func s_hint(from_peer: int, lesson: String, index: int) -> void:
	if client != null:
		client.hint_received.emit(from_peer, lesson, index)


@rpc("authority", "call_remote", "reliable")
func s_notice(code: String) -> void:
	if client != null:
		client.notice.emit(code)


@rpc("authority", "call_remote", "reliable")
func s_lesson_result(lesson: String, ok: bool, code: String) -> void:
	if client != null:
		client.lesson_result.emit(lesson, ok, code)


@rpc("authority", "call_remote", "reliable")
func s_event(kind: String, peer: int, lesson: String) -> void:
	if client != null:
		client.event.emit(kind, peer, lesson)
