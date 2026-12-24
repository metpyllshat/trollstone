class_name EffectDestroy
extends Effect

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	var target = _get_target(ctx)
	if spec.get("random_enemy", false):
		target = state.pick(state.get_enemy_minions(ctx.player_id))
	if target is MinionInstance: DamageSystem.destroy(ctx.source, target)
