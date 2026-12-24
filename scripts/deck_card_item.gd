# =============================================================================
# deck_card_item.gd — строка карты в списке колоды
# Терминология: ярость/психика. Поддержка weapon, hero_card, count, rarity.
# =============================================================================
extends PanelContainer

signal show_preview(card_data: Dictionary)
signal hide_preview()

const PATH_ICON_MANA = "res://assets/ui/icons/mana.png"

const ROW_HEIGHT      := 64
const FS_MANA         := 33
const FS_NAME         := 20
const FS_TYPE         := 24
const FS_STATS        := 24
const FS_COUNT        := 18
const MANA_ICON_SIZE  := 75
const TYPE_MIN_WIDTH  := 110
const STATS_MIN_WIDTH := 56
const HBOX_SEPARATION := 10

var card_data: Dictionary = {}
var font_belwe:    FontFile = null
var font_franklin: FontFile = null

# Цвета редкости
const RARITY_COLORS := {
	"common":    Color("#ffffff"),
	"rare":      Color("#0070dd"),
	"epic":      Color("#a335ee"),
	"legendary": Color("#ff8000"),
}

func _ready():
	if ResourceLoader.exists("res://assets/fonts/belwe.otf"):
		font_belwe = load("res://assets/fonts/belwe.otf")
	if ResourceLoader.exists("res://assets/fonts/franklin_gothic.otf"):
		font_franklin = load("res://assets/fonts/franklin_gothic.otf")

func setup(data: Dictionary):
	card_data = data
	_build_ui()

