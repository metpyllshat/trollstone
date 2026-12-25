# =============================================================================
# hero_select.gd — ОБНОВЛЁННЫЙ
# Ключевые изменения: 5 героев, grid 3 колонки (верхний ряд 3, нижний 2),
# терминология ярость/психика, deck display list с count
# =============================================================================
extends Control

var HeroCardScene     := preload("res://scenes/components/hero_card.tscn")
var DeckCardItemScene := preload("res://scenes/components/deck_card_item.tscn")

const PATH_BG          = "res://assets/ui/backgrounds/hero_select.png"
const PATH_BTN_PLAY    = "res://assets/ui/buttons/btn_play.png"
const PATH_BTN_BACK    = "res://assets/ui/buttons/btn_back.png"
const PATH_ICON_MANA   = "res://assets/ui/icons/mana.png"

const PREVIEW_SCALE := 0.65

var hero_grid:       GridContainer
var btn_play: TextureButton = null
var hero_cards:      Array = []

var rp_hero_name:    Label
var rp_playstyle:    Label
var rp_health:       Label
var rp_description:  Label
var rp_quote_panel:  PanelContainer
var rp_power_panel:  PanelContainer
var rp_power_name:   Label
var rp_power_cost:   Label
var rp_power_desc:   Label
var rp_deck_count:   Label
var rp_mana_curve:   HBoxContainer
var rp_deck_list:    VBoxContainer
var rp_deck_scroll:  ScrollContainer
var rp_placeholder:  Control
var rp_content:      VBoxContainer

var card_preview:    CardPreview
var preview_visible: bool = false
var popup_dialog:    AcceptDialog

var font_belwe:    FontFile = null
var font_franklin: FontFile = null
var _glow_shader:  Shader   = null

func _ready():
	AudioManager.set_context("menu")
	_load_fonts()
	_build_ui()
	_populate_heroes()

func _load_fonts():
	if ResourceLoader.exists("res://assets/fonts/belwe.otf"):
		font_belwe = load("res://assets/fonts/belwe.otf")
	if ResourceLoader.exists("res://assets/fonts/franklin_gothic.otf"):
		font_franklin = load("res://assets/fonts/franklin_gothic.otf")

func _build_ui():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_header()
	_build_main_content()
	_build_footer()
	_build_card_preview_popup()

	popup_dialog = AcceptDialog.new()
	popup_dialog.title = "Троллстоун"
	add_child(popup_dialog)

func _build_background():
	var bg_color := ColorRect.new()
	bg_color.color = Color("#0d0d1a")
	bg_color.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_color)

	if ResourceLoader.exists(PATH_BG):
		var bg_tex := TextureRect.new()
		bg_tex.texture      = load(PATH_BG)
		bg_tex.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.55)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

func _build_header():
	var header := PanelContainer.new()
	header.anchor_right  = 1.0
	header.offset_bottom = 80

	var s := StyleBoxFlat.new()
	s.bg_color              = Color(0, 0, 0, 0.6)
	s.border_color          = Color("#1a3a2a")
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
	icon_lbl.text = "💀"
	icon_lbl.add_theme_font_size_override("font_size", 36)
	icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_lbl)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(gap)

	var title_vbox := VBoxContainer.new()
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(title_vbox)

	var title := Label.new()
	title.text = "ВЫБЕРИТЕ ГЕРОЯ"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color",          GameData.COLOR_GOLD)
	title.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("shadow_offset_x",    2)
	title.add_theme_constant_override("shadow_offset_y",    2)
	title.add_theme_constant_override("shadow_outline_size", 3)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Выбирай мудро. Токсичность не прощает ошибок."
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", GameData.COLOR_TEXT_DESCRIPTION)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vbox.add_child(subtitle)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	var btn_back := _make_footer_button(PATH_BTN_BACK, "ВЕРНУТЬСЯ В МЕНЮ")
	btn_back.custom_minimum_size = Vector2(280, 50)
	btn_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_back.pressed.connect(_on_back_pressed)
	hbox.add_child(btn_back)

