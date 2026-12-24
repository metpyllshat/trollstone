# =============================================================================
# zone_placeholder.gd — ВРЕМЕННАЯ заглушка зоны (рука/поле)
# Будет заменена на hand_layout / board_layout на шаге 5.
# =============================================================================
class_name ZonePlaceholder
extends Control

var _label: Label

func _ready() -> void:
	custom_minimum_size = Vector2(0, 80)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.25)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", GameData.COLOR_TEXT_DESCRIPTION)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

func set_count(hand_count: int, label: String, deck_count: int = -1) -> void:
	if deck_count >= 0:
		_label.text = "%s: %d карт   (Колода: %d)" % [label, hand_count, deck_count]
	else:
		_label.text = "%s: %d карт" % [label, hand_count]
