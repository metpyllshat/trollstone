# =============================================================================
# settings_menu.gd — Экран настроек Троллстоун
# Стилизован под общий постапок-токсик-вайб.
# =============================================================================
extends Control

# ---------------------------------------------------------------------------
# ПУТИ К АССЕТАМ
# ---------------------------------------------------------------------------
const PATH_BG         = "res://assets/ui/backgrounds/main_menu.png"
const PATH_BTN_BACK   = "res://assets/ui/buttons/btn_back.png"

# ---------------------------------------------------------------------------
# ЦВЕТА (дублируем для удобства, берём из GameData где можно)
# ---------------------------------------------------------------------------
const COLOR_TOXIC_GREEN     := Color(0.7, 0.95, 0.2, 1.0)
const COLOR_TOXIC_GREEN_DIM := Color(0.5, 0.8, 0.2, 0.7)
const COLOR_GOLD            := Color("#d4af37")
const COLOR_GOLD_HOVER      := Color("#f4d03f")
const COLOR_TEXT_LIGHT       := Color("#f5e6c8")
const COLOR_TEXT_DIM         := Color(0.7, 0.8, 0.6, 0.6)
const COLOR_BG_DARK          := Color("#0d0d1a")
const COLOR_PANEL_BG         := Color(0, 0, 0, 0.55)
const COLOR_PANEL_BORDER     := Color("#1a3a2a")
const COLOR_SLIDER_BG        := Color("#1a1a2e")
const COLOR_SLIDER_FILL      := Color(0.4, 0.85, 0.15, 1.0)
const COLOR_SLIDER_GRABBER   := Color(0.7, 1.0, 0.2, 1.0)

# ---------------------------------------------------------------------------
# ССЫЛКИ НА ВИДЖЕТЫ
# ---------------------------------------------------------------------------
var slider_master: HSlider
var slider_music:  HSlider
var slider_sfx:    HSlider
var label_master_val: Label
var label_music_val:  Label
var label_sfx_val:    Label

var option_resolution: OptionButton
var check_fullscreen:  CheckBox
var check_mute:        CheckBox

var _glow_shader: Shader = null

# ---------------------------------------------------------------------------
# LIFECYCLE
# ---------------------------------------------------------------------------
func _ready() -> void:
	AudioManager.set_context("menu")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_sync_from_settings()

# ---------------------------------------------------------------------------
# ПОСТРОЕНИЕ UI
# ---------------------------------------------------------------------------
func _build_ui() -> void:
	_build_background()
	_build_header()
	_build_content_panel()
	_build_footer()

# ---------------------------------------------------------------------------
# ФОН
# ---------------------------------------------------------------------------
func _build_background() -> void:
	var bg_color := ColorRect.new()
	bg_color.color = COLOR_BG_DARK
	bg_color.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_color)

	if ResourceLoader.exists(PATH_BG):
		var bg_tex := TextureRect.new()
		bg_tex.texture      = load(PATH_BG)
		bg_tex.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.modulate = Color(0.4, 0.4, 0.4, 0.6)  # приглушаем фон
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.65)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

# ---------------------------------------------------------------------------
# ШАПКА
# ---------------------------------------------------------------------------
func _build_header() -> void:
	var header := PanelContainer.new()
	header.anchor_right  = 1.0
	header.offset_bottom = 80

	var s := StyleBoxFlat.new()
	s.bg_color              = Color(0, 0, 0, 0.6)
	s.border_color          = COLOR_PANEL_BORDER
	s.border_width_bottom   = 2
	s.content_margin_left   = 30
	s.content_margin_right  = 30
	s.content_margin_top    = 15
	s.content_margin_bottom = 15
	header.add_theme_stylebox_override("panel", s)
	add_child(header)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(hbox)

	var icon_lbl := Label.new()
	icon_lbl.text = "⚙"
	icon_lbl.add_theme_font_size_override("font_size", 36)
	icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_lbl)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(gap)

	var title := Label.new()
	title.text = "НАСТРОЙКИ"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.add_theme_constant_override("shadow_outline_size", 3)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(title)

