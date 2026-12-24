# =============================================================================
# hero_card_data.gd — Карта перевоплощения героя
# =============================================================================
class_name HeroCardData
extends CardData

@export var replacement_name: String = ""
@export var replacement_health: int = 30
@export var replacement_power: HeroPowerData = null
@export var armor_gain: int = 0
@export var max_health_bonus: int = 0
@export var heal_amount: int = 0
@export var hero_attack_bonus: int = 0
@export var upkeep_damage: int = 0

func _init() -> void:
	card_type = CardType.HERO_CARD
