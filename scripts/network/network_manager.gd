# =============================================================================
# network_manager.gd — ENet host/join и согласование LAN-комнаты
# Герой выбирается ДО лобби (в меню выбора героя), здесь только ник,
# готовность и явный старт матча хостом.
# =============================================================================
extends Node

signal status_changed(message: String)
signal lobby_updated(host_hero_id: String, guest_hero_id: String)      # совместимость
signal lobby_state_changed(state: Dictionary)                          # новый список комнаты
signal match_ready(host_hero: Dictionary, guest_hero: Dictionary, seed_value: int)
signal action_requested(actor_id: String, action: Dictionary)
signal action_received(actor_id: String, action: Dictionary)

const DEFAULT_PORT := 24567
var peer: ENetMultiplayerPeer
var server_hosting := false
var local_player_id := "player_1"
var local_hero_id := ""
var host_hero_id := ""
var guest_hero_id := ""
var local_nickname := ""
var host_nickname := ""
var guest_nickname := ""
var host_ready := false
var guest_ready := false
var match_seed := 0
var action_sequence := 0
var last_received_sequence := 0
var battle_registered := false
var pending_remote_actions: Array[Dictionary] = []

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# ---------------------------------------------------------------------------
# КОМНАТА
# ---------------------------------------------------------------------------
func host_game(hero_id: String, port: int = DEFAULT_PORT, nickname := "") -> Error:
	close_room()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(port, 2)
	if result != OK:
		status_changed.emit("Не удалось открыть порт %d (код %d)" % [port, result])
		return result
	multiplayer.multiplayer_peer = peer
	server_hosting = true
	local_player_id = "player_1"
	_reset_action_stream()
	_apply_local_profile(hero_id, nickname)
	host_hero_id = hero_id
	host_nickname = local_nickname
	host_ready = false
	guest_hero_id = ""
	guest_nickname = ""
	guest_ready = false
	status_changed.emit("Комната создана. Ожидаем подключение по порту %d" % port)
	_emit_lobby_state()
	return OK

func join_game(address: String, hero_id: String, port: int = DEFAULT_PORT, nickname := "") -> Error:
	close_room()
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_client(address.strip_edges(), port)
	if result != OK:
		status_changed.emit("Не удалось подключиться (код %d)" % result)
		return result
	multiplayer.multiplayer_peer = peer
	server_hosting = false
	local_player_id = "player_2"
	_reset_action_stream()
	_apply_local_profile(hero_id, nickname)
	host_ready = false
	guest_ready = false
	status_changed.emit("Подключаемся к %s:%d…" % [address, port])
	_emit_lobby_state()
	return OK

func _apply_local_profile(hero_id: String, nickname: String) -> void:
	local_hero_id = hero_id
	local_nickname = nickname.strip_edges()
	if local_nickname.is_empty():
		local_nickname = Profile.nickname if not Profile.nickname.is_empty() else "Игрок"

func close_room() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	peer = null
	server_hosting = false
	local_player_id = "player_1"
	host_hero_id = ""
	guest_hero_id = ""
	host_nickname = ""
	guest_nickname = ""
	host_ready = false
	guest_ready = false
	GameData.game_mode = "bot"
	GameData.network_hero = {}
	_reset_action_stream()

func _reset_action_stream() -> void:
	action_sequence = 0
	last_received_sequence = 0
	battle_registered = false
	pending_remote_actions.clear()

# ---------------------------------------------------------------------------
# СОСТОЯНИЕ КОМНАТЫ
# ---------------------------------------------------------------------------
func lobby_state() -> Dictionary:
	return {
		"host_nickname": host_nickname,
		"guest_nickname": guest_nickname,
		"host_hero": host_hero_id,
		"guest_hero": guest_hero_id,
		"host_ready": host_ready,
		"guest_ready": guest_ready,
		"connected": not guest_hero_id.is_empty() or not guest_nickname.is_empty(),
		"hosting": server_hosting,
		"local_id": local_player_id,
	}

func _emit_lobby_state() -> void:
	lobby_state_changed.emit(lobby_state())
	lobby_updated.emit(host_hero_id, guest_hero_id)

## Готовность можно менять только до старта матча.
func set_ready(value: bool) -> void:
	if server_hosting:
		host_ready = value
		_broadcast_state.rpc(lobby_state())
		_emit_lobby_state()
	else:
		guest_ready = value
		if multiplayer.multiplayer_peer == null:
			_emit_lobby_state()
			return
		_request_ready.rpc_id(1, value)
		_emit_lobby_state()

func can_start() -> bool:
	if not server_hosting:
		return false
	var guest_present := not guest_hero_id.is_empty() or not guest_nickname.is_empty()
	return guest_present and host_ready and guest_ready

func start_match() -> void:
	if not can_start():
		status_changed.emit("Нужно дождаться второго игрока и готовности обоих.")
		return
	match_seed = int(Time.get_unix_time_from_system()) ^ randi()
	_broadcast_lobby.rpc(host_hero_id, guest_hero_id)
	_send_match_start.rpc(host_hero_id, guest_hero_id, match_seed)
	_emit_match_ready(host_hero_id, guest_hero_id, match_seed)

func nickname_for(player_id: String) -> String:
	if player_id == "player_1":
		return host_nickname
	if player_id == "player_2":
		return guest_nickname
	return ""