# ---------------------------------------------------------------------------
# КОНТЕНТ — ЦЕНТРАЛЬНАЯ ПАНЕЛЬ
# ---------------------------------------------------------------------------
func _build_content_panel() -> void:
	var center := CenterContainer.new()
	center.anchor_right  = 1.0
	center.anchor_bottom = 1.0
	center.offset_top    = 80
	center.offset_bottom = -80
	center.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 0)

	var ps := StyleBoxFlat.new()
	ps.bg_color                   = Color(0, 0, 0, 0.7)
	ps.border_color               = COLOR_PANEL_BORDER
	ps.border_width_left          = 2
	ps.border_width_right         = 2
	ps.border_width_top           = 2
	ps.border_width_bottom        = 2
	ps.corner_radius_top_left     = 12
	ps.corner_radius_top_right    = 12
	ps.corner_radius_bottom_left  = 12
	ps.corner_radius_bottom_right = 12
	ps.content_margin_left        = 40
	ps.content_margin_right       = 40
	ps.content_margin_top         = 30
	ps.content_margin_bottom      = 30
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# ========== АУДИО ==========
	_add_section_header(vbox, "☣  ЗВУК")
	_add_separator(vbox)

	var audio_grid := _make_settings_grid()
	vbox.add_child(audio_grid)

	# Master
	var master_result := _add_volume_row(audio_grid, "Общая громкость", Settings.master_volume)
	slider_master    = master_result[0]
	label_master_val = master_result[1]
	slider_master.value_changed.connect(_on_master_changed)

	# Music
	var music_result := _add_volume_row(audio_grid, "Музыка", Settings.music_volume)
	slider_music    = music_result[0]
	label_music_val = music_result[1]
	slider_music.value_changed.connect(_on_music_changed)

	# SFX
	var sfx_result := _add_volume_row(audio_grid, "Эффекты", Settings.sfx_volume)
	slider_sfx    = sfx_result[0]
	label_sfx_val = sfx_result[1]
	slider_sfx.value_changed.connect(_on_sfx_changed)

	# Полное заглушение
	_add_setting_label(audio_grid, "Выключить звук")
	check_mute = CheckBox.new()
	check_mute.text = "  Без звука"
	check_mute.button_pressed = Settings.muted
	check_mute.add_theme_font_size_override("font_size", 16)
	check_mute.add_theme_color_override("font_color", COLOR_TEXT_LIGHT)
	check_mute.toggled.connect(_on_mute_toggled)
	audio_grid.add_child(check_mute)
	var mute_spacer := Control.new()
	mute_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	audio_grid.add_child(mute_spacer)

	# Отступ между секциями
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	# ========== ВИДЕО ==========
	_add_section_header(vbox, "🖥  ВИДЕО")
	_add_separator(vbox)

	var video_grid := _make_settings_grid()
	vbox.add_child(video_grid)

	# Разрешение
	_add_setting_label(video_grid, "Разрешение")

	option_resolution = OptionButton.new()
	option_resolution.custom_minimum_size = Vector2(280, 40)
	_style_option_button(option_resolution)
	for i in range(Settings.RESOLUTIONS.size()):
		option_resolution.add_item(Settings.get_resolution_string(i), i)
	option_resolution.selected = Settings.resolution_index
	option_resolution.item_selected.connect(_on_resolution_selected)
	video_grid.add_child(option_resolution)

	# пустая ячейка для value_label (нет нужды)
	var empty := Control.new()
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video_grid.add_child(empty)

	# Полный экран
	_add_setting_label(video_grid, "Полный экран")

	check_fullscreen = CheckBox.new()
	check_fullscreen.text = "  Включить"
	check_fullscreen.button_pressed = Settings.fullscreen
	check_fullscreen.add_theme_font_size_override("font_size", 16)
	check_fullscreen.add_theme_color_override("font_color", COLOR_TEXT_LIGHT)
	check_fullscreen.toggled.connect(_on_fullscreen_toggled)
	video_grid.add_child(check_fullscreen)

	var empty2 := Control.new()
	empty2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video_grid.add_child(empty2)

