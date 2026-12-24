# =============================================================================
# hero_card.gd — Вертикальная карточка героя (2×2 grid)
# Терминология: ярость/психика
# =============================================================================
extends Button

signal hero_selected(hero_data: Dictionary)

var hero_data: Dictionary = {}
var is_selected: bool = false

const CARD_SIZE       := Vector2(280, 360)
const PORTRAIT_HEIGHT := 240
const FS_INITIALS     := 96
const FS_NAME         := 22
const FS_TAG          := 14
const FS_TAGLINE      := 12

func _ready():
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	pressed.connect(_on_pressed)
	custom_minimum_size = CARD_SIZE
	pivot_offset = CARD_SIZE / 2.0

func setup(data: Dictionary):
	hero_data = data
	_build_card()

func _build_card():
	custom_minimum_size = CARD_SIZE
	pivot_offset = CARD_SIZE / 2.0
	_apply_normal_style()
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	text = ""

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	_build_portrait(vbox)
	_build_info(vbox)
	_make_children_ignore_mouse(self)

func _build_portrait(parent: VBoxContainer):
	var portrait_container := Control.new()
	portrait_container.custom_minimum_size = Vector2(0, PORTRAIT_HEIGHT)
	portrait_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_container.clip_contents = true
	parent.add_child(portrait_container)

	var hero_color: Color = hero_data.get("color", Color.GRAY)

	var portrait_bg := ColorRect.new()
	portrait_bg.color = hero_color.darkened(0.55)
	portrait_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_container.add_child(portrait_bg)

	var vignette := _create_vignette_overlay(hero_color)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_container.add_child(vignette)

	var portrait := BattleArt.art(hero_data.get("id", ""), hero_data.get("portrait_path", ""), true)
	if portrait:
		var portrait_tex := TextureRect.new()
		portrait_tex.texture = portrait
		portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_container.add_child(portrait_tex)
	else:
		_build_initials_placeholder(portrait_container, hero_color)

	var bottom_grad := _create_bottom_gradient()
	portrait_container.add_child(bottom_grad)

func _build_initials_placeholder(parent: Control, hero_color: Color):
	var glow := Label.new()
	glow.text = _get_initials(hero_data.get("name", "?"))
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glow.add_theme_font_size_override("font_size", FS_INITIALS)
	glow.add_theme_color_override("font_color", hero_color.lightened(0.3))
	glow.modulate.a = 0.4
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(glow)

	var initials := Label.new()
	initials.text = _get_initials(hero_data.get("name", "?"))
	initials.set_anchors_preset(Control.PRESET_FULL_RECT)
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initials.add_theme_font_size_override("font_size", FS_INITIALS)
	initials.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	initials.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	initials.add_theme_constant_override("shadow_offset_x", 3)
	initials.add_theme_constant_override("shadow_offset_y", 3)
	initials.add_theme_constant_override("shadow_outline_size", 5)
	initials.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(initials)

func _create_vignette_overlay(tint: Color) -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.0))
	grad.set_color(1, tint.darkened(0.7))
	grad.colors[1].a = 0.55

	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.5)
	grad_tex.fill_to = Vector2(1.0, 1.0)
	grad_tex.width = 256
	grad_tex.height = 256

	var rect := TextureRect.new()
	rect.texture = grad_tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect

func _create_bottom_gradient() -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.0))
	grad.set_color(1, Color(0, 0, 0, 0.95))

	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0, 0)
	grad_tex.fill_to = Vector2(0, 1)
	grad_tex.width = 8
	grad_tex.height = 64

	var rect := TextureRect.new()
	rect.texture = grad_tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.anchor_left = 0.0
	rect.anchor_right = 1.0
	rect.anchor_top = 1.0
	rect.anchor_bottom = 1.0
	rect.offset_top = -60
	rect.offset_bottom = 0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _build_info(parent: VBoxContainer):
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(margin)

	var info_vbox := VBoxContainer.new()
	info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vbox.add_theme_constant_override("separation", 8)
	info_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(info_vbox)

	var name_label := Label.new()
	name_label.text = hero_data.get("name", "Неизвестный").to_upper()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", FS_NAME)
	name_label.add_theme_color_override("font_color", GameData.COLOR_GOLD)
	name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.add_theme_constant_override("shadow_outline_size", 3)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_child(name_label)

	var tags_center := CenterContainer.new()
	tags_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_child(tags_center)

	var tags_hbox := HBoxContainer.new()
	tags_hbox.add_theme_constant_override("separation", 16)
	tags_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags_center.add_child(tags_hbox)

	var style_label := Label.new()
	style_label.text = "%s %s" % [
		_get_playstyle_icon(hero_data.get("playstyle", "")),
		hero_data.get("playstyle", "").to_upper()
	]
	style_label.add_theme_font_size_override("font_size", FS_TAG)
	style_label.add_theme_color_override("font_color", GameData.COLOR_TEXT_DESCRIPTION)
	style_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags_hbox.add_child(style_label)

	var hp_label := Label.new()
	hp_label.text = "🧠 %d" % hero_data.get("health", 30)
	hp_label.add_theme_font_size_override("font_size", FS_TAG)
	hp_label.add_theme_color_override("font_color", GameData.COLOR_HEALTH)
	hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags_hbox.add_child(hp_label)

	var tagline_text: String = hero_data.get("tagline", _make_tagline_from_playstyle())
	var tagline := Label.new()
	tagline.text = tagline_text
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", FS_TAGLINE)
	tagline.add_theme_color_override("font_color", Color(0.85, 0.9, 0.7, 0.7))
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_child(tagline)