# ---------------------------------------------------------------------------
# ПОДКЛЮЧЕНИЕ
# ---------------------------------------------------------------------------
func _on_peer_connected(_id: int) -> void:
	if not server_hosting:
		return
	status_changed.emit("Игрок подключился. Ждём его ник и выбор героя…")
	_broadcast_state.rpc(lobby_state())

func _on_peer_disconnected(_id: int) -> void:
	if not server_hosting:
		return
	guest_hero_id = ""
	guest_nickname = ""
	guest_ready = false
	status_changed.emit("Игрок отключился. Комната снова ожидает подключения.")
	_broadcast_state.rpc(lobby_state())
	_emit_lobby_state()

func _on_connected_to_server() -> void:
	status_changed.emit("Подключено. Отправляем профиль хосту…")
	_submit_profile.rpc_id(1, local_nickname, local_hero_id)

func _on_connection_failed() -> void:
	status_changed.emit("Подключение не удалось. Проверьте IP, порт и доступ RadminVPN.")

func _on_server_disconnected() -> void:
	status_changed.emit("Хост отключился.")
	close_room()

@rpc("any_peer", "call_remote", "reliable")
func _submit_profile(nickname: String, hero_id: String) -> void:
	if not server_hosting or multiplayer.get_remote_sender_id() == 1:
		return
	if _find_hero(hero_id).is_empty():
		status_changed.emit("Гость пришёл с неизвестным героем.")
		return
	var clean := nickname.strip_edges()
	guest_nickname = clean if not clean.is_empty() else "Игрок 2"
	guest_hero_id = hero_id
	guest_ready = false
	_broadcast_state.rpc(lobby_state())
	_emit_lobby_state()

@rpc("any_peer", "call_remote", "reliable")
func _request_ready(value: bool) -> void:
	if not server_hosting:
		return
	guest_ready = value
	_broadcast_state.rpc(lobby_state())
	_emit_lobby_state()

@rpc("authority", "call_remote", "reliable")
func _broadcast_state(state: Dictionary) -> void:
	host_nickname = String(state.get("host_nickname", host_nickname))
	guest_nickname = String(state.get("guest_nickname", guest_nickname))
	host_hero_id = String(state.get("host_hero", host_hero_id))
	guest_hero_id = String(state.get("guest_hero", guest_hero_id))
	host_ready = bool(state.get("host_ready", host_ready))
	guest_ready = bool(state.get("guest_ready", guest_ready))
	_emit_lobby_state()

@rpc("authority", "call_remote", "reliable")
func _broadcast_lobby(new_host_hero_id: String, new_guest_hero_id: String) -> void:
	host_hero_id = new_host_hero_id
	guest_hero_id = new_guest_hero_id
	_emit_lobby_state()

@rpc("authority", "call_remote", "reliable")
func _send_match_start(new_host_hero_id: String, new_guest_hero_id: String, seed_value: int) -> void:
	match_seed = seed_value
	_emit_match_ready(new_host_hero_id, new_guest_hero_id, seed_value)

func _emit_match_ready(new_host_hero_id: String, new_guest_hero_id: String, seed_value: int) -> void:
	host_hero_id = new_host_hero_id
	guest_hero_id = new_guest_hero_id
	var first := _find_hero(host_hero_id)
	var second := _find_hero(guest_hero_id)
	if first.is_empty() or second.is_empty():
		status_changed.emit("Не удалось определить героев игроков.")
		return
	GameData.network_hero = first if local_player_id == "player_1" else second
	GameData.selected_hero = GameData.network_hero
	GameData.game_mode = "network"
	status_changed.emit("Матч начинается…")
	match_ready.emit(first, second, seed_value)

func _find_hero(hero_id: String) -> Dictionary:
	for hero in GameData.heroes:
		if String(hero.get("id", "")) == hero_id:
			return hero
	return {}

# ---------------------------------------------------------------------------
# КОМАНДЫ БОЯ
# ---------------------------------------------------------------------------
func dispatch_action(action: Dictionary) -> void:
	if server_hosting:
		action_requested.emit("player_1", action)
	else:
		if multiplayer.multiplayer_peer == null:
			status_changed.emit("Комната отключена. Действие не отправлено.")
			return
		_request_action.rpc_id(1, action)

@rpc("any_peer", "call_remote", "reliable")
func _request_action(action: Dictionary) -> void:
	if not server_hosting:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id == 1 or multiplayer.get_peers().find(sender_id) < 0:
		return
	action_requested.emit("player_2", action)

func commit_action(actor_id: String, action: Dictionary) -> void:
	if not server_hosting or actor_id not in ["player_1", "player_2"]:
		return
	action_sequence += 1
	_broadcast_action.rpc(action_sequence, actor_id, action)

@rpc("authority", "call_remote", "reliable")
func _broadcast_action(sequence: int, actor_id: String, action: Dictionary) -> void:
	if sequence != last_received_sequence + 1:
		status_changed.emit("Нарушен порядок сетевых команд. Состояние боя может отличаться.")
		return
	last_received_sequence = sequence
	if battle_registered:
		action_received.emit(actor_id, action)
	else:
		pending_remote_actions.append({"actor_id": actor_id, "action": action})

func register_battle_controller() -> void:
	battle_registered = true
	for pending in pending_remote_actions:
		action_received.emit(String(pending.get("actor_id", "")), pending.get("action", {}))
	pending_remote_actions.clear()
