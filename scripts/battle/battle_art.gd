class_name BattleArt
extends RefCounted

const SHADER := preload("res://shaders/portrait.gdshader")
const RARITY := [Color("d7c6b4"), Color("51b9ff"), Color("d083ff"), Color("ffa328")]
static var _cache := {}

static func texture(path: String) -> Texture2D:
	if path.is_empty(): return null
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path, "Texture2D") else null
	return _cache[path]

static func ui(id: String) -> Texture2D:
	if id in ["mana", "health", "attack"]: return texture("res://assets/ui/icons/%s.png" % id)
	return texture("res://assets/ui/battle/%s.png" % id)

static func art(id: String, explicit := "", hero := false) -> Texture2D:
	var tex := texture(explicit)
	if tex == null: tex = texture("res://assets/%s/%s.png" % ["heroes" if hero else "cards", id])
	if tex == null: tex = texture("res://assets/placeholders/%s.webp" % id)
	if tex != null: return tex
	var fallback := GradientTexture2D.new()
	fallback.fill = GradientTexture2D.FILL_RADIAL
	fallback.fill_from = Vector2(.5,.45)
	fallback.fill_to = Vector2(1,1)
	fallback.gradient = Gradient.new()
	fallback.gradient.colors = PackedColorArray([Color.from_hsv((id.hash() % 100) / 100.0, .65, .84), Color("21192a")])
	return fallback

static func picture(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	node.texture = tex
	parent.add_child(node)
	return node

static func paint(node: TextureRect, tex: Texture2D, shape: int) -> ShaderMaterial:
	node.texture = tex
	var shader_mat := node.material as ShaderMaterial
	if not shader_mat:
		shader_mat = ShaderMaterial.new()
		shader_mat.shader = SHADER
		node.material = shader_mat
	shader_mat.set_shader_parameter("shape", shape)
	if tex and node.size.y > 0 and tex.get_width() > 0:
		var ratio := node.size.aspect() / tex.get_size().aspect()
		shader_mat.set_shader_parameter("crop", Vector2(minf(1., ratio), minf(1., 1. / ratio)))
	return shader_mat

static func label(parent: Control, value: String, rect: Rect2, fs: int, tint := Color("ffedc7"), outline := 5, display := true) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	var font: Font = GameData.font_belwe if display else GameData.font_franklin
	if font: l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", Color("17111c"))
	l.add_theme_constant_override("outline_size", outline)
	l.text = value
	parent.add_child(l)
	return l

static func badge(parent: Control, icon: String, rect: Rect2, fs: int) -> Label:
	var holder := picture(parent, ui(icon), rect)
	holder.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var l := label(holder, "", Rect2(Vector2.ZERO, rect.size), fs, Color.WHITE, 6)
	l.position.y += rect.size.y * (.055 if icon == "health" else -.02)
	return l

static func glow(parent: Control, rect: Rect2, tint: Color) -> TextureRect:
	var node := picture(parent, ui("glow"), rect)
	node.modulate = tint
	return node

static func button(node: Button, fs: int, main := false) -> void:
	for key in ["normal", "hover", "pressed", "disabled"]:
		var tex := ui("dim" if key == "disabled" else ("turn" if main else "button"))
		if tex:
			var box := StyleBoxTexture.new()
			box.texture = tex
			box.modulate_color = Color("b69376") if key == "pressed" else (Color(1.28,1.22,1.12) if key == "hover" else Color.WHITE)
			box.set_meta("base_tint", box.modulate_color)
			node.add_theme_stylebox_override(key, box)
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	node.add_theme_font_size_override("font_size", fs)
	if GameData.font_belwe: node.add_theme_font_override("font", GameData.font_belwe)
	node.add_theme_color_override("font_color", Color("fff0bf"))
	node.add_theme_color_override("font_disabled_color", Color("cec3c0"))
	node.add_theme_color_override("font_outline_color", Color("2a1512"))
	node.add_theme_constant_override("outline_size", 5)
	node.focus_mode = Control.FOCUS_NONE

## Подкрашивает кнопку (например, зелёная подсказка «Закончить ход»),
## сохраняя разные оттенки normal/hover/pressed.
static func set_button_tint(node: Button, tint: Color) -> void:
	for key in ["normal", "hover", "pressed", "disabled"]:
		var box := node.get_theme_stylebox(key)
		if box is StyleBoxTexture:
			var tex_box := box as StyleBoxTexture
			var base: Color = tex_box.get_meta("base_tint", tex_box.modulate_color)
			tex_box.modulate_color = Color(base.r*tint.r, base.g*tint.g, base.b*tint.b, base.a)

static func describe(card: CardInstance) -> Dictionary:
	var data := card.data
	var result := {
		"id": data.id, "name": data.card_name, "description": data.description,
		"cost": card.current_cost, "base_cost": data.cost, "portrait_path": data.portrait_path,
		"rarity": CardData.Rarity.keys()[data.rarity].to_lower(),
		"type": CardData.CardType.keys()[data.card_type].to_lower()
	}
	if card is MinionInstance:
		result.merge({"attack": card.attack, "health": card.current_health, "tribe": data.tribe})
		if card.silenced: result.description = "Безмолвие. Способности сняты."
		if not card.periodic_damage.is_empty(): result.description += " Получает урон каждый ход."
	elif card is WeaponInstance:
		result.merge({"attack": card.attack, "durability": card.durability})
	elif data is SpellCardData:
		result.spell_school = "Секрет" if data.is_secret else data.spell_school
	if card.expires_at_end: result.description += " Сгорит в конце хода."
	return result
