# =============================================================================
# hero_instance.gd — Герой на борде
# =============================================================================
class_name HeroInstance
extends RefCounted

var owner_id: String
var hero_id: StringName
var hero_name: String
var max_health: int = 30           # ПСИХИКА
var current_health: int = 30
var armor: int = 0
var attack: int = 0                # обычно 0, появляется от оружия
var weapon: WeaponInstance = null
var temporary_attack: int = 0
var upkeep_damage: int = 0
var attacks_this_turn: int = 0
var max_attacks_per_turn: int = 1
var is_immune: bool = false
var is_frozen := false
var skip_thaw := false
var form_id: StringName
var damage_limit := 0
var extra_damage := 0
var redirect_id := -1
var thorn_shield := 0

# Сила героя
var hero_power_data: HeroPowerData = null
var hero_power_used_this_turn: bool = false

func is_minion_instance() -> bool: return false
func is_hero_instance()   -> bool: return true

func take_damage(amount: int) -> int:
	if is_immune or amount <= 0: return 0
	if extra_damage > 0: amount += extra_damage
	if damage_limit > 0: amount = mini(amount, damage_limit)
	var remaining := amount
	if thorn_shield > 0:
		var blocked := mini(thorn_shield, remaining)
		thorn_shield -= blocked
		remaining -= blocked
	if armor > 0:
		var absorbed = min(armor, remaining)
		armor -= absorbed
		remaining -= absorbed
	current_health -= remaining
	return remaining

func heal(amount: int) -> int:
	if amount <= 0 or current_health >= max_health: return 0
	var actual = min(amount, max_health - current_health)
	current_health += actual
	return actual

func is_dead() -> bool:
	return current_health <= 0

func equip_weapon(new_weapon: WeaponInstance) -> void:
	weapon = new_weapon
	attack = (new_weapon.attack if new_weapon else 0) + temporary_attack

func lose_weapon() -> void:
	weapon = null
	attack = temporary_attack

func add_temporary_attack(amount: int) -> void:
	temporary_attack += amount
	attack += amount

func clear_temporary_attack() -> void:
	attack = max(0, attack - temporary_attack)
	temporary_attack = 0
