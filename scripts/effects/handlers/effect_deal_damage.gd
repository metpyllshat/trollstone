# =============================================================================
# effect_deal_damage.gd — Нанесение урона
# =============================================================================
class_name EffectDealDamage
extends Effect

@export var amount: int = 1

## Если true — наносится по случайной цели (с фильтром target_descriptor)
@export var random_target: bool = false

## Если true — наносится по ВСЕМ целям из target_descriptor (AoE)
@export var hit_all: bool = false
@export var target_count: int = 1

func execute(ctx: Dictionary) -> void:
	var source = _get_source(ctx)
	var state := _get_state(ctx)
	if state == null: return

	var base := amount
	match spec.get("scale", ""):
		"hero_attack": base = _get_player(ctx).hero.attack
		"enemy_spells": base = _get_opponent(ctx).hand.filter(func(c): return c.data is SpellCardData).size()
	for t in _resolve_targets(ctx):
		DamageSystem.deal(state, source, t, base + DamageSystem.spell_bonus(ctx))

func _resolve_targets(ctx: Dictionary) -> Array:
	var state := _get_state(ctx)
	var pid: String = ctx.get("player_id", "")

	# AoE
	if hit_all and target_descriptor:
		var pool: Array = state.get_all_characters()
		return pool.filter(func(c): return target_descriptor.matches(c, pid, false))

	# Случайная цель
	if random_target and target_descriptor:
		var pool: Array = state.get_all_characters()
		var matched: Array = pool.filter(func(c): return target_descriptor.matches(c, pid, false))
		if matched.is_empty(): return []
		var chosen: Array = []
		for index in range(min(max(1, target_count), matched.size())):
			var pick := state.rng.randi_range(0, matched.size() - 1)
			chosen.append(matched[pick])
			matched.remove_at(pick)
		return chosen

	# Иначе — цель из ctx (выбранная игроком)
	var t = _get_target(ctx)
	return [t] if t != null else []