func _build_main_content():
	var root := HBoxContainer.new()
	root.anchor_right  = 1.0
	root.anchor_bottom = 1.0
	root.offset_top    = 80
	root.offset_bottom = -80
	root.add_theme_constant_override("separation", 0)
	root.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var left_margin := MarginContainer.new()
	left_margin.size_flags_horizontal    = Control.SIZE_EXPAND_FILL
	left_margin.size_flags_stretch_ratio = 1.0
	left_margin.add_theme_constant_override("margin_left",   30)
	left_margin.add_theme_constant_override("margin_right",  20)
	left_margin.add_theme_constant_override("margin_top",    24)
	left_margin.add_theme_constant_override("margin_bottom", 16)
	left_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_margin)

	var grid_scroll := ScrollContainer.new()
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid_scroll.size_flags_horizontal  = Control.SIZE_EXPAND_FILL
	grid_scroll.size_flags_vertical    = Control.SIZE_EXPAND_FILL
	left_margin.add_child(grid_scroll)

	hero_grid = GridContainer.new()
	hero_grid.columns = 3  # 5 героев: 3 + 2
	hero_grid.add_theme_constant_override("h_separation", 20)
	hero_grid.add_theme_constant_override("v_separation", 20)
	hero_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.add_child(hero_grid)

	var vsep := ColorRect.new()
	vsep.custom_minimum_size = Vector2(2, 0)
	vsep.color               = Color("#1a3a2a")
	vsep.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vsep.mouse_filter        = Control.MOUSE_FILTER_IGNORE
	root.add_child(vsep)

	_build_right_panel(root)

func _build_right_panel(parent: HBoxContainer):
	var panel := PanelContainer.new()
	panel.size_flags_horizontal    = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical      = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.1

	var s := StyleBoxFlat.new()
	s.bg_color              = Color(0, 0, 0, 0.5)
	s.border_color          = Color("#1a3a2a")
	s.border_width_left     = 1
	s.content_margin_left   = 24
	s.content_margin_right  = 24
	s.content_margin_top    = 22
	s.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", s)
	parent.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 16)
	panel.add_child(root_vbox)

	rp_placeholder = _make_placeholder()
	rp_placeholder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(rp_placeholder)

	rp_content = VBoxContainer.new()
	rp_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp_content.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	rp_content.add_theme_constant_override("separation", 14)
	rp_content.visible = false
	root_vbox.add_child(rp_content)

	_build_rp_hero_info()
	_build_rp_power_section()
	_build_rp_deck_section()

func _make_placeholder() -> Control:
	var lbl := Label.new()
	lbl.text                 = "\n\n\n\nВыберите героя"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", GameData.COLOR_TEXT_DESCRIPTION)
	lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl.mouse_filter        = Control.MOUSE_FILTER_IGNORE
	return lbl

func _build_rp_hero_info():
	rp_hero_name = Label.new()
	if font_belwe:
		rp_hero_name.add_theme_font_override("font", font_belwe)
	rp_hero_name.add_theme_font_size_override("font_size", 36)
	rp_hero_name.add_theme_color_override("font_color",          GameData.COLOR_GOLD)
	rp_hero_name.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 0.9))
	rp_hero_name.add_theme_constant_override("shadow_offset_x",    2)
	rp_hero_name.add_theme_constant_override("shadow_offset_y",    2)
	rp_hero_name.add_theme_constant_override("shadow_outline_size", 4)
	rp_hero_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp_content.add_child(rp_hero_name)

	var gold_line := ColorRect.new()
	gold_line.color = GameData.COLOR_GOLD
	gold_line.color.a = 0.4
	gold_line.custom_minimum_size = Vector2(0, 2)
	gold_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp_content.add_child(gold_line)

	var chips_box := HBoxContainer.new()
	chips_box.add_theme_constant_override("separation", 10)
	chips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp_content.add_child(chips_box)

	rp_playstyle = _make_chip("", GameData.COLOR_TEXT_DESCRIPTION, Color(0.15, 0.15, 0.2, 0.9))
	chips_box.add_child(rp_playstyle.get_parent())

	rp_health = _make_chip("", GameData.COLOR_HEALTH, Color(0.25, 0.08, 0.08, 0.9))
	chips_box.add_child(rp_health.get_parent())

	rp_quote_panel = PanelContainer.new()
	var qs := StyleBoxFlat.new()
	qs.bg_color                    = Color(0, 0, 0, 0.35)
	qs.border_color                = GameData.COLOR_GOLD
	qs.border_width_left           = 3
	qs.content_margin_left         = 14
	qs.content_margin_right        = 14
	qs.content_margin_top          = 10
	qs.content_margin_bottom       = 10
	qs.corner_radius_top_right     = 4
	qs.corner_radius_bottom_right  = 4
	rp_quote_panel.add_theme_stylebox_override("panel", qs)
	rp_content.add_child(rp_quote_panel)

	rp_description = Label.new()
	rp_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rp_description.add_theme_font_size_override("font_size", 16)
	rp_description.add_theme_color_override("font_color", GameData.COLOR_TEXT_LIGHT)
	rp_description.add_theme_constant_override("line_spacing", 4)
	rp_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp_quote_panel.add_child(rp_description)

