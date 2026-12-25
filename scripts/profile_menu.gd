# =============================================================================
# profile_menu.gd — Экран профиля: ник, общая статистика, статистика по героям.
# Данные берутся из автолоада Profile (user://profile.cfg), в сеть не уходят.
# =============================================================================
extends Control

const COLOR_BG := Color("#17131b")
const COLOR_PANEL := Color("#191420e6")
const COLOR_BORDER := Color("#a5d631")
const COLOR_TEXT := Color("#f5e6c8")
const COLOR_DIM := Color("#9d9482")
const COLOR_WIN := Color("#b6ff5e")
const COLOR_LOSS := Color("#ff6b5e")

var nickname_input: LineEdit
var summary_label: Label
var heroes_box: VBoxContainer
var reset_confirm: Control

func _ready() -> void:
	AudioManager.set_context("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()

# ---------------------------------------------------------------------------
func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 38
	style.content_margin_right = 38
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	panel.add_child(layout)

	var title := _label("ПРОФИЛЬ ИГРОКА", 32, COLOR_WIN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)

	# --- ник ---
	var nick_row := HBoxContainer.new()
	nick_row.add_theme_constant_override("separation", 12)
	layout.add_child(nick_row)
	nickname_input = LineEdit.new()
	nickname_input.text = Profile.nickname
	nickname_input.placeholder_text = "Ваш ник"
	nickname_input.max_length = 20
	nickname_input.custom_minimum_size = Vector2(0, 44)
	nickname_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nickname_input.add_theme_font_size_override("font_size", 19)
	nickname_input.text_submitted.connect(func(_t): _save_nickname())
	nick_row.add_child(nickname_input)
	var save_button := _button("СОХРАНИТЬ НИК")
	save_button.custom_minimum_size.x = 220
	save_button.pressed.connect(_save_nickname)
	nick_row.add_child(save_button)

	layout.add_child(_separator())

	# --- общая статистика ---
	summary_label = _label("", 20, COLOR_TEXT)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(summary_label)

	layout.add_child(_separator())

	var heroes_title := _label("ПО ГЕРОЯМ", 17, COLOR_DIM)
	layout.add_child(heroes_title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)

	heroes_box = VBoxContainer.new()
	heroes_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heroes_box.add_theme_constant_override("separation", 6)
	scroll.add_child(heroes_box)

	# --- кнопки ---
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	layout.add_child(buttons)
	var reset_button := _button("СБРОСИТЬ СТАТИСТИКУ")
	reset_button.add_theme_color_override("font_color", COLOR_LOSS)
	reset_button.pressed.connect(_ask_reset)
	buttons.add_child(reset_button)
	var back_button := _button("НАЗАД")
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	buttons.add_child(back_button)

# --- помощники ---
func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	return button

func _separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep

# ---------------------------------------------------------------------------
func _refresh() -> void:
	summary_label.text = "Матчей: %d   ·   Побед: %d   ·   Поражений: %d   ·   Ничьих: %d   ·   Винрейт: %d%%" % [
		Profile.matches, Profile.wins, Profile.losses, Profile.draws, int(round(Profile.winrate()))]
	for child in heroes_box.get_children():
		child.queue_free()
	var rows: Array[Dictionary] = []
	for hero in GameData.heroes:
		var hero_id := String(hero.get("id", ""))
		var stats := Profile.hero_stats(hero_id)
		rows.append({
			"id": hero_id,
			"name": String(hero.get("name", hero_id)),
			"matches": int(stats.get("matches", 0)),
			"wins": int(stats.get("wins", 0)),
			"losses": int(stats.get("losses", 0)),
		})
	rows.sort_custom(func(a, b): return int(a["matches"]) > int(b["matches"]))
	for row in rows:
		heroes_box.add_child(_hero_row(row))

func _hero_row(row: Dictionary) -> Control:
	var played := int(row["matches"])
	var color := COLOR_DIM
	if played > 0:
		var rate := float(row["wins"]) / float(played)
		color = COLOR_WIN if rate >= 0.5 else COLOR_LOSS
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	var name_label := _label(String(row["name"]), 17, color)
	name_label.custom_minimum_size.x = 320
	line.add_child(name_label)
	var stats_text := "не играл" if played == 0 else "%d игр   ·   %dW / %dL   ·   %d%%" % [
		played, int(row["wins"]), int(row["losses"]),
		int(round(float(row["wins"]) / float(played) * 100.0))]
	var stats_label := _label(stats_text, 16, color)
	line.add_child(stats_label)
	return line

func _save_nickname() -> void:
	Profile.set_nickname(nickname_input.text)
	nickname_input.text = Profile.nickname
	_refresh()

func _ask_reset() -> void:
	if reset_confirm != null:
		return
	reset_confirm = ColorRect.new()
	reset_confirm.color = Color(0, 0, 0, 0.7)
	reset_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(reset_confirm)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reset_confirm.add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#191420f5")
	style.border_color = COLOR_LOSS
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var question := _label("Сбросить всю статистику?", 22, COLOR_TEXT)
	box.add_child(question)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var yes := _button("ДА, СБРОСИТЬ")
	yes.pressed.connect(func():
		Profile.reset_stats()
		_refresh()
		reset_confirm.queue_free()
		reset_confirm = null)
	row.add_child(yes)
	var no := _button("ОТМЕНА")
	no.pressed.connect(func():
		reset_confirm.queue_free()
		reset_confirm = null)
	row.add_child(no)
