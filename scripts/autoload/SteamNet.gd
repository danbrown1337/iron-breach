extends Node
## Dual-Transport Co-op Network Manager (Steam P2P Lobbies via GodotSteam + ENet LAN Fallback).
## Automatically uses Steamworks P2P when GodotSteam is installed, and falls back to ENet UDP
## so 2-4 player co-op can be tested locally immediately in stock Godot 4.

signal lobby_ready(info: Dictionary)
signal lobby_failed(reason: String)
signal players_updated(players: Dictionary)
signal peer_disconnected_id(peer_id: int)
signal steam_status_changed(active: bool, persona: String)

const MAX_PLAYERS: int = 4
const DEFAULT_PORT: int = 27015
const STEAM_APP_ID: int = 480 # Spacewar dev AppID; replace with your Steam Direct AppID before release.

var steam_available: bool = false
var steam_singleton: Object = null
var steam_id: int = 0
var persona_name: String = "OPERATIVE"
var current_lobby_id: int = 0
var transport_mode: String = "SOLO" # "SOLO" | "STEAM_P2P" | "ENET"

# peer_id -> { "name": String, "steam_id": int, "ready": bool }
var players: Dictionary = {}


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_init_steam()


func _process(_delta: float) -> void:
	if steam_available and steam_singleton != null:
		steam_singleton.call("run_callbacks")


func _init_steam() -> void:
	if not Engine.has_singleton("Steam"):
		steam_available = false
		persona_name = OS.get_environment("USER").to_upper()
		if persona_name.is_empty():
			persona_name = "VANGUARD-%02d" % randi_range(10, 99)
		steam_status_changed.emit(false, persona_name)
		return

	steam_singleton = Engine.get_singleton("Steam")
	var init_resp: Dictionary = steam_singleton.call("steamInitEx", false, STEAM_APP_ID)
	if int(init_resp.get("status", 1)) == 0:
		steam_available = true
		steam_id = int(steam_singleton.call("getSteamID"))
		persona_name = str(steam_singleton.call("getPersonaName"))
		if steam_singleton.has_signal("lobby_created"):
			steam_singleton.connect("lobby_created", Callable(self, "_on_steam_lobby_created"))
		if steam_singleton.has_signal("lobby_joined"):
			steam_singleton.connect("lobby_joined", Callable(self, "_on_steam_lobby_joined"))
		if steam_singleton.has_signal("join_requested"):
			steam_singleton.connect("join_requested", Callable(self, "_on_steam_join_requested"))
		steam_status_changed.emit(true, persona_name)
	else:
		steam_available = false
		steam_status_changed.emit(false, persona_name)


func start_solo() -> void:
	close_session()
	transport_mode = "SOLO"
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players = {1: {"name": persona_name, "steam_id": steam_id, "ready": true}}
	players_updated.emit(players)
	lobby_ready.emit({"mode": "SOLO", "lobby_id": 0, "address": "local"})


func host_coop(port: int = DEFAULT_PORT) -> void:
	close_session()
	if steam_available and ClassDB.class_exists("SteamMultiplayerPeer"):
		transport_mode = "STEAM_P2P"
		# LOBBY_TYPE_FRIENDS_ONLY = 1, LOBBY_TYPE_PUBLIC = 2
		steam_singleton.call("createLobby", 2, MAX_PLAYERS)
		return

	# Clean ENet UDP fallback for instant local/LAN 2-4 player co-op testing
	transport_mode = "ENET"
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		lobby_failed.emit("Failed to host ENet server on port %d (err %d)" % [port, err])
		return
	multiplayer.multiplayer_peer = peer
	players = {1: {"name": persona_name, "steam_id": steam_id, "ready": true}}
	players_updated.emit(players)
	lobby_ready.emit({"mode": "ENET", "port": port, "address": "127.0.0.1:%d" % port})


func join_coop(target: String, port: int = DEFAULT_PORT) -> void:
	close_session()
	var cleaned := target.strip_edges()
	if steam_available and ClassDB.class_exists("SteamMultiplayerPeer") and cleaned.is_valid_int():
		transport_mode = "STEAM_P2P"
		steam_singleton.call("joinLobby", cleaned.to_int())
		return

	transport_mode = "ENET"
	var ip := cleaned if not cleaned.is_empty() else "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, port)
	if err != OK:
		lobby_failed.emit("Failed to connect to %s:%d (err %d)" % [ip, port, err])
		return
	multiplayer.multiplayer_peer = peer


func close_session() -> void:
	if steam_available and current_lobby_id != 0 and steam_singleton != null:
		steam_singleton.call("leaveLobby", current_lobby_id)
		current_lobby_id = 0
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	transport_mode = "SOLO"


func is_host() -> bool:
	return multiplayer.is_server()


func unlock_achievement(ach_id: String) -> void:
	if not steam_available or steam_singleton == null:
		return
	steam_singleton.call("setAchievement", ach_id)
	steam_singleton.call("storeStats")


func set_rich_presence(key: String, value: String) -> void:
	if not steam_available or steam_singleton == null:
		return
	steam_singleton.call("setRichPresence", key, value)


# --- Steamworks Callbacks (Active when GodotSteam GDExtension is installed) ---
func _on_steam_lobby_created(connect_code: int, lobby_id: int) -> void:
	if connect_code != 1:
		lobby_failed.emit("Steam createLobby failed (code %d)" % connect_code)
		return
	current_lobby_id = lobby_id
	steam_singleton.call("setLobbyData", lobby_id, "name", "%s's Breach" % persona_name)
	steam_singleton.call("setLobbyData", lobby_id, "game", "IRON_BREACH")
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	peer.call("create_host", 0)
	multiplayer.multiplayer_peer = peer
	players = {1: {"name": persona_name, "steam_id": steam_id, "ready": true}}
	players_updated.emit(players)
	lobby_ready.emit({"mode": "STEAM_P2P", "lobby_id": lobby_id})


func _on_steam_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if response != 1:
		lobby_failed.emit("Failed to join Steam lobby %d" % lobby_id)
		return
	current_lobby_id = lobby_id
	var owner_id: int = int(steam_singleton.call("getLobbyOwner", lobby_id))
	if owner_id == steam_id:
		return
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	peer.call("create_client", owner_id, 0)
	multiplayer.multiplayer_peer = peer
	lobby_ready.emit({"mode": "STEAM_P2P", "lobby_id": lobby_id})


func _on_steam_join_requested(lobby_id: int, _friend_id: int) -> void:
	join_coop(str(lobby_id))


# --- Godot High-Level Multiplayer Signals ---
func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_rpc_register_player.rpc_id(id, persona_name, steam_id)


func _on_connected_to_server() -> void:
	_rpc_register_player.rpc_id(1, persona_name, steam_id)
	lobby_ready.emit({"mode": transport_mode, "lobby_id": current_lobby_id})


func _on_connection_failed() -> void:
	lobby_failed.emit("Connection timed out or refused by host.")


func _on_server_disconnected() -> void:
	close_session()
	lobby_failed.emit("Host closed the session.")


func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	players_updated.emit(players)
	peer_disconnected_id.emit(id)


@rpc("any_peer", "reliable")
func _rpc_register_player(p_name: String, p_steam_id: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	players[sender] = {"name": p_name, "steam_id": p_steam_id, "ready": true}
	if multiplayer.is_server():
		_rpc_sync_roster.rpc(players)
	players_updated.emit(players)


@rpc("authority", "call_local", "reliable")
func _rpc_sync_roster(roster: Dictionary) -> void:
	players = roster
	players_updated.emit(players)