func _build_rp_power_section():
	rp_power_panel = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color                   = Color("#0a1525")
	s.border_color               = GameData.COLOR_MANA
	s.border_width_left          = 2
	s.border_width_right         = 2
	s.border_width_top           = 2
	s.border_width_bottom        = 2
	s.corner_radius_top_left     = 10
	s.corner_radius_top_right    = 10
	s.corner_radius_bottom_left  = 10
	s.corner_radius_bottom_right = 10
	s.content_margin_left        = 18
	s.content_margin_right       = 18
	s.content_margin_top         = 14
	s.content_margin_bottom      = 14
	s.shadow_color               = GameData.COLOR_MANA
	s.shadow_color.a             = 0.25
	s.shadow_size                = 6
	rp_power_panel.add_theme_stylebox_override("panel", s)
	rp_content.add_child(rp_power_panel)

	var pvbox := VBoxContainer.new()
	pvbox.add_theme_constant_override("separation", 10)
	pvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp_power_panel.add_child(pvbox)

	var header := Label.new()
	header.text = "⚡ СИЛА ГЕРОЯ"
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", GameData.COLOR_MANA_BRIGHT)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_child(header)

	var phbox := HBoxContainer.new()
	phbox.add_theme_constant_override("separation", 16)
	phbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	phbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_child(phbox)

	var mana_wrap := _make_big_mana_badge(0, 56)
	mana_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	phbox.add_child(mana_wrap)
	rp_power_cost = mana_wrap.get_node_or_null("ManaLabel") as Label

	var ptxt := VBoxContainer.new()
	ptxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ptxt.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	ptxt.add_theme_constant_override("separation", 4)
	ptxt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phbox.add_child(ptxt)

	rp_power_name = Label.new()
	if font_belwe:
		rp_power_name.add_theme_font_override("font", font_belwe)
	rp_power_name.add_theme_font_size_override("font_size", 22)
	rp_power_name.add_theme_color_override("font_color", GameData.COLOR_GOLD)
	rp_power_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	rp_power_name.add_theme_constant_override("shadow_offset_x", 1)
	rp_power_name.add_theme_constant_override("shadow_offset_y", 1)
	rp_power_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ptxt.add_child(rp_power_name)

	rp_power_desc = Label.new()
	rp_power_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rp_power_desc.add_theme_font_size_override("font_size", 15)
	rp_power_desc.add_theme_color_override("font_color", GameData.COLOR_TEXT_LIGHT)
	rp_power_desc.add_theme_constant_override("line_spacing", 3)
	rp_power_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ptxt.add_child(rp_power_desc)

func _build_rp_deck_section():
	var deck_hdr := HBoxContainer.new()
	deck_hdr.add_theme_constant_override("separation", 8)
	deck_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp_content.add_child(deck_hdr)

	var deck_title := Label.new()
	deck_title.text = "🃏 КОЛОДА ГЕРОЯ"
	deck_title.add_theme_font_size_override("font_size", 14)
	deck_title.add_theme_color_override("font_color", GameData.COLOR_MANA_BRIGHT)
	deck_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_hdr.add_child(deck_title)

	rp_deck_count = Label.new()
	rp_deck_count.text = "0 / 30"
	if font_belwe:
		rp_deck_count.add_theme_font_override("font", font_belwe)
	rp_deck_count.add_theme_font_size_override("font_size", 16)
	rp_deck_count.add_theme_color_override("font_color", GameData.COLOR_GOLD)
	rp_deck_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_hdr.add_child(rp_deck_count)

	_build_mana_curve()

	rp_deck_scroll = ScrollContainer.new()
	rp_deck_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp_deck_scroll.size_flags_horizontal  = Control.SIZE_EXPAND_FILL
	rp_deck_scroll.size_flags_vertical    = Control.SIZE_EXPAND_FILL
	rp_content.add_child(rp_deck_scroll)

	rp_deck_list = VBoxContainer.new()
	rp_deck_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp_deck_list.add_theme_constant_override("separation", 4)
	rp_deck_scroll.add_child(rp_deck_list)

