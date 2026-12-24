class_name DeckIndicator
extends Control

var _count: Label
var _stack: Array[TextureRect] = []

func _ready() -> void:
	for i in range(5):
		var layer := BattleArt.picture(self, BattleArt.ui("card_back"), Rect2(7-i*1.7, 10-i*2.6, 114,165))
		layer.modulate = Color.WHITE.darkened(.4)
		_stack.append(layer)
	_count = BattleArt.label(self, "", Rect2(10,112,98,44), 28, Color("fff5c7"), 7)
	mouse_filter = MOUSE_FILTER_STOP

func update_count(count: int) -> void:
	_count.text = str(count)
	tooltip_text = "Карт в колоде — %d" % count
	var layers := mini(5, ceili(count / 6.0))
	for i in range(_stack.size()):
		_stack[i].visible = i < layers
		_stack[i].modulate = Color.WHITE.darkened(0. if i == layers-1 else .46)
