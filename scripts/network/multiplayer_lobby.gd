# =============================================================================
# multiplayer_lobby.gd — Интерфейс LAN-комнаты по ENet
# =============================================================================
extends Control

var hero_picker: OptionButton
var address_input: LineEdit
var port_input: SpinBox
var status_label: Label
var lobby_label: Label

func _ready() -> void:
	_build_ui()
	NetworkManager.status_changed.connect(_on_status_changed)
	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.match_ready.connect(_on_match_ready)

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("#17131b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 650)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#2c242a")
	style.border_color = Color("#a5d631")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "ЛОКАЛЬНАЯ КОМНАТА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#c3f25a"))
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Хост создаёт комнату, второй игрок подключается по IP RadminVPN и порту."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(subtitle)
	hero_picker = OptionButton.new()
	hero_picker.custom_minimum_size.y = 46
	for hero in GameData.heroes:
		hero_picker.add_item(String(hero.get("name", "Безымянный")))
		hero_picker.set_item_metadata(hero_picker.item_count - 1, String(hero.get("id", "")))
	layout.add_child(_labelled("Ваш герой", hero_picker))
	address_input = LineEdit.new()
	address_input.text = "127.0.0.1"
	address_input.placeholder_text = "IP хоста, например 26.x.x.x из RadminVPN"
	address_input.custom_minimum_size.y = 42
	layout.add_child(_labelled("IP хоста", address_input))
	port_input = SpinBox.new()
	port_input.min_value = 1024
	port_input.max_value = 65535
	port_input.value = NetworkManager.DEFAULT_PORT
	port_input.custom_minimum_size.y = 42
	layout.add_child(_labelled("Порт комнаты", port_input))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	var host_button := Button.new()
	host_button.text = "Создать комнату"
	host_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_button.custom_minimum_size.y = 52
	host_button.pressed.connect(_on_host_pressed)
	buttons.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "Подключиться"
	join_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_button.custom_minimum_size.y = 52
	join_button.pressed.connect(_on_join_pressed)
	buttons.add_child(join_button)
	layout.add_child(buttons)
	lobby_label = Label.new()
	lobby_label.text = "В комнате пока никого нет."
	lobby_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(lobby_label)
	status_label = Label.new()
	status_label.text = _local_address_text()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("#d9c89c"))
	layout.add_child(status_label)
	var back := Button.new()
	back.text = "Назад"
	back.custom_minimum_size.y = 42
	back.pressed.connect(_on_back_pressed)
	layout.add_child(back)

func _labelled(label_text: String, control: Control) -> Control:
	var box := VBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.add_theme_color_override("font_color", Color("#d9c89c"))
	box.add_child(label)
	box.add_child(control)
	return box

func _selected_hero_id() -> String:
	if hero_picker.item_count == 0: return ""
	return String(hero_picker.get_item_metadata(hero_picker.selected))

func _on_host_pressed() -> void:
	NetworkManager.host_game(_selected_hero_id(), int(port_input.value))

func _on_join_pressed() -> void:
	NetworkManager.join_game(address_input.text, _selected_hero_id(), int(port_input.value))

func _on_status_changed(message: String) -> void:
	status_label.text = message + "\n" + _local_address_text()

func _on_lobby_updated(host_id: String, guest_id: String) -> void:
	var host_name := _hero_name(host_id)
	var guest_name := _hero_name(guest_id) if not guest_id.is_empty() else "Ожидание игрока…"
	lobby_label.text = "Хост: %s\nИгрок: %s" % [host_name, guest_name]

func _on_match_ready(_host_hero: Dictionary, _guest_hero: Dictionary, _seed_value: int) -> void:
	get_tree().change_scene_to_file("res://scenes/battle/battle.tscn")

func _hero_name(hero_id: String) -> String:
	for hero in GameData.heroes:
		if String(hero.get("id", "")) == hero_id:
			return String(hero.get("name", hero_id))
	return hero_id if not hero_id.is_empty() else "—"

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
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