func _build_mana_curve():
	var curve_panel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color                   = Color(0, 0, 0, 0.3)
	s.corner_radius_top_left     = 6
	s.corner_radius_top_right    = 6
	s.corner_radius_bottom_left  = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_left        = 10
	s.content_margin_right       = 10
	s.content_margin_top         = 8
	s.content_margin_bottom      = 6
	curve_panel.add_theme_stylebox_override("panel", s)
	rp_content.add_child(curve_panel)

	rp_mana_curve = HBoxContainer.new()
	rp_mana_curve.add_theme_constant_override("separation", 4)
	rp_mana_curve.alignment = BoxContainer.ALIGNMENT_CENTER
	rp_mana_curve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curve_panel.add_child(rp_mana_curve)

	for i in range(8):
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.add_theme_constant_override("separation", 2)
		col.custom_minimum_size = Vector2(28, 48)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rp_mana_curve.add_child(col)

		var bar := ColorRect.new()
		bar.color = GameData.COLOR_MANA_BRIGHT
		bar.custom_minimum_size = Vector2(24, 0)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.name = "Bar"
		col.add_child(bar)

		var lbl := Label.new()
		lbl.text = "7+" if i == 7 else str(i)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", GameData.COLOR_TEXT_DESCRIPTION)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(lbl)

func _update_mana_curve(deck: Array) -> void:
	var buckets := [0, 0, 0, 0, 0, 0, 0, 0]
	for card in deck:
		var c: int = card.get("cost", 0)
		var idx: int = clamp(c, 0, 7)
		buckets[idx] += 1

	var max_count: int = buckets.max()
	if max_count == 0:
		max_count = 1

	const MAX_BAR_H := 36.0
	for i in range(8):
		var col := rp_mana_curve.get_child(i) as VBoxContainer
		var bar := col.get_node("Bar") as ColorRect
		var target_h: float = (float(buckets[i]) / float(max_count)) * MAX_BAR_H
		var tw := create_tween()
		tw.tween_property(bar, "custom_minimum_size:y", target_h, 0.3) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _make_mana_badge(cost: int) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(36, 36)
	wrap.mouse_filter        = Control.MOUSE_FILTER_IGNORE

	if ResourceLoader.exists(PATH_ICON_MANA):
		var icon := TextureRect.new()
		icon.texture      = load(PATH_ICON_MANA)
		icon.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(icon)

		var lbl := Label.new()
		lbl.text                 = str(cost)
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color",          Color.WHITE)
		lbl.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 1.0))
		lbl.add_theme_constant_override("shadow_offset_x",    1)
		lbl.add_theme_constant_override("shadow_offset_y",    1)
		lbl.add_theme_constant_override("shadow_outline_size", 4)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(lbl)
	else:
		var bg := ColorRect.new()
		bg.color = GameData.COLOR_MANA
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(bg)

		var lbl := Label.new()
		lbl.text                 = str(cost)
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color",          Color.WHITE)
		lbl.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 1.0))
		lbl.add_theme_constant_override("shadow_offset_x",    1)
		lbl.add_theme_constant_override("shadow_offset_y",    1)
		lbl.add_theme_constant_override("shadow_outline_size", 4)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(lbl)
	return wrap

