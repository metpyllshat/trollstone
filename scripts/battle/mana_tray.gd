class_name ManaTray
extends Control

var gems: Array[TextureRect] = []
var _count: Label
var _text: Label

func _ready() -> void:
	_count = BattleArt.label(self, "", Rect2(-79,-5,73,40), 23, Color("ddffa5"))
	_text = BattleArt.label(self, "", Rect2(-40,34,303,26), 17, Color("bcefff"))
	for i in range(10):
		gems.append(BattleArt.picture(self, BattleArt.ui("mana"), Rect2(1+i*31.4,-1,31,31)))

func update_mana(p: PlayerState) -> void:
	var total := p.get_total_available_mana()
	_count.text = "%d/%d" % [total, p.max_mana]
	_text.text = ""
	if p.locked_this_turn > 0: _text.text = "Подо льдом  %d" % p.locked_this_turn
	elif p.temp_mana > 0: _text.text = "Временная мана  +%d" % p.temp_mana
	for i in range(10):
		var gem := gems[i]
		var frozen := i >= p.max_mana - p.locked_this_turn and i < p.max_mana
		gem.texture = BattleArt.ui("mana_locked" if frozen else "mana")
		gem.modulate = Color.WHITE if i < total or frozen else (Color(.48,.48,.48) if i < p.max_mana else Color(.5,.5,.6,.22))
		gem.pivot_offset = gem.size*.5
		if i < total and gem.scale.x < 1:
			gem.create_tween().tween_property(gem, "scale", Vector2.ONE, .32).set_delay(i*.025).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif i >= total: gem.scale = Vector2.ONE*.82
