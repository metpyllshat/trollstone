class_name EffectStuttering
extends Effect

@export var damage := 1
@export var repeat_chance := 0.5

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	for i in range(64):
		DamageSystem.missiles(state, ctx.source, ctx.player_id, 1, damage, damage)
		if _get_opponent(ctx).hero.is_dead() or state.rng.randf() >= repeat_chance: break