func _make_big_mana_badge(cost: int, badge_size: int) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(badge_size, badge_size)
	wrap.mouse_filter        = Control.MOUSE_FILTER_IGNORE

	if ResourceLoader.exists(PATH_ICON_MANA):
		var icon := TextureRect.new()
		icon.texture      = load(PATH_ICON_MANA)
		icon.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(icon)
	else:
		var bg := ColorRect.new()
		bg.color = GameData.COLOR_MANA
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(bg)

	var lbl := Label.new()
	lbl.name = "ManaLabel"
	lbl.text = str(cost)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	if font_belwe:
		lbl.add_theme_font_override("font", font_belwe)
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color",          Color.WHITE)
	lbl.add_theme_color_override("font_shadow_color",   Color(0, 0, 0, 1.0))
	lbl.add_theme_constant_override("shadow_offset_x",    2)
	lbl.add_theme_constant_override("shadow_offset_y",    2)
	lbl.add_theme_constant_override("shadow_outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)
	return wrap

func _make_chip(text: String, fg: Color, bg: Color) -> Label:
	var panel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color                   = bg
	s.border_color               = fg
	s.border_color.a             = 0.6
	s.border_width_left          = 1
	s.border_width_right         = 1
	s.border_width_top           = 1
	s.border_width_bottom        = 1
	s.corner_radius_top_left     = 12
	s.corner_radius_top_right    = 12
	s.corner_radius_bottom_left  = 12
	s.corner_radius_bottom_right = 12
	s.content_margin_left        = 12
	s.content_margin_right       = 12
	s.content_margin_top         = 4
	s.content_margin_bottom      = 4
	panel.add_theme_stylebox_override("panel", s)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", fg)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl)
	return lbl

func _build_footer():
	var footer := Control.new()
	footer.anchor_left   = 0.0
	footer.anchor_right  = 1.0
	footer.anchor_top    = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_top    = -80
	add_child(footer)

	var line := ColorRect.new()
	line.color         = Color("#1a3a2a")
	line.anchor_right  = 1.0
	line.offset_bottom = 2
	line.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	footer.add_child(line)

	var warn_hbox := HBoxContainer.new()
	warn_hbox.position = Vector2(30, 28)
	warn_hbox.add_theme_constant_override("separation", 8)
	warn_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(warn_hbox)

	for item: Array in [["⚠", 18], ["ВНИМАНИЕ: АНОМАЛЬНАЯ АКТИВНОСТЬ ПОВЫШЕНА", 13]]:
		var lbl := Label.new()
		lbl.text = item[0]
		lbl.add_theme_font_size_override("font_size", item[1])
		lbl.add_theme_color_override("font_color", Color("#f0c040"))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warn_hbox.add_child(lbl)

	btn_play = _make_footer_button(PATH_BTN_PLAY, "  ИГРАТЬ  ")
	btn_play.anchor_left   = 0.5
	btn_play.anchor_right  = 0.5
	btn_play.anchor_top    = 0.5
	btn_play.anchor_bottom = 0.5
	btn_play.offset_left   = -150
	btn_play.offset_right  = 150
	btn_play.offset_top    = -32
	btn_play.offset_bottom = 32
	btn_play.pressed.connect(_on_play_pressed)
	btn_play.visible = false
	btn_play.modulate.a = 0.0
	footer.add_child(btn_play)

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
	vec2 size = px * line_thickness;
	float outline = 0.0;
	outline += texture(TEXTURE, UV + vec2(-size.x, 0.0)).a;
	outline += texture(TEXTURE, UV + vec2( size.x, 0.0)).a;
	outline += texture(TEXTURE, UV + vec2(0.0, -size.y)).a;
	outline += texture(TEXTURE, UV + vec2(0.0,  size.y)).a;
	outline += texture(TEXTURE, UV + vec2(-size.x, -size.y)).a;
	outline += texture(TEXTURE, UV + vec2( size.x,  size.y)).a;
	outline += texture(TEXTURE, UV + vec2(-size.x,  size.y)).a;
	outline += texture(TEXTURE, UV + vec2( size.x, -size.y)).a;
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
	if ResourceLoader.exists(tex_path):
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
	label.add_theme_color_override("font_color",          Color(0.7, 0.95, 0.2, 1.0))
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

func _animate_btn_glow(btn: TextureButton, value: float):
	create_tween().tween_property(btn.material, "shader_parameter/glow_intensity", value, 0.25)

func _build_card_preview_popup() -> void:
	card_preview = CardPreview.new()
	card_preview.scale = Vector2(PREVIEW_SCALE, PREVIEW_SCALE)
	card_preview.visible = false
	card_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_preview.z_index = 100
	add_child(card_preview)

func _show_card_preview(card_data: Dictionary, origin_global_pos: Vector2) -> void:
	preview_visible = true
	card_preview.visible = true
	card_preview.set_card(card_data)
	_position_preview_popup(origin_global_pos)

	card_preview.modulate.a = 0.0
	create_tween().tween_property(card_preview, "modulate:a", 1.0, 0.15)

func _hide_card_preview() -> void:
	preview_visible = false
	card_preview.visible = false

func _position_preview_popup(origin_global: Vector2) -> void:
	var vp := get_viewport_rect().size
	var pw := CardPreview.BASE_SIZE.x * PREVIEW_SCALE
	var ph := CardPreview.BASE_SIZE.y * PREVIEW_SCALE

	var pos_x := origin_global.x - pw - 24.0
	var pos_y := origin_global.y - ph / 2.0

	if pos_x < 20.0:
		pos_x = origin_global.x + 24.0
	if pos_x + pw > vp.x - 20.0:
		pos_x = vp.x - pw - 20.0

	pos_y = clamp(pos_y, 20.0, vp.y - ph - 20.0)
	card_preview.position = Vector2(pos_x, pos_y)

func _populate_heroes():
	hero_cards.clear()
	for hero in GameData.heroes:
		var card = HeroCardScene.instantiate()
		hero_grid.add_child(card)
		card.setup(hero)
		card.hero_selected.connect(_on_hero_selected)
		hero_cards.append(card)

func _on_hero_selected(hero: Dictionary):
	GameData.selected_hero = hero
	for card in hero_cards:
		card.set_selected(card.hero_data.get("id", "") == hero.get("id", ""))
	_update_right_panel(hero)
	_show_play_button()

func _show_play_button():
	if btn_play == null:
		return
	if btn_play.visible:
		var t := create_tween()
		t.tween_property(btn_play, "scale", Vector2(1.08, 1.08), 0.1)
		t.tween_property(btn_play, "scale", Vector2(1.0, 1.0), 0.1)
		return
	btn_play.visible = true
	btn_play.scale = Vector2(0.85, 0.85)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(btn_play, "modulate:a", 1.0, 0.25)
	tw.tween_property(btn_play, "scale", Vector2(1.0, 1.0), 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_right_panel(hero: Dictionary):
	rp_placeholder.visible = false
	rp_content.visible     = true

	rp_hero_name.text = hero.get("name", "").to_upper()

	rp_playstyle.text = "%s %s" % [
		_playstyle_icon(hero.get("playstyle", "")),
		hero.get("playstyle", "").to_upper()
	]
	rp_health.text = "🧠 %d %s" % [hero.get("health", 30), GameData.LABEL_HEALTH]

	rp_description.text = hero.get("description", "")

	var hero_color: Color = hero.get("color", GameData.COLOR_MANA)
	var ps := rp_power_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if ps:
		ps.border_color = hero_color.lightened(0.15)
		ps.shadow_color = hero_color
		ps.shadow_color.a = 0.3

	var power: Dictionary = hero.get("hero_power", {})
	rp_power_name.text = power.get("name", "")
	rp_power_cost.text = str(power.get("cost", 0))
	rp_power_desc.text = power.get("description", "")

	var full_deck := GameData.get_full_deck(hero)
	rp_deck_count.text = "%d / 30" % full_deck.size()
	_update_mana_curve(full_deck)

	_populate_full_deck(hero)

	rp_content.modulate.a = 0.0
	create_tween().tween_property(rp_content, "modulate:a", 1.0, 0.2)

func _populate_full_deck(hero: Dictionary):
	for child in rp_deck_list.get_children():
		child.queue_free()

	# Используем display list с count
	var display_list := GameData.get_deck_display_list(hero)

	# Разделяем на нейтральные и классовые
	var neutral_ids: Dictionary = {}
	for nc in GameData.neutral_cards:
		neutral_ids[nc.get("id", "")] = true

	var neutrals: Array = []
	var class_cards: Array = []
	for card in display_list:
		if neutral_ids.has(card.get("id", "")):
			neutrals.append(card)
		else:
			class_cards.append(card)

	_add_deck_section_header("Общие карты (%d)" % neutrals.size())
	for card_data in neutrals:
		_add_deck_row(card_data)

	_add_deck_section_header("Классовые карты (%d)" % class_cards.size())
	for card_data in class_cards:
		_add_deck_row(card_data)

func _add_deck_section_header(text: String):
	var lbl := Label.new()
	lbl.text                 = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", GameData.COLOR_TEXT_DESCRIPTION)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 4)
	margin.add_child(lbl)
	rp_deck_list.add_child(margin)

func _add_deck_row(card_data: Dictionary):
	var item = DeckCardItemScene.instantiate()
	rp_deck_list.add_child(item)
	item.setup(card_data)
	item.show_preview.connect(func(data: Dictionary):
		_show_card_preview(data, get_global_mouse_position())
	)
	item.hide_preview.connect(_hide_card_preview)

func _input(event: InputEvent):
	if event is InputEventMouseMotion and preview_visible:
		_position_preview_popup(event.global_position)

func _on_play_pressed():
	if GameData.selected_hero.is_empty():
		return
	if GameData.game_mode == "network":
		get_tree().change_scene_to_file("res://scenes/multiplayer_lobby.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/battle/battle.tscn")

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _make_separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.add_theme_color_override("separator", Color("#1a3a2a"))
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep

func _playstyle_icon(playstyle: String) -> String:
	match playstyle.to_lower():
		"агрессия":  return "⚔"
		"контроль":  return "🛡"
		"рандом":    return "🎲"
		"комбо":     return "⚡"
		"мид-рэнж":  return "⚖"
		"поддержка": return "💚"
		_:           return ">"