# ---------------------------------------------------------------------------
# ПОДВАЛ
# ---------------------------------------------------------------------------
func _build_footer() -> void:
	var footer := Control.new()
	footer.anchor_left   = 0.0
	footer.anchor_right  = 1.0
	footer.anchor_top    = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_top    = -80
	add_child(footer)

	var line := ColorRect.new()
	line.color         = COLOR_PANEL_BORDER
	line.anchor_right  = 1.0
	line.offset_bottom = 2
	line.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	footer.add_child(line)

	# Кнопка «Назад»
	var btn_back := _make_footer_button(PATH_BTN_BACK, "← НАЗАД")
	btn_back.anchor_left   = 0.0
	btn_back.anchor_right  = 0.0
	btn_back.anchor_top    = 0.5
	btn_back.anchor_bottom = 0.5
	btn_back.offset_left   = 30
	btn_back.offset_right  = 230
	btn_back.offset_top    = -28
	btn_back.offset_bottom = 28
	btn_back.pressed.connect(_on_back_pressed)
	footer.add_child(btn_back)

	# Кнопка «Применить»
	var btn_apply := _make_footer_button("", "  ПРИМЕНИТЬ  ")
	btn_apply.anchor_left   = 1.0
	btn_apply.anchor_right  = 1.0
	btn_apply.anchor_top    = 0.5
	btn_apply.anchor_bottom = 0.5
	btn_apply.offset_left   = -270
	btn_apply.offset_right  = -30
	btn_apply.offset_top    = -28
	btn_apply.offset_bottom = 28
	btn_apply.pressed.connect(_on_apply_pressed)
	footer.add_child(btn_apply)

# ---------------------------------------------------------------------------
# СИНХРОНИЗАЦИЯ UI ← Settings
# ---------------------------------------------------------------------------
func _sync_from_settings() -> void:
	slider_master.value = Settings.master_volume
	slider_music.value  = Settings.music_volume
	slider_sfx.value    = Settings.sfx_volume
	label_master_val.text = "%d%%" % int(Settings.master_volume * 100)
	label_music_val.text  = "%d%%" % int(Settings.music_volume * 100)
	label_sfx_val.text    = "%d%%" % int(Settings.sfx_volume * 100)
	option_resolution.selected    = Settings.resolution_index
	check_fullscreen.button_pressed = Settings.fullscreen

# ---------------------------------------------------------------------------
# ОБРАБОТЧИКИ
# ---------------------------------------------------------------------------
func _on_master_changed(value: float) -> void:
	Settings.master_volume = value
	label_master_val.text = "%d%%" % int(value * 100)
	Settings._apply_volume(Settings.BUS_MASTER, value)

func _on_music_changed(value: float) -> void:
	Settings.music_volume = value
	label_music_val.text = "%d%%" % int(value * 100)
	Settings._apply_volume(Settings.BUS_MUSIC, value)

func _on_sfx_changed(value: float) -> void:
	Settings.sfx_volume = value
	label_sfx_val.text = "%d%%" % int(value * 100)
	Settings._apply_volume(Settings.BUS_SFX, value)

func _on_mute_toggled(pressed: bool) -> void:
	Settings.set_muted(pressed)
	if AudioManager:
		AudioManager.set_muted(pressed)

func _on_resolution_selected(idx: int) -> void:
	Settings.resolution_index = idx

func _on_fullscreen_toggled(pressed: bool) -> void:
	Settings.fullscreen = pressed

func _on_apply_pressed() -> void:
	Settings.apply_all()
	Settings.save_settings()

func _on_back_pressed() -> void:
	Settings.save_settings()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

# ---------------------------------------------------------------------------
# ХЕЛПЕРЫ ПОСТРОЕНИЯ UI
# ---------------------------------------------------------------------------
func _make_settings_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3  # Label | Slider/Control | Value
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 14)
	return grid