func _build_ui():
	custom_minimum_size = Vector2(0, ROW_HEIGHT)
	add_theme_stylebox_override("panel", _make_normal_style())

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", HBOX_SEPARATION)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(hbox)

	var card_type: String = card_data.get("type", "")

	# --- Иконка маны ---
	var mana_wrap := Control.new()
	mana_wrap.custom_minimum_size = Vector2(MANA_ICON_SIZE, MANA_ICON_SIZE)
	mana_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mana_wrap.mouse_filter        = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(mana_wrap)

	if ResourceLoader.exists(PATH_ICON_MANA):
		var mana_icon := TextureRect.new()
		mana_icon.texture      = load(PATH_ICON_MANA)
		mana_icon.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
		mana_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mana_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		mana_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mana_wrap.add_child(mana_icon)
	else:
		var mana_bg := ColorRect.new()
		mana_bg.color = GameData.COLOR_MANA
		mana_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		mana_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mana_wrap.add_child(mana_bg)

	var mana_label := Label.new()
	mana_label.text = str(card_data.get("cost", 0))
	mana_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	mana_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mana_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	if font_belwe:
		mana_label.add_theme_font_override("font", font_belwe)
	mana_label.add_theme_font_size_override("font_size", FS_MANA)
	mana_label.add_theme_color_override("font_color",          Color.WHITE)
	mana_label.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 1.0))
	mana_label.add_theme_constant_override("shadow_offset_x",    1)
	mana_label.add_theme_constant_override("shadow_offset_y",    1)
	mana_label.add_theme_constant_override("shadow_outline_size", 4)
	mana_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mana_wrap.add_child(mana_label)

	# --- Название + цвет редкости ---
	var rarity: String = card_data.get("rarity", "common")
	var name_color: Color = RARITY_COLORS.get(rarity, GameData.COLOR_TEXT_LIGHT)

	var name_label := Label.new()
	name_label.text = card_data.get("name", "???")
	if font_belwe:
		name_label.add_theme_font_override("font", font_belwe)
	name_label.add_theme_font_size_override("font_size", FS_NAME)
	name_label.add_theme_color_override("font_color",          name_color)
	name_label.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 0.8))
	name_label.add_theme_constant_override("shadow_offset_x",    1)
	name_label.add_theme_constant_override("shadow_offset_y",    1)
	name_label.add_theme_constant_override("shadow_outline_size", 2)
	name_label.size_flags_horizontal   = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical     = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior   = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.vertical_alignment      = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(name_label)

	# --- Тип / раса / школа ---
	var type_text := _get_type_text(card_type)
	if type_text != "":
		var type_label := Label.new()
		type_label.text = type_text
		if font_franklin:
			type_label.add_theme_font_override("font", font_franklin)
		type_label.add_theme_font_size_override("font_size", FS_TYPE)
		type_label.add_theme_color_override("font_color", GameData.COLOR_GOLD)
		type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		type_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		type_label.custom_minimum_size  = Vector2(TYPE_MIN_WIDTH, 0)
		type_label.size_flags_vertical  = Control.SIZE_EXPAND_FILL
		hbox.add_child(type_label)

	# --- Статы (миньон: ярость/психика, оружие: ярость/прочность) ---
	if card_type == "minion":
		var stats_label := Label.new()
		stats_label.text = "%d/%d" % [
			card_data.get("attack", 0),
			card_data.get("health", 0)
		]
		if font_belwe:
			stats_label.add_theme_font_override("font", font_belwe)
		stats_label.add_theme_font_size_override("font_size", FS_STATS)
		stats_label.add_theme_color_override("font_color",          GameData.COLOR_ATTACK)
		stats_label.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 0.8))
		stats_label.add_theme_constant_override("shadow_offset_x",    1)
		stats_label.add_theme_constant_override("shadow_offset_y",    1)
		stats_label.add_theme_constant_override("shadow_outline_size", 2)
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		stats_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		stats_label.custom_minimum_size  = Vector2(STATS_MIN_WIDTH, 0)
		stats_label.size_flags_vertical  = Control.SIZE_EXPAND_FILL
		hbox.add_child(stats_label)
	elif card_type == "weapon":
		var stats_label := Label.new()
		stats_label.text = "%d/%d" % [
			card_data.get("attack", 0),
			card_data.get("durability", 0)
		]
		if font_belwe:
			stats_label.add_theme_font_override("font", font_belwe)
		stats_label.add_theme_font_size_override("font_size", FS_STATS)
		stats_label.add_theme_color_override("font_color",          Color("#aaaaaa"))
		stats_label.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 0.8))
		stats_label.add_theme_constant_override("shadow_offset_x",    1)
		stats_label.add_theme_constant_override("shadow_offset_y",    1)
		stats_label.add_theme_constant_override("shadow_outline_size", 2)
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		stats_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		stats_label.custom_minimum_size  = Vector2(STATS_MIN_WIDTH, 0)
		stats_label.size_flags_vertical  = Control.SIZE_EXPAND_FILL
		hbox.add_child(stats_label)

	# --- Счётчик копий (×2) ---
	var count: int = card_data.get("count", 1)
	if count > 1:
		var count_label := Label.new()
		count_label.text = "×%d" % count
		if font_belwe:
			count_label.add_theme_font_override("font", font_belwe)
		count_label.add_theme_font_size_override("font_size", FS_COUNT)
		count_label.add_theme_color_override("font_color", GameData.COLOR_GOLD)
		count_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		count_label.custom_minimum_size  = Vector2(32, 0)
		count_label.size_flags_vertical  = Control.SIZE_EXPAND_FILL
		hbox.add_child(count_label)

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _get_type_text(card_type: String) -> String:
	match card_type:
		"minion":    return card_data.get("tribe", "Урод")
		"spell":     return card_data.get("spell_school", "Панч")
		"weapon":    return "Оружие"
		"hero_card": return "Карта героя"
		_:           return ""

func _make_normal_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color                   = GameData.COLOR_BG_PANEL
	s.border_color               = GameData.COLOR_PANEL_BORDER
	s.border_width_left          = 1
	s.border_width_right         = 1
	s.border_width_top           = 1
	s.border_width_bottom        = 1
	s.corner_radius_top_left     = 5
	s.corner_radius_top_right    = 5
	s.corner_radius_bottom_left  = 5
	s.corner_radius_bottom_right = 5
	s.content_margin_left        = 8
	s.content_margin_right       = 12
	s.content_margin_top         = 4
	s.content_margin_bottom      = 4
	return s

func _make_hover_style() -> StyleBoxFlat:
	var s := _make_normal_style()
	s.bg_color     = GameData.COLOR_BG_PANEL.lightened(0.18)
	s.border_color = GameData.COLOR_GOLD
	s.border_width_left   = 2
	s.border_width_right  = 2
	s.border_width_top    = 2
	s.border_width_bottom = 2
	return s

func _on_mouse_entered():
	add_theme_stylebox_override("panel", _make_hover_style())
	show_preview.emit(card_data)

func _on_mouse_exited():
	add_theme_stylebox_override("panel", _make_normal_style())
	hide_preview.emit()
