# =============================================================================
# minion_instance.gd — Миньон на столе
# =============================================================================
class_name MinionInstance
extends CardInstance

# --- Текущие статы (могут меняться) ---
var attack: int                 # ЯРОСТЬ
var max_health: int             # ПСИХИКА (потолок)
var current_health: int

# --- Состояние ---
var attacks_this_turn: int = 0
var max_attacks_per_turn: int = 1   # 2 для windfury
var summoning_sickness: bool = true # «болезнь призыва»
var summoned_this_turn: bool = true
var is_frozen: bool = false
var pending_destroy: bool = false   # помечен на смерть, ждёт обработки
var skip_thaw := false
var silenced := false
var aura_bonus := 0
var periodic_damage: Array[Dictionary] = []
# При взаимном убийстве не удерживаем второй экземпляр в памяти.
var _damage_source: WeakRef
var last_damage_source:
	get: return _damage_source.get_ref() if _damage_source else null
	set(value): _damage_source = weakref(value) if value != null else null

# --- Кейворды (копии из data, чтобы можно было silence) ---
var has_taunt: bool
var has_charge: bool
var has_rush: bool
var has_divine_shield: bool
var has_windfury: bool
var has_stealth: bool
var has_poisonous: bool
var has_lifesteal: bool

# --- Активные триггеры/эффекты (для silence) ---
var active_triggers: Array = []
var active_deathrattles: Array = []

func _init(minion_data: MinionCardData, owner: String):
	super._init(minion_data, owner)
	attack         = minion_data.base_attack
	max_health     = minion_data.base_health
	current_health = max_health

	has_taunt          = minion_data.has_taunt
	has_charge         = minion_data.has_charge
	has_rush           = minion_data.has_rush
	has_divine_shield  = minion_data.has_divine_shield
	has_windfury       = minion_data.has_windfury
	has_stealth        = minion_data.has_stealth
	has_poisonous      = minion_data.has_poisonous
	has_lifesteal      = minion_data.has_lifesteal

	active_triggers = minion_data.triggers.duplicate()
	active_deathrattles = minion_data.deathrattle_effects.duplicate()
	if has_windfury: max_attacks_per_turn = 2
	# Натиск/рывок — не болеют призывом для атак
	if has_charge or has_rush: summoning_sickness = false

func has_trait(trait_name: String) -> bool:
	return not silenced and trait_name in data.traits

func is_minion_instance() -> bool: return true

func can_attack() -> bool:
	if pending_destroy or current_health <= 0: return false
	if is_frozen: return false
	if attack <= 0: return false
	if summoned_this_turn and not (has_charge or has_rush): return false
	return attacks_this_turn < max_attacks_per_turn

func take_damage(amount: int) -> int:
	if amount <= 0: return 0
	if has_divine_shield:
		has_divine_shield = false
		return 0
	if has_trait("max_two_damage"): amount = mini(2, amount)
	current_health -= amount
	if current_health <= 0:
		pending_destroy = true
	return amount

func heal(amount: int) -> int:
	if amount <= 0 or current_health >= max_health: return 0
	var actual = min(amount, max_health - current_health)
	current_health += actual
	return actual

func silence() -> void:
	silenced = true
	is_frozen = false
	skip_thaw = false
	periodic_damage.clear()
	attack = data.base_attack + aura_bonus
	max_health = data.base_health + aura_bonus
	current_health = mini(current_health, max_health)
	has_taunt = false
	has_charge = false
	has_rush = false
	has_divine_shield = false
	has_windfury = false
	has_stealth = false
	has_poisonous = false
	has_lifesteal = false
	max_attacks_per_turn = 1
	summoning_sickness = summoned_this_turn
	active_triggers.clear()
	active_deathrattles.clear()
