# =============================================================================
# multiplayer_lobby.gd — Комната LAN: список игроков, готовность, старт хостом.
# Герой выбирается до входа в лобби (меню выбора героя), здесь только ник,
# готовность и запуск матча.
# =============================================================================
extends Control

const COLOR_PANEL := Color("#191420d9")
const COLOR_BORDER := Color("#a5d631")
const COLOR_TEXT := Color("#f5e6c8")
const COLOR_DIM := Color("#9d9482")
const COLOR_READY := Color("#b6ff5e")
const COLOR_WAIT := Color("#ffb15e")

var address_input: LineEdit
var port_input: SpinBox
var nickname_input: LineEdit
var status_label: Label
var hint_label: Label
var host_row: Label
var guest_row: Label
var ready_button: Button
var start_button: Button
var host_button: Button
var join_button: Button
var hero_label: Label

var _local_ready := false

func _ready() -> void:
	AudioManager.set_context("menu")
	_pick_hero()
	_build_ui()
	NetworkManager.status_changed.connect(_on_status_changed)
	NetworkManager.lobby_state_changed.connect(_on_lobby_state)
	NetworkManager.match_ready.connect(_on_match_ready)
	_on_lobby_state(NetworkManager.lobby_state())

# ---------------------------------------------------------------------------
## Герой уже выбран до лобби. Если сцена открыта напрямую — берём первого.
func _pick_hero() -> void:
	if GameData.selected_hero.is_empty() and not GameData.heroes.is_empty():
		GameData.selected_hero = GameData.heroes[0]
	GameData.game_mode = "network"

func _hero_id() -> String:
	return String(GameData.selected_hero.get("id", ""))

func _hero_name(hero_id: String) -> String:
	if hero_id.is_empty():
		return "—"
	for hero in GameData.heroes:
		if String(hero.get("id", "")) == hero_id:
			return String(hero.get("name", hero_id))
	return hero_id

# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------
func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("#17131b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)

	var title := _label("КОМНАТА", 30, COLOR_READY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)

	hero_label = _label("", 17, COLOR_TEXT)
	hero_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(hero_label)

	layout.add_child(_separator())

	nickname_input = LineEdit.new()
	nickname_input.text = Profile.nickname
	nickname_input.placeholder_text = "Ваш ник"
	nickname_input.max_length = 20
	nickname_input.custom_minimum_size.y = 42
	nickname_input.text_submitted.connect(func(_t): _save_nickname())
	nickname_input.focus_exited.connect(_save_nickname)
	layout.add_child(_labelled("Ник игрока", nickname_input))

	# Подключение — нужно только до входа в комнату.
	var connection := VBoxContainer.new()
	connection.add_theme_constant_override("separation", 10)
	layout.add_child(connection)
	address_input = LineEdit.new()
	address_input.text = "127.0.0.1"
	address_input.placeholder_text = "IP хоста, например 26.x.x.x из RadminVPN"
	address_input.custom_minimum_size.y = 42
	connection.add_child(_labelled("IP хоста", address_input))
	port_input = SpinBox.new()
	port_input.min_value = 1024
	port_input.max_value = 65535
	port_input.value = NetworkManager.DEFAULT_PORT
	port_input.custom_minimum_size.y = 42
	connection.add_child(_labelled("Порт комнаты", port_input))
	var connect_row := HBoxContainer.new()
	connect_row.add_theme_constant_override("separation", 12)
	host_button = _button("Создать комнату")
	host_button.pressed.connect(func(): NetworkManager.host_game(_hero_id(), int(port_input.value), Profile.nickname))
	connect_row.add_child(host_button)
	join_button = _button("Подключиться")
	join_button.pressed.connect(func(): NetworkManager.join_game(address_input.text, _hero_id(), int(port_input.value), Profile.nickname))
	connect_row.add_child(join_button)
	connection.add_child(connect_row)

	layout.add_child(_separator())

	host_row = _player_row("Хост", true)
	layout.add_child(host_row)
	guest_row = _player_row("Гость", false)
	layout.add_child(guest_row)

	hint_label = _label("", 15, COLOR_WAIT)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(hint_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	layout.add_child(actions)
	ready_button = _button("Готов")
	ready_button.toggle_mode = true
	ready_button.pressed.connect(_on_ready_pressed)
	actions.add_child(ready_button)
	start_button = _button("Начать игру")
	start_button.disabled = true
	start_button.pressed.connect(func(): NetworkManager.start_match())
	actions.add_child(start_button)
	var leave_button := _button("Выйти")
	leave_button.pressed.connect(_on_back_pressed)
	actions.add_child(leave_button)

	status_label = _label(_local_address_text(), 14, COLOR_DIM)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(status_label)

# --- маленькие помощники оформления ---
func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	return button

func _player_row(role: String, host: bool) -> Label:
	var label := _label("", 18, COLOR_TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_meta("role", role)
	label.set_meta("is_host", host)
	return label

func _labelled(label_text: String, control: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(_label(label_text, 15, COLOR_DIM))
	box.add_child(control)
	return box

# ---------------------------------------------------------------------------
# ОБНОВЛЕНИЕ СОСТОЯНИЯ
# ---------------------------------------------------------------------------
func _on_lobby_state(state: Dictionary) -> void:
	var hosting := bool(state.get("hosting", NetworkManager.server_hosting))
	var my_hero := _hero_id()
	hero_label.text = "Ваш герой: %s   ·   Ник: %s" % [_hero_name(my_hero), Profile.nickname if not Profile.nickname.is_empty() else "не задан"]
	var host_name := String(state.get("host_nickname", ""))
	var guest_name := String(state.get("guest_nickname", ""))
	var host_hero := String(state.get("host_hero", ""))
	var guest_hero := String(state.get("guest_hero", ""))
	var host_ready := bool(state.get("host_ready", false))
	var guest_ready := bool(state.get("guest_ready", false))
	var connected := bool(state.get("connected", false))

	host_row.text = "ХОСТ      %s   ·   %s   ·   %s" % [
		host_name if not host_name.is_empty() else "вы",
		_hero_name(host_hero if not host_hero.is_empty() else (my_hero if hosting else "")),
		"ГОТОВ" if host_ready else "не готов"]
	host_row.add_theme_color_override("font_color", COLOR_READY if host_ready else COLOR_TEXT)
	guest_row.text = "ГОСТЬ     %s   ·   %s   ·   %s" % [
		guest_name if not guest_name.is_empty() else "ожидание игрока…",
		_hero_name(guest_hero),
		"ГОТОВ" if guest_ready else ("не готов" if connected else "—")]
	guest_row.add_theme_color_override("font_color", COLOR_READY if guest_ready else COLOR_DIM)

	var in_room := hosting or bool(state.get("local_id", "player_1") == "player_2" and connected) or connected
	host_button.disabled = in_room
	join_button.disabled = in_room

	var my_ready := host_ready if hosting else guest_ready
	_local_ready = my_ready
	ready_button.button_pressed = my_ready
	ready_button.text = "Готов ✓" if my_ready else "Готов"
	ready_button.disabled = not connected
	start_button.disabled = not NetworkManager.can_start()

	if not connected:
		if hosting:
			hint_label.text = "Ожидаем второго игрока. Он должен быть в той же сети или RadminVPN."
		else:
			hint_label.text = "Создайте комнату или подключитесь по IP хоста."
	elif hosting and not NetworkManager.can_start():
		hint_label.text = "Оба игрока должны нажать «Готов», после этого можно начать игру."
	else:
		hint_label.text = ""

func _on_status_changed(message: String) -> void:
	status_label.text = message + "\n" + _local_address_text()

func _on_ready_pressed() -> void:
	_local_ready = not _local_ready
	NetworkManager.set_ready(_local_ready)

func _save_nickname() -> void:
	var value := nickname_input.text.strip_edges()
	if value.is_empty():
		return
	Profile.set_nickname(value)
	nickname_input.text = Profile.nickname
	_on_lobby_state(NetworkManager.lobby_state())

func _on_match_ready(_host_hero: Dictionary, _guest_hero: Dictionary, _seed_value: int) -> void:
	get_tree().change_scene_to_file("res://scenes/battle/battle.tscn")

func _local_address_text() -> String:
	var found: Array[String] = []
	for address in IP.get_local_addresses():
		var value := String(address)
		if value.begins_with("10.") or value.begins_with("192.168.") or value.begins_with("172.") or value.begins_with("26."):
			found.append(value)
	if found.is_empty():
		return "Подсказка: разрешите игру в брандмауэре и проверьте IP интерфейса RadminVPN."
	return "Адреса этого компьютера: " + ", ".join(found)

func _on_back_pressed() -> void:
	NetworkManager.close_room()
	GameData.game_mode = "bot"
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
