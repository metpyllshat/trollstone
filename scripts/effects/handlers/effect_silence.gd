class_name EffectSilence
extends Effect

func execute(ctx: Dictionary) -> void:
	var t = _get_target(ctx)
	var state := _get_state(ctx)
	if not state.in_play(t): return
	if t is MinionInstance:
		t.silence()
		BoardSystem.refresh_auras(state)
		BattleEvents.minion_silenced.emit(t)
	elif t is HeroInstance and spec.get("block_hero", false):
		state.get_player(t.owner_id).block_next_turn = true
		BattleEvents.animation_requested.emit({"kind": "block_self", "target": t})