func _make_tagline_from_playstyle() -> String:
	match hero_data.get("playstyle", "").to_lower():
		"агрессия":  return "«Бей первым, думай потом»"
		"контроль":  return "«Терпение — оружие сильных»"
		"рандом":    return "«Будь что будет»"
		"комбо":     return "«Один ход — и ты труп»"
		"мид-рэнж":  return "«Баланс во всём»"
		"поддержка": return "«Один за всех»"
		"защита":    return "«Несокрушим»"
		_: return ""

func _get_playstyle_icon(playstyle: String) -> String:
	match playstyle.to_lower():
		"агрессия":  return "⚔"
		"контроль":  return "🛡"
		"рандом":    return "🎲"
		"комбо":     return "⚡"
		"мид-рэнж":  return "⚖"
		"поддержка": return "💚"
		"защита":    return "🛡"
		_: return "🎯"

func _apply_normal_style():
	var hero_color: Color = hero_data.get("color", GameData.COLOR_PANEL_BORDER)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1a1a2e")
	style.border_color = hero_color.darkened(0.3)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	add_theme_stylebox_override("normal", style)

	var style_hover := style.duplicate()
	style_hover.border_color = hero_color.lightened(0.1)
	style_hover.border_width_left = 3
	style_hover.border_width_right = 3
	style_hover.border_width_top = 3
	style_hover.border_width_bottom = 3
	style_hover.shadow_color = hero_color
	style_hover.shadow_color.a = 0.4
	style_hover.shadow_size = 6
	style_hover.bg_color = Color("#1a1a2e").lightened(0.06)
	add_theme_stylebox_override("hover", style_hover)

	var style_pressed := style.duplicate()
	style_pressed.bg_color = Color("#0d0d1a")
	add_theme_stylebox_override("pressed", style_pressed)

func _apply_selected_style():
	var hero_color: Color = hero_data.get("color", GameData.COLOR_SELECTED_GLOW)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1a1a2e").lightened(0.08)
	style.border_color = hero_color.lightened(0.2)
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.shadow_color = hero_color
	style.shadow_color.a = 0.7
	style.shadow_size = 14
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	add_theme_stylebox_override("normal", style)
	add_theme_stylebox_override("hover", style)

func _on_mouse_entered():
	if is_selected: return
	create_tween().tween_property(self, "scale", Vector2(1.04, 1.04), 0.12).set_ease(Tween.EASE_OUT)

func _on_mouse_exited():
	if is_selected: return
	create_tween().tween_property(self, "scale", Vector2(1.0, 1.0), 0.12).set_ease(Tween.EASE_OUT)

func _on_pressed():
	hero_selected.emit(hero_data)

func set_selected(selected: bool):
	is_selected = selected
	if selected:
		_apply_selected_style()
		create_tween().tween_property(self, "scale", Vector2(1.05, 1.05), 0.15).set_ease(Tween.EASE_OUT)
		modulate = Color(1.1, 1.1, 1.0, 1.0)
	else:
		_apply_normal_style()
		create_tween().tween_property(self, "scale", Vector2(1.0, 1.0), 0.15).set_ease(Tween.EASE_OUT)
		modulate = Color(1, 1, 1, 1)

func _get_initials(full_name: String) -> String:
	var parts := full_name.split(" ")
	var result := ""
	for part in parts:
		if part.length() > 0:
			result += part[0]
	return result.to_upper()

func _make_children_ignore_mouse(node: Node):
	for child in node.get_children():
		if child is Control and child != self:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_make_children_ignore_mouse(child)
