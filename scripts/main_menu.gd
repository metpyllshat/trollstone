# =============================================================================
# main_menu.gd — Главное меню Троллстоун (постапок версия)
# =============================================================================
extends Control

const PATH_BG = "res://assets/ui/backgrounds/main_menu.png"
const PATH_LOGO = "res://assets/ui/logo.png"
const PATH_BTN_SINGLE = "res://assets/ui/buttons/btn_singleplayer_normal.png"
const PATH_BTN_MULTI = "res://assets/ui/buttons/btn_multiplayer_normal.png"
const PATH_BTN_SETTINGS = "res://assets/ui/buttons/btn_settings_normal.png"
const PATH_BTN_PROFILE = "res://assets/ui/buttons/btn_settings_normal.png"
const PATH_BTN_EXIT = "res://assets/ui/buttons/btn_exit_normal.png"

# Опционально: путь к курсору. Если файла нет — будет использован системный.
const PATH_CURSOR = "res://assets/ui/cursor.png"
const PATH_CURSOR_PRESSED = "res://assets/ui/cursor_pressed.png"

const COLOR_TOXIC_GREEN = Color(0.7, 0.95, 0.2, 1.0)
const COLOR_TOXIC_GREEN_DIM = Color(0.5, 0.8, 0.2, 0.7)
const COLOR_WARNING = Color(1.0, 0.85, 0.2, 0.9)
const COLOR_TEXT_DIM = Color(0.7, 0.8, 0.6, 0.6)

const BUTTON_TEXT_LEFT_PADDING = 90

var popup_dialog: AcceptDialog
var profile_badge: Label
var nickname_overlay: Control

# Шейдер свечения для кнопок — УЛУЧШЕННЫЙ "ядовитый неон"
var glow_shader = Shader.new()
var shader_code = """
shader_type canvas_item;

uniform float line_thickness : hint_range(0, 15) = 3.0;
uniform vec4 line_color : source_color = vec4(0.6, 1.0, 0.1, 1.0);
uniform vec4 glow_color : source_color = vec4(0.5, 1.0, 0.0, 1.0);
uniform float glow_intensity : hint_range(0, 8) = 0.0;
uniform float glow_radius : hint_range(0, 20) = 8.0;

void fragment() {
	vec4 base_color = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	
	// Внутренняя обводка (как раньше)
	vec2 size = px * line_thickness;
	float outline = 0.0;
	outline += texture(TEXTURE, UV + vec2(-size.x, 0)).a;
	outline += texture(TEXTURE, UV + vec2(size.x, 0)).a;
	outline += texture(TEXTURE, UV + vec2(0, -size.y)).a;
	outline += texture(TEXTURE, UV + vec2(0, size.y)).a;
	// Диагонали для более плотной обводки
	outline += texture(TEXTURE, UV + vec2(-size.x, -size.y)).a;
	outline += texture(TEXTURE, UV + vec2(size.x, size.y)).a;
	outline += texture(TEXTURE, UV + vec2(-size.x, size.y)).a;
	outline += texture(TEXTURE, UV + vec2(size.x, -size.y)).a;
	outline = min(outline, 1.0);
	
	// Внешнее размытое свечение (halo) — несколько сэмплов по кругу
	float halo = 0.0;
	float steps = 8.0;
	for (float i = 0.0; i < steps; i += 1.0) {
		float angle = (i / steps) * 6.2831853;
		vec2 offset = vec2(cos(angle), sin(angle)) * px * glow_radius;
		halo += texture(TEXTURE, UV + offset).a;
		// Второй радиус для мягкости
		halo += texture(TEXTURE, UV + offset * 0.5).a * 0.5;
	}
	halo /= steps * 1.5;
	halo = clamp(halo * glow_intensity, 0.0, 1.0);
	
	// Смешиваем: базу + обводку + внешнее свечение
	vec4 result = base_color;
	result = mix(result, line_color, (outline - base_color.a) * glow_intensity);
	// Halo рисуется только за пределами текстуры (где альфа = 0)
	result.rgb = mix(result.rgb, glow_color.rgb, halo * (1.0 - base_color.a));
	result.a = max(result.a, halo * (1.0 - base_color.a) * glow_color.a);
	
	COLOR = result;
}
"""

func _ready():
	AudioManager.set_context("menu")
	glow_shader.code = shader_code
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_setup_cursor()
	_build_ui()
	_refresh_profile_badge()
	if Profile.needs_setup():
		_ask_nickname()


