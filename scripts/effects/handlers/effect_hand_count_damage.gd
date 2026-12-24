class_name EffectHandCountDamage
extends Effect

func execute(ctx: Dictionary) -> void:
	var p := _get_player(ctx)
	DamageSystem.missiles(_get_state(ctx), ctx.source, p.player_id, p.hand.size())
