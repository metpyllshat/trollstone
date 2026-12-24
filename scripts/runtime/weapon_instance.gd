# =============================================================================
# weapon_instance.gd — Оружие героя в текущей партии
# =============================================================================
class_name WeaponInstance
extends CardInstance

var attack: int
var durability: int
var permanent := false
var lethal_strike := false
var immune_on_attack := false

func _init(card_data: WeaponCardData, owner: String) -> void:
	super._init(card_data, owner)
	attack = card_data.weapon_attack
	durability = card_data.durability
	immune_on_attack = "immune_on_attack" in card_data.traits

func is_weapon_instance() -> bool:
	return true

func consume_durability() -> bool:
	if permanent: return false
	durability -= 1
	return durability <= 0
