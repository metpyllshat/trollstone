class_name EffectBoard
extends Effect

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	var p := _get_player(ctx)
	match spec.op:
		"steal_random":
			BoardSystem.change_owner(state, p, state.pick(state.get_enemy_minions(p.player_id)))
		"charm":
			if state.rng.randf() < spec.chance:
				BoardSystem.change_owner(state, p, ctx.target)
			else:
				BoardSystem.buff(ctx.target, 2, 0)
		"stealth":
			for m in state.get_friendly_minions(p.player_id):
				m.has_stealth = true
				BattleEvents.minion_stats_changed.emit(m)
		"freeze":
			BoardSystem.freeze(state, ctx.target)
		"freeze_all":
			for target in DamageSystem.enemies(state, p.player_id): BoardSystem.freeze(state, target)
		"silence_all":
			for m in state.get_enemy_minions(p.player_id):
				m.silence()
				BattleEvents.minion_silenced.emit(m)
			BoardSystem.refresh_auras(state)
		"change_board":
			state.board_theme = StringName(spec.theme)
			BattleEvents.animation_requested.emit({"kind": "terrain", "target": p.hero})
		"team_buff":
			for m in state.get_friendly_minions(p.player_id):
				BoardSystem.buff(m, spec.get("attack", 0), spec.get("health", 0))
			if spec.get("include_hero", false):
				p.hero.max_health += spec.health
				p.hero.current_health += spec.health
				BattleEvents.healing_done.emit(ctx.source, p.hero, spec.health)