# ---------------------------------------------------------------------------
# КАСТОМНЫЙ КУРСОР МЫШИ
# ---------------------------------------------------------------------------
func _setup_cursor():
	# Если есть PNG — используем его. Если нет — рисуем процедурный.
	if ResourceLoader.exists(PATH_CURSOR):
		var cursor_tex = load(PATH_CURSOR)
		Input.set_custom_mouse_cursor(cursor_tex, Input.CURSOR_ARROW, Vector2(4, 4))
		if ResourceLoader.exists(PATH_CURSOR_PRESSED):
			var cursor_pressed = load(PATH_CURSOR_PRESSED)
			Input.set_custom_mouse_cursor(cursor_pressed, Input.CURSOR_POINTING_HAND, Vector2(4, 4))

func _point_in_arrow(p: Vector2, padding: float) -> bool:
	# Простая аппроксимация формы стрелки треугольниками
	var x := p.x
	var y := p.y
	# Основной треугольник стрелки
	if x >= 2 + padding and y >= 2 + padding:
		var slope_right = (y - 2) * 0.5
		if x <= 2 + slope_right - padding and y <= 22 - padding:
			return true
	# "Хвост" стрелки
	if x >= 7 + padding and x <= 14 - padding and y >= 14 + padding and y <= 25 - padding:
		var local_x = x - 7
		var local_y = y - 14
		if abs(local_x - local_y * 0.5) <= 3 - padding:
			return true
	return false


func _build_ui():
	# --- ФОН ---
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = load(PATH_BG)
	bg.material = _create_vhs_material()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	
	_add_bottom_shadow()
	
	var center_container := CenterContainer.new()
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_container)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 25)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_container.add_child(vbox)
	
	# --- ЛОГОТИП С ТЕНЬЮ (через Control-обёртку) ---
	_add_logo_with_shadow(vbox)
	
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)
	
	var btn_single = _create_image_button(
		PATH_BTN_SINGLE, "ОДИНОЧНАЯ ИГРА", "Выживай в одиночку"
	)
	btn_single.pressed.connect(_on_singleplayer_pressed)
	vbox.add_child(btn_single)
	
	var btn_multi = _create_image_button(
		PATH_BTN_MULTI, "МНОГОПОЛЬЗОВАТЕЛЬСКАЯ ИГРА", "Сразись с другими токсиками"
	)
	btn_multi.pressed.connect(_on_multiplayer_pressed)
	vbox.add_child(btn_multi)
	
	var btn_profile = _create_image_button(
		PATH_BTN_PROFILE, "ПРОФИЛЬ", "Ник и статистика"
	)
	btn_profile.pressed.connect(_on_profile_pressed)
	vbox.add_child(btn_profile)

	var btn_settings = _create_image_button(
		PATH_BTN_SETTINGS, "НАСТРОЙКИ", "Параметры игры"
	)
	btn_settings.pressed.connect(_on_settings_pressed)
	vbox.add_child(btn_settings)
	
	var btn_exit = _create_image_button(
		PATH_BTN_EXIT, "ВЫХОД", "Покинуть Коряжму"
	)
	btn_exit.pressed.connect(_on_quit_pressed)
	vbox.add_child(btn_exit)
	
	_add_bottom_bar()
	
	popup_dialog = AcceptDialog.new()
	add_child(popup_dialog)

