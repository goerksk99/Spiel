extends Node

# NEON BREAKERS – ENet-Netzwerkschicht (Autoload /root/Net)
# Host-authoritatives Modell: Host simuliert das Royale-Match, Clients senden
# Eingaben und erhalten kompakte Snapshots. Gleichzeitig als Dedicated-Server-
# Autoload nutzbar (siehe royale.gd: --dedicated / --host / --join=IP).

signal connected_to_server
signal connection_failed
signal server_closed
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal input_received(peer_id: int, payload: Dictionary)
signal snapshot_received(snapshot: Array)
signal slot_assigned(fighter_id: int)
signal hello_received(peer_id: int, payload: Dictionary)

const DEFAULT_PORT := 7777
const MAX_PEERS := 11

var peer: ENetMultiplayerPeer = null
var is_host := false
var is_client := false
var my_slot := -1
var port := DEFAULT_PORT
var host_address := ""
var peer_ids: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(p: int = DEFAULT_PORT) -> bool:
	close()
	var ep := ENetMultiplayerPeer.new()
	var err := ep.create_server(p, MAX_PEERS)
	if err != OK:
		return false
	peer = ep
	multiplayer.multiplayer_peer = peer
	is_host = true
	is_client = false
	my_slot = 0
	port = p
	peer_ids = []
	return true

func join_game(address: String = "127.0.0.1", p: int = DEFAULT_PORT) -> bool:
	close()
	var ep := ENetMultiplayerPeer.new()
	var err := ep.create_client(address, p)
	if err != OK:
		return false
	peer = ep
	multiplayer.multiplayer_peer = peer
	is_host = false
	is_client = true
	my_slot = -1
	port = p
	host_address = address
	return true

# Nach einem Abbruch denselben Host noch einmal anrufen
func rejoin() -> bool:
	return host_address != "" and join_game(host_address, port)

# Laufzeit hin und zurück in ms; am Host der schlechteste Mitspieler, -1 = niemand verbunden
func ping_ms() -> int:
	if peer == null:
		return -1
	var worst := -1
	for id in ([1] if is_client else peer_ids):
		if is_client and not is_connected_to_host():
			return -1
		var link := peer.get_peer(id)
		if link != null:
			worst = maxi(worst, int(link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
	return worst

func close() -> void:
	if peer != null:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_host = false
	is_client = false
	my_slot = -1
	peer_ids = []

func is_connected_to_host() -> bool:
	return is_client and peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func _on_peer_connected(id: int) -> void:
	if not is_host:
		return
	if not peer_ids.has(id):
		peer_ids.append(id)
	peer_joined.emit(id)

func _on_peer_disconnected(id: int) -> void:
	peer_ids.erase(id)
	if is_host:
		peer_left.emit(id)

func _on_connected_to_server() -> void:
	connected_to_server.emit()

func _on_connection_failed() -> void:
	close()
	connection_failed.emit()

func _on_server_disconnected() -> void:
	close()
	server_closed.emit()

# Client -> Host: Eingaben (Richtung, Block, gepufferte Kommandos)
@rpc("any_peer", "call_remote", "reliable")
func send_input(payload: Dictionary) -> void:
	if not is_host:
		return
	input_received.emit(multiplayer.get_remote_sender_id(), payload)

# Client -> Host: gewählte Figur
@rpc("any_peer", "call_remote", "reliable")
func hello(payload: Dictionary) -> void:
	if is_host:
		hello_received.emit(multiplayer.get_remote_sender_id(), payload)

# Host -> Alle Clients: gepackter Zustands-Snapshot. Darf verloren gehen, der nächste folgt
# nach 50 ms; so staut ein fehlendes Paket nicht alle späteren auf.
@rpc("authority", "call_remote", "unreliable_ordered")
func push_snapshot(packed: PackedByteArray, raw_size: int) -> void:
	if not is_client or raw_size <= 0 or raw_size > 1 << 20:
		return
	var snapshot = bytes_to_var(packed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD))
	if snapshot is Array:
		snapshot_received.emit(snapshot)

# Host -> Client: zugewiesener Kämpfer-Slot (0..11)
@rpc("authority", "call_remote", "reliable")
func receive_slot(fighter_id: int) -> void:
	if is_client:
		my_slot = fighter_id
		slot_assigned.emit(fighter_id)
