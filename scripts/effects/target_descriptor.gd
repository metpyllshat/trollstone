# =============================================================================
# target_descriptor.gd — Описание того, КАКУЮ цель ищет эффект/карта
# =============================================================================
class_name TargetDescriptor
extends Resource

# Стороны
const SIDE_ANY      := 0
const SIDE_FRIENDLY := 1
const SIDE_ENEMY    := 2

# Типы целей
const TYPE_ANY       := 0
const TYPE_MINION    := 1
const TYPE_HERO      := 2
const TYPE_CHARACTER := 3  # миньон ИЛИ герой

@export_enum("Любая:0", "Союзная:1", "Вражеская:2") var side: int = SIDE_ANY
@export_enum("Любой:0", "Миньон:1", "Герой:2", "Персонаж:3") var target_type: int = TYPE_CHARACTER

@export_group("Filters")
@export var requires_taunt: bool = false
@export var min_attack: int = -1
@export var max_attack: int = -1
@export var min_cost: int = -1
@export var max_cost: int = -1

@export var exclude_friendly_hero := false

func matches(target, asking_player_id: String, targeted := true) -> bool:
	if not (target is MinionInstance or target is HeroInstance):
		return false

	if target is MinionInstance:
		if target.pending_destroy or target.current_health <= 0: return false
		if targeted and target.has_stealth and target.owner_id != asking_player_id: return false
	elif target.is_dead() or (exclude_friendly_hero and target.owner_id == asking_player_id):
		return false
	# Сторона
	match side:
		SIDE_FRIENDLY:
			if target.owner_id != asking_player_id: return false
		SIDE_ENEMY:
			if target.owner_id == asking_player_id: return false

	# Тип
	var is_minion: bool = target.has_method("is_minion_instance") and target.is_minion_instance()
	var is_hero: bool   = target.has_method("is_hero_instance")  and target.is_hero_instance()

	match target_type:
		TYPE_MINION:
			if not is_minion: return false
		TYPE_HERO:
			if not is_hero: return false
		TYPE_CHARACTER:
			if not (is_minion or is_hero): return false

	# Атака (только для миньонов)
	if is_minion:
		if min_attack >= 0 and target.attack < min_attack: return false
		if max_attack >= 0 and target.attack > max_attack: return false
		if requires_taunt and not target.has_taunt: return false
	if target is CardInstance:
		if min_cost >= 0 and target.current_cost < min_cost: return false
		if max_cost >= 0 and target.current_cost > max_cost: return false

	return true