func _create_vhs_material() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
	shader_type canvas_item;

	uniform float noise_strength : hint_range(0.0, 1.0) = 0.04;
	uniform float scanline_strength : hint_range(0.0, 1.0) = 0.06;
	uniform float aberration : hint_range(0.0, 5.0) = 1.5;
	uniform float time_speed : hint_range(0.0, 5.0) = 1.0;

	void fragment() {
		vec2 uv = UV;
		float t = TIME * time_speed;

		// ===== ШУМ =====
		float noise = fract(sin(dot(uv * vec2(12.9898,78.233), vec2(12.9898,78.233))) * 43758.5453 + t);
		noise = (noise - 0.5) * noise_strength;

		// ===== СКАНЛИНИИ =====
		float scanline = sin(uv.y * 800.0 + t * 10.0) * scanline_strength;

		// ===== ХРОМАТИЧЕСКАЯ АБЕРРАЦИЯ =====
		vec2 shift = vec2(aberration / 1000.0, 0.0);

		float r = texture(TEXTURE, uv + shift).r;
		float g = texture(TEXTURE, uv).g;
		float b = texture(TEXTURE, uv - shift).b;

		vec3 color = vec3(r, g, b);

		// Применяем шум и сканлинии
		color += noise;
		color -= scanline;

		COLOR = vec4(color, 1.0);
	}
	"""

	var mat = ShaderMaterial.new()
	mat.shader = shader
	return mat

func _add_bottom_shadow():
	var bottom_gradient := Gradient.new()
	bottom_gradient.set_color(0, Color(0, 0, 0, 0.0))
	bottom_gradient.set_color(1, Color(0, 0, 0, 0.85))
	
	var bottom_tex := GradientTexture2D.new()
	bottom_tex.gradient = bottom_gradient
	bottom_tex.fill_from = Vector2(0, 0)
	bottom_tex.fill_to = Vector2(0, 1)
	bottom_tex.width = 8
	bottom_tex.height = 256
	
	var bottom_rect := TextureRect.new()
	bottom_rect.texture = bottom_tex
	bottom_rect.anchor_left = 0.0
	bottom_rect.anchor_right = 1.0
	bottom_rect.anchor_top = 1.0
	bottom_rect.anchor_bottom = 1.0
	bottom_rect.offset_left = 0
	bottom_rect.offset_right = 0
	bottom_rect.offset_top = -220
	bottom_rect.offset_bottom = 0
	bottom_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bottom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_rect)


# ---------------------------------------------------------------------------
# ЛОГОТИП С ТЕНЬЮ (НОВАЯ ВЕРСИЯ — корректно работает в VBox)
# ---------------------------------------------------------------------------
func _add_logo_with_shadow(parent: Container):
	var logo_tex = load(PATH_LOGO)
	var logo_size: Vector2 = logo_tex.get_size()

	var max_width := 700.0
	var scale_factor: float = min(1.0, max_width / logo_size.x)
	var final_size: Vector2 = logo_size * scale_factor

	# Контейнер
	var stack := Control.new()
	stack.custom_minimum_size = final_size
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(stack)

	# =========================
	# БОЛЬШАЯ РАДИАЛЬНАЯ ТЕНЬ
	# =========================
	var shadow := TextureRect.new()
	shadow.texture = _create_large_soft_shadow()
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.stretch_mode = TextureRect.STRETCH_SCALE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Делаем её больше логотипа
	shadow.size = final_size + Vector2(800, 400)
	shadow.position = Vector2(
		-final_size.x * 0.5,
		-final_size.y * 1.1
	)

	stack.add_child(shadow)

	# =========================
	# ЛОГО
	# =========================
	var logo := TextureRect.new()
	logo.texture = logo_tex
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(logo)
func _create_large_soft_shadow() -> ImageTexture:
	var size = 1024
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center = Vector2(size / 2, size / 2)
	var max_dist = size / 2

	for y in range(size):
		for x in range(size):
			var dist = Vector2(x, y).distance_to(center)
			var t = clamp(dist / max_dist, 0.0, 1.0)

			# Очень мягкий спад
			var alpha = pow(1.0 - t, 2.5) * 1.5
			img.set_pixel(x, y, Color(0, 0, 0, alpha))

	return ImageTexture.create_from_image(img)


func _create_image_button(tex_path: String, title: String, subtitle: String) -> TextureButton:
	var btn := TextureButton.new()
	var tex = load(tex_path)
	btn.texture_normal = tex
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.ignore_texture_size = false
	
	# Шейдер свечения — УЛУЧШЕННЫЙ ядовитый
	var mat = ShaderMaterial.new()
	mat.shader = glow_shader
	mat.set_shader_parameter("line_color", Color(0.7, 1.0, 0.15, 1.0))
	mat.set_shader_parameter("glow_color", Color(0.5, 1.0, 0.0, 1.0))
	mat.set_shader_parameter("glow_intensity", 0.0)
	mat.set_shader_parameter("line_thickness", 2.5)
	mat.set_shader_parameter("glow_radius", 6.0)
	btn.material = mat
	
	var text_container := VBoxContainer.new()
	text_container.anchor_left = 0.0
	text_container.anchor_right = 1.0
	text_container.anchor_top = 0.0
	text_container.anchor_bottom = 1.0
	text_container.offset_left = BUTTON_TEXT_LEFT_PADDING
	text_container.offset_right = -30
	text_container.offset_top = 0
	text_container.offset_bottom = 0
	text_container.alignment = BoxContainer.ALIGNMENT_CENTER
	text_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_container.add_theme_constant_override("separation", 2)
	btn.add_child(text_container)
	
	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	title_label.add_theme_constant_override("shadow_outline_size", 4)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_container.add_child(title_label)
	
	var subtitle_label := Label.new()
	subtitle_label.text = subtitle
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 14)
	subtitle_label.add_theme_color_override("font_color", Color(0.85, 0.9, 0.7, 0.9))
	subtitle_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	subtitle_label.add_theme_constant_override("shadow_offset_x", 1)
	subtitle_label.add_theme_constant_override("shadow_offset_y", 1)
	subtitle_label.add_theme_constant_override("shadow_outline_size", 3)
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_container.add_child(subtitle_label)
	
	btn.pivot_offset = tex.get_size() / 2
	
	btn.mouse_entered.connect(func():
		_animate_glow(btn, 3.0)  # ⬅️ увеличил интенсивность
		var t = create_tween()
		t.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.1)
	)
	btn.mouse_exited.connect(func():
		_animate_glow(btn, 0.0)
		var t = create_tween()
		t.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
	)
	
	return btn


func _animate_glow(btn: TextureButton, value: float):
	var tween = create_tween()
	tween.tween_property(btn.material, "shader_parameter/glow_intensity", value, 0.25)


## Ник и общая статистика в правом верхнем углу меню.
func _refresh_profile_badge() -> void:
	if profile_badge == null:
		profile_badge = Label.new()
		profile_badge.anchor_left = 1.0
		profile_badge.anchor_right = 1.0
		profile_badge.offset_left = -420
		profile_badge.offset_right = -30
		profile_badge.offset_top = 22
		profile_badge.offset_bottom = 70
		profile_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		profile_badge.add_theme_font_size_override("font_size", 17)
		profile_badge.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
		profile_badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		profile_badge.add_theme_constant_override("shadow_offset_x", 2)
		profile_badge.add_theme_constant_override("shadow_offset_y", 2)
		profile_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(profile_badge)
	var name_text := Profile.nickname if not Profile.nickname.is_empty() else "гость"
	profile_badge.text = "ИГРОК: %s   ·   %dW / %dL   ·   %d%%" % [
		name_text, Profile.wins, Profile.losses, int(round(Profile.winrate() * 100.0))]

## Первый запуск: спрашиваем ник, пока его нет.
func _ask_nickname() -> void:
	if nickname_overlay != null:
		return
	nickname_overlay = ColorRect.new()
	nickname_overlay.color = Color(0, 0, 0, 0.72)
	nickname_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(nickname_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nickname_overlay.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#191420f2")
	style.border_color = COLOR_TOXIC_GREEN
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(460, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "КАК ВАС ЗОВУТ?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	box.add_child(title)

	var hint := Label.new()
	hint.text = "Ник виден в комнате и в бою. Можно поменять позже в профиле."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	box.add_child(hint)

	var edit := LineEdit.new()
	edit.placeholder_text = "Например, Токсичный Тролль"
	edit.max_length = 20
	edit.custom_minimum_size.y = 44
	edit.add_theme_font_size_override("font_size", 19)
	box.add_child(edit)

	var save := Button.new()
	save.text = "СОХРАНИТЬ"
	save.custom_minimum_size.y = 48
	save.add_theme_font_size_override("font_size", 19)
	save.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	save.pressed.connect(func():
		Profile.set_nickname(edit.text)
		_refresh_profile_badge()
		nickname_overlay.queue_free()
		nickname_overlay = null)
	box.add_child(save)

	var skip := Button.new()
	skip.text = "Позже"
	skip.flat = true
	skip.add_theme_font_size_override("font_size", 15)
	skip.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	skip.pressed.connect(func():
		nickname_overlay.queue_free()
		nickname_overlay = null)
	box.add_child(skip)

	edit.text_submitted.connect(func(_t): save.pressed.emit())
	edit.grab_focus.call_deferred()

func _add_bottom_bar():
	var bottom_panel := Control.new()
	bottom_panel.anchor_left = 0.0
	bottom_panel.anchor_right = 1.0
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_top = -80
	bottom_panel.offset_bottom = 0
	bottom_panel.offset_left = 0
	bottom_panel.offset_right = 0
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_panel)
	
	var left_box := HBoxContainer.new()
	left_box.position = Vector2(30, 20)
	left_box.add_theme_constant_override("separation", 12)
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(left_box)
	
	var icon_label := Label.new()
	icon_label.text = "☣"
	icon_label.add_theme_font_size_override("font_size", 32)
	icon_label.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.add_child(icon_label)
	
	var version_box := VBoxContainer.new()
	version_box.add_theme_constant_override("separation", 2)
	version_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.add_child(version_box)
	
	var version_label := Label.new()
	version_label.text = "v0.1 ALPHA  —  TOXIC BATTLES"
	version_label.add_theme_font_size_override("font_size", 14)
	version_label.add_theme_color_override("font_color", COLOR_TOXIC_GREEN_DIM)
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_box.add_child(version_label)
	
	var status_label := Label.new()
	status_label.text = "ТОЛЬКО МЕНЮ И ВЫБОР ГЕРОЯ"
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_box.add_child(status_label)
	
	var center_wrap := CenterContainer.new()
	center_wrap.anchor_left = 0.0
	center_wrap.anchor_right = 1.0
	center_wrap.anchor_top = 0.0
	center_wrap.anchor_bottom = 1.0
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(center_wrap)
	
	var warning_box := HBoxContainer.new()
	warning_box.add_theme_constant_override("separation", 10)
	warning_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_wrap.add_child(warning_box)
	
	var warn_icon := Label.new()
	warn_icon.text = "⚠"
	warn_icon.add_theme_font_size_override("font_size", 20)
	warn_icon.add_theme_color_override("font_color", COLOR_WARNING)
	warn_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning_box.add_child(warn_icon)
	
	var warn_text := Label.new()
	warn_text.text = "ВНИМАНИЕ: АНОМАЛЬНАЯ АКТИВНОСТЬ ПОВЫШЕНА"
	warn_text.add_theme_font_size_override("font_size", 14)
	warn_text.add_theme_color_override("font_color", COLOR_WARNING)
	warn_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	warn_text.add_theme_constant_override("shadow_offset_x", 1)
	warn_text.add_theme_constant_override("shadow_offset_y", 1)
	warn_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning_box.add_child(warn_text)
	
	var right_box := VBoxContainer.new()
	right_box.anchor_left = 1.0
	right_box.anchor_right = 1.0
	right_box.anchor_top = 0.0
	right_box.anchor_bottom = 0.0
	right_box.offset_left = -250
	right_box.offset_right = -20
	right_box.offset_top = 15
	right_box.add_theme_constant_override("separation", 2)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(right_box)
	
	var server_title := Label.new()
	server_title.text = "СТАТУС СЕРВЕРА:"
	server_title.add_theme_font_size_override("font_size", 12)
	server_title.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	server_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	server_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(server_title)
	
	var server_status_box := HBoxContainer.new()
	server_status_box.alignment = BoxContainer.ALIGNMENT_END
	server_status_box.add_theme_constant_override("separation", 8)
	server_status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(server_status_box)
	
	var status_dot := Label.new()
	status_dot.text = "●"
	status_dot.add_theme_font_size_override("font_size", 16)
	status_dot.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	server_status_box.add_child(status_dot)
	
	var status_online := Label.new()
	status_online.text = "ОНЛАЙН"
	status_online.add_theme_font_size_override("font_size", 14)
	status_online.add_theme_color_override("font_color", COLOR_TOXIC_GREEN)
	status_online.mouse_filter = Control.MOUSE_FILTER_IGNORE
	server_status_box.add_child(status_online)
	
	var players_label := Label.new()
	players_label.text = "15 034 ТОКСИКА"
	players_label.add_theme_font_size_override("font_size", 12)
	players_label.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	players_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(players_label)
	
	var pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(status_dot, "modulate:a", 0.4, 1.0)
	pulse_tween.tween_property(status_dot, "modulate:a", 1.0, 1.0)


func _on_singleplayer_pressed():
	GameData.game_mode = "bot"
	get_tree().change_scene_to_file("res://scenes/hero_select.tscn")

func _on_multiplayer_pressed():
	# Порядок: выбор героя → лобби. В комнате героя уже не меняют.
	GameData.game_mode = "network"
	get_tree().change_scene_to_file("res://scenes/hero_select.tscn")

func _on_profile_pressed():
	get_tree().change_scene_to_file("res://scenes/profile.tscn")

func _on_settings_pressed():
	get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")

func _on_quit_pressed():
	get_tree().quit()
	
func _set_pressed_cursor():
	if ResourceLoader.exists(PATH_CURSOR_PRESSED):
		var tex = load(PATH_CURSOR_PRESSED)
		Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(4, 4))

func _set_normal_cursor():
	if ResourceLoader.exists(PATH_CURSOR):
		var tex = load(PATH_CURSOR)
		Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(4, 4))
		
func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_set_pressed_cursor()
			else:
				_set_normal_cursor()
func _create_big_radial_shadow() -> ImageTexture:
	var size = 512
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center = Vector2(size / 2, size / 2)
	var max_dist = size / 2

	for y in range(size):
		for x in range(size):
			var dist = Vector2(x, y).distance_to(center)
			var t = clamp(dist / max_dist, 0.0, 1.0)
			var alpha = lerp(0.7, 0.0, t)
			img.set_pixel(x, y, Color(0, 0, 0, alpha))

	return ImageTexture.create_from_image(img)
