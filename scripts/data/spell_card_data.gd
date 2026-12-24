# =============================================================================
# spell_card_data.gd — Заклинание
# =============================================================================
class_name SpellCardData
extends CardData

@export var spell_school: String = "Наезд"

## Это секрет?
@export var is_secret: bool = false
@export var secret_trigger: String = ""  # "on_enemy_spell", "on_hero_attacked" и т.д.

func _init():
	card_type = CardType.SPELL
