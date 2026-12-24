# =============================================================================
# weapon_card_data.gd — Карта оружия героя
# =============================================================================
class_name WeaponCardData
extends CardData

@export var weapon_attack: int = 1
@export var durability: int = 1

func _init() -> void:
	card_type = CardType.WEAPON
