# =============================================================================
# effect_heal.gd — Лечение
# =============================================================================
class_name EffectHeal
extends Effect

@export var amount: int = 1
@export var heal_all_friendly: bool = false
@export var heal_friendly_hero: bool = false

func execute(ctx: Dictionary) -> void:
	var source = _get_source(ctx)
	var state := _get_state(ctx)
	if state == null: return
	if heal_friendly_hero:
		var player := _get_player(ctx)
		if player and player.hero:
			var hero_heal := player.hero.heal(amount)
			if hero_heal > 0:
				BattleEvents.healing_done.emit(source, player.hero, hero_heal)
		return

	var targets := _resolve_targets(ctx)
	for t in targets:
		if t == null: continue
		var healed: int = t.heal(amount)
		if healed > 0:
			BattleEvents.healing_done.emit(source, t, healed)

func _resolve_targets(ctx: Dictionary) -> Array:
	var pid: String = ctx.get("player_id", "")
	var state := _get_state(ctx)

	if heal_all_friendly:
		var result: Array = []
		var p := _get_player(ctx)
		if p and p.hero: result.append(p.hero)
		for m in state.get_friendly_minions(pid):
			result.append(m)
		return result

	var t = _get_target(ctx)
	return [t] if t != null else []
