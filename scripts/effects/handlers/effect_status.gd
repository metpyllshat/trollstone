class_name EffectStatus
extends Effect

func execute(ctx: Dictionary) -> void:
	var p := _get_player(ctx)
	var enemy := _get_opponent(ctx)
	var focus = p.hero
	match spec.op:
		"redirect": p.hero.redirect_id = ctx.target.instance_id
		"damage_limit": p.hero.damage_limit = spec.amount
		"periodic":
			focus = ctx.target
			focus.periodic_damage.append({"source": ctx.source, "amount": spec.amount + DamageSystem.spell_bonus(ctx)})
		"crystals": ManaSystem.grant_permanent_mana(p, spec.amount, spec.get("empty", false))
		"block_self": p.block_next_turn = true
		"thorns": p.hero.thorn_shield += spec.amount
		"unused_mana": ManaSystem.grant_temp_mana(p, enemy.unused_mana)
		"lock_mana":
			focus = enemy.hero
			enemy.overload_locked += spec.amount
		"steal_mana":
			var count := mini(spec.amount, enemy.get_total_available_mana())
			ManaSystem.spend(enemy, count)
			ManaSystem.grant_temp_mana(p, count)
		"spell_damage": p.spell_damage += spec.amount
		"extra_damage": p.hero.extra_damage += spec.amount
		"blind":
			focus = enemy.hero
			enemy.blind_next_turn = true
		"hero_attack": p.hero.add_temporary_attack(spec.amount)
	BattleEvents.animation_requested.emit({"kind": spec.op, "target": focus, "source": ctx.source})
