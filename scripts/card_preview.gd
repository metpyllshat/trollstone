# Общая карта для выбора героя, руки, раскопки и увеличенного просмотра.
class_name CardPreview
extends Control

const BASE_SIZE := Vector2(560, 747)
const FRAME := "res://assets/ui/card_frame.png"
@export var art_rect := Rect2(74, 55, 413, 334)
@export var name_rect := Rect2(74, 361, 412, 65)
@export var desc_rect := Rect2(109, 477, 342, 158)
@export var type_rect := Rect2(182, 648, 195, 57)
@export var mana_rect := Rect2(2, 0, 140, 140)
@export var attack_rect := Rect2(12, 594, 130, 130)
@export var health_rect := Rect2(424, 581, 128, 145)
var face: TextureRect
var frame: TextureRect
var shadow: TextureRect
var _cost: Label
var _title: Label
var _description: Label
var _kind: Label
var _atk: Label
var _hp: Label
var _gem: Label
var _shader: ShaderMaterial

func _ready() -> void:
	custom_minimum_size = BASE_SIZE
	size = BASE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	var tex := BattleArt.texture(FRAME)
	var base := Rect2(Vector2.ZERO, BASE_SIZE)
	shadow = BattleArt.picture(self, tex, Rect2(Vector2(8,19), BASE_SIZE))
	shadow.modulate = Color(0.02,0.01,0.04,.66)
	if not tex:
		var panel := Panel.new()
		panel.mouse_filter = MOUSE_FILTER_IGNORE
		panel.position = Vector2(40,34)
		panel.size = Vector2(480,680)
		panel.add_theme_stylebox_override("panel", GameData.create_button_stylebox(Color("35282b"), Color("bc9256"), 7))
		add_child(panel)
	face = BattleArt.picture(self, null, art_rect)
	frame = BattleArt.picture(self, tex, base)
	_title = BattleArt.label(self, "", name_rect, 36, Color("fff0c8"), 7)
	_title.clip_text = true
	_description = BattleArt.label(self, "", desc_rect, 34, Color("fff1d4"), 4, false)
	_description.add_theme_constant_override("line_spacing", -2)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.clip_text = true
	_kind = BattleArt.label(self, "", type_rect, 27, Color("fff1c4"), 5)
	_kind.clip_text = true
	_gem = BattleArt.label(self, "◆", Rect2(245,416,70,54), 44, Color.WHITE, 8, false)
	_cost = BattleArt.badge(self, "mana", mana_rect, 77)
	_atk = BattleArt.badge(self, "attack", attack_rect, 66)
	_hp = BattleArt.badge(self, "health", health_rect, 66)

func set_card(data: Dictionary) -> void:
	if not is_node_ready(): await ready
	var kind := String(data.get("type", ""))
	var id := String(data.get("id", ""))
	_shader = BattleArt.paint(face, BattleArt.art(id, data.get("portrait_path", "")), 0)
	var rarity := maxi(0, CardData.Rarity.keys().find(String(data.get("rarity","common")).to_upper()))
	_gem.add_theme_color_override("font_color", BattleArt.RARITY[rarity])
	_shader.set_shader_parameter("shine", .18 * rarity)
	_title.text = String(data.get("name", "???")).replace("🤓","")
	_fit(_title, name_rect, 37)
	_description.text = data.get("description", "")
	_fit(_description, desc_rect, 34, true)
	match kind:
		"minion": _kind.text = data.get("tribe", "Урод")
		"spell": _kind.text = "Секрет" if "секрет" in data.get("keywords", []) else data.get("spell_school", "")
		"weapon": _kind.text = "Оружие"
		"hero_card": _kind.text = "Герой"
		_: _kind.text = ""
	_fit(_kind, type_rect, 27)
	var cost: int = data.get("cost", 0)
	var original: int = data.get("base_cost", cost)
	_cost.text = str(cost)
	_cost.add_theme_color_override("font_color", Color("ccff73") if cost < original else (Color("ff8975") if cost > original else Color.WHITE))
	_atk.get_parent().visible = kind in ["weapon", "minion"]
	_hp.get_parent().visible = _atk.get_parent().visible
	(_hp.get_parent() as TextureRect).texture = BattleArt.ui("durability" if kind == "weapon" else "health")
	_atk.text = str(data.get("attack", 0))
	_hp.text = str(data.get("durability" if kind == "weapon" else "health", 0))

func set_tilt(offset: Vector2) -> void:
	if _shader: _shader.set_shader_parameter("tilt", offset)
	shadow.position = Vector2(8,19) - offset * 12.

func _fit(node: Label, area: Rect2, maximum: int, wrap := false) -> void:
	var font := node.get_theme_font("font")
	var fs := maximum
	while fs > 14:
		var bounds := font.get_multiline_string_size(node.text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x if wrap else -1., fs)
		if bounds.x <= area.size.x - 1 and bounds.y <= area.size.y: break
		fs -= 1
	node.add_theme_font_size_override("font_size", fs)
	node.size = area.size