func _add_section_header(parent: VBoxContainer, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.add_theme_constant_override("shadow_outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)

func _add_separator(parent: VBoxContainer) -> void:
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	sep.add_theme_color_override("separator", COLOR_PANEL_BORDER)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(sep)

func _add_setting_label(parent: GridContainer, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", COLOR_TEXT_LIGHT)
	lbl.custom_minimum_size = Vector2(180, 0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)

func _add_volume_row(grid: GridContainer, label_text: String, initial_value: float) -> Array:
	# Название
	_add_setting_label(grid, label_text)

	# Слайдер
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = initial_value
	slider.custom_minimum_size = Vector2(280, 30)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_slider(slider)
	grid.add_child(slider)

	# Значение %
	var val_label := Label.new()
	val_label.text = "%d%%" % int(initial_value * 100)
	val_label.add_theme_font_size_override("font_size", 18)
	val_label.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	val_label.custom_minimum_size = Vector2(60, 0)
	val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(val_label)

	return [slider, val_label]

# ---------------------------------------------------------------------------
# СТИЛИЗАЦИЯ СЛАЙДЕРА — токсичный зелёный
# ---------------------------------------------------------------------------
func _style_slider(slider: HSlider) -> void:
	# Трек (фоновая полоса)
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = COLOR_SLIDER_BG
	track_style.border_color = COLOR_PANEL_BORDER
	track_style.border_width_left   = 1
	track_style.border_width_right  = 1
	track_style.border_width_top    = 1
	track_style.border_width_bottom = 1
	track_style.corner_radius_top_left     = 4
	track_style.corner_radius_top_right    = 4
	track_style.corner_radius_bottom_left  = 4
	track_style.corner_radius_bottom_right = 4
	track_style.content_margin_top    = 4
	track_style.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", track_style)

	# Заполненная часть (grabber_area)
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = COLOR_SLIDER_FILL
	fill_style.corner_radius_top_left     = 4
	fill_style.corner_radius_top_right    = 4
	fill_style.corner_radius_bottom_left  = 4
	fill_style.corner_radius_bottom_right = 4
	fill_style.content_margin_top    = 4
	fill_style.content_margin_bottom = 4
	slider.add_theme_stylebox_override("grabber_area", fill_style)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_style)

	# Ручка
	var grabber_tex := _create_grabber_texture(COLOR_SLIDER_GRABBER, 20)
	var grabber_hl  := _create_grabber_texture(COLOR_SLIDER_GRABBER.lightened(0.2), 22)
	slider.add_theme_icon_override("grabber", grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", grabber_hl)
	slider.add_theme_icon_override("grabber_disabled", grabber_tex)

func _create_grabber_texture(color: Color, diameter: int) -> ImageTexture:
	var img := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var center := Vector2(diameter / 2.0, diameter / 2.0)
	var radius := diameter / 2.0
	for y in range(diameter):
		for x in range(diameter):
			var dist := Vector2(x, y).distance_to(center)
			if dist <= radius - 1.0:
				img.set_pixel(x, y, color)
			elif dist <= radius:
				var alpha := 1.0 - (dist - (radius - 1.0))
				img.set_pixel(x, y, Color(color.r, color.g, color.b, alpha))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------------------
# СТИЛИЗАЦИЯ OptionButton
# ---------------------------------------------------------------------------
func _style_option_button(btn: OptionButton) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color                   = COLOR_SLIDER_BG
	normal.border_color               = COLOR_PANEL_BORDER
	normal.border_width_left          = 1
	normal.border_width_right         = 1
	normal.border_width_top           = 1
	normal.border_width_bottom        = 1
	normal.corner_radius_top_left     = 6
	normal.corner_radius_top_right    = 6
	normal.corner_radius_bottom_left  = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left        = 12
	normal.content_margin_right       = 12
	normal.content_margin_top         = 6
	normal.content_margin_bottom      = 6
	btn.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate()
	hover.border_color = COLOR_GOLD
	hover.bg_color = COLOR_SLIDER_BG.lightened(0.1)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate()
	pressed.bg_color = COLOR_SLIDER_BG.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", pressed)

	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color",       COLOR_TEXT_LIGHT)
	btn.add_theme_color_override("font_hover_color",  COLOR_GOLD_HOVER)
	btn.add_theme_color_override("font_focus_color",  COLOR_TEXT_LIGHT)

# ---------------------------------------------------------------------------
# КНОПКА ПОДВАЛА (копия из hero_select.gd, единый стиль)
# ---------------------------------------------------------------------------
func _get_glow_shader() -> Shader:
	if _glow_shader:
		return _glow_shader
	_glow_shader = Shader.new()
	_glow_shader.code = """
shader_type canvas_item;
uniform float line_thickness : hint_range(0, 15) = 3.0;
uniform vec4 line_color : source_color = vec4(0.6, 1.0, 0.1, 1.0);
uniform vec4 glow_color : source_color = vec4(0.5, 1.0, 0.0, 1.0);
uniform float glow_intensity : hint_range(0, 8) = 0.0;
uniform float glow_radius : hint_range(0, 20) = 8.0;
void fragment() {
	vec4 base_color = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 sz = px * line_thickness;
	float outline = 0.0;
	outline += texture(TEXTURE, UV + vec2(-sz.x, 0.0)).a;
	outline += texture(TEXTURE, UV + vec2( sz.x, 0.0)).a;
	outline += texture(TEXTURE, UV + vec2(0.0, -sz.y)).a;
	outline += texture(TEXTURE, UV + vec2(0.0,  sz.y)).a;
	outline += texture(TEXTURE, UV + vec2(-sz.x, -sz.y)).a;
	outline += texture(TEXTURE, UV + vec2( sz.x,  sz.y)).a;
	outline += texture(TEXTURE, UV + vec2(-sz.x,  sz.y)).a;
	outline += texture(TEXTURE, UV + vec2( sz.x, -sz.y)).a;
	outline = min(outline, 1.0);
	float halo = 0.0;
	float steps = 8.0;
	for (float i = 0.0; i < steps; i += 1.0) {
		float angle = (i / steps) * 6.2831853;
		vec2 offset = vec2(cos(angle), sin(angle)) * px * glow_radius;
		halo += texture(TEXTURE, UV + offset).a;
		halo += texture(TEXTURE, UV + offset * 0.5).a * 0.5;
	}
	halo /= steps * 1.5;
	halo = clamp(halo * glow_intensity, 0.0, 1.0);
	vec4 result = base_color;
	result = mix(result, line_color, (outline - base_color.a) * glow_intensity);
	result.rgb = mix(result.rgb, glow_color.rgb, halo * (1.0 - base_color.a));
	result.a   = max(result.a, halo * (1.0 - base_color.a) * glow_color.a);
	COLOR = result;
}
"""
	return _glow_shader

func _make_footer_button(tex_path: String, btn_text: String) -> TextureButton:
	var btn := TextureButton.new()
	if tex_path != "" and ResourceLoader.exists(tex_path):
		btn.texture_normal = load(tex_path)
	btn.stretch_mode        = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.ignore_texture_size = true

	var mat := ShaderMaterial.new()
	mat.shader = _get_glow_shader()
	mat.set_shader_parameter("line_color",     Color(0.7, 1.0, 0.15, 1.0))
	mat.set_shader_parameter("glow_color",     Color(0.5, 1.0, 0.0,  1.0))
	mat.set_shader_parameter("glow_intensity", 0.0)
	mat.set_shader_parameter("line_thickness", 2.5)
	mat.set_shader_parameter("glow_radius",    6.0)
	btn.material = mat

	var label := Label.new()
	label.text                 = btn_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color",          COLOR_TOXIC_GREEN)
	label.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x",    2)
	label.add_theme_constant_override("shadow_offset_y",    2)
	label.add_theme_constant_override("shadow_outline_size", 4)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(label)

	btn.mouse_entered.connect(func():
		_animate_btn_glow(btn, 3.0)
		create_tween().tween_property(btn, "scale", Vector2(1.03, 1.03), 0.1)
	)
	btn.mouse_exited.connect(func():
		_animate_btn_glow(btn, 0.0)
		create_tween().tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
	)
	btn.button_down.connect(func():
		create_tween().tween_property(btn, "scale", Vector2(0.97, 0.97), 0.05)
	)
	btn.button_up.connect(func():
		create_tween().tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
	)
	return btn

func _animate_btn_glow(btn: TextureButton, value: float) -> void:
	create_tween().tween_property(btn.material, "shader_parameter/glow_intensity", value, 0.25)
