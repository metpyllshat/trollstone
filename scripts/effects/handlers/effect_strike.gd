class_name EffectStrike
extends Effect

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	var p := _get_player(ctx)
	var hero := p.hero
	var source = ctx.source
	match spec.op:
		"self_damage":
			DamageSystem.deal(state, source, hero, spec.amount)
		"drain":
			var drained := DamageSystem.deal(state, source, _get_opponent(ctx).hero, spec.amount)
			if drained > 0: BoardSystem.buff(source, 0, drained)
		"retaliate":
			DamageSystem.deal(state, source, DamageSystem.killer(state, source), spec.amount)
		"shots":
			DamageSystem.missiles(state, source, p.player_id, spec.count, spec.min, spec.max, DamageSystem.spell_bonus(ctx))
		"duel":
			var other = state.pick(DamageSystem.enemies(state, p.player_id))
			if other == null: return
			var retaliation: int = other.attack
			DamageSystem.deal(state, source, other, hero.attack + DamageSystem.spell_bonus(ctx))
			DamageSystem.deal(state, other, hero, retaliation)
		"weapon_buff":
			if hero.weapon:
				hero.weapon.attack += spec.amount
				hero.equip_weapon(hero.weapon)
		"permanent_weapon":
			if hero.weapon:
				hero.weapon.permanent = true
				hero.weapon.immune_on_attack = true
		"lethal_strike":
			if hero.weapon: hero.weapon.lethal_strike = true
	if spec.op in ["weapon_buff", "permanent_weapon", "lethal_strike"]:
		BattleEvents.animation_requested.emit({"kind": "weapon", "target": hero})
