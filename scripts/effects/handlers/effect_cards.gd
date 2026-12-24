class_name EffectCards
extends Effect

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	var p := _get_player(ctx)
	var enemy := _get_opponent(ctx)
	match spec.op:
		"copy_hand":
			var pool := enemy.hand.duplicate()
			var steal: bool = p.hero.current_health < spec.steal_below
			for i in range(1 if steal else spec.count):
				if pool.is_empty(): break
				var original: CardInstance = pool.pop_at(state.rng.randi_range(0, pool.size() - 1))
				if steal:
					DeckSystem.remove_from_hand(enemy, original)
					BattleEvents.hand_changed.emit(enemy.player_id)
					DeckSystem.add_to_hand(p, original)
				else:
					var copy := CardDB.make_instance(original.data.id, p.player_id)
					copy.base_cost = original.base_cost
					DeckSystem.add_to_hand(p, copy)
		"discover":
			DeckSystem.discover(state, p, spec.count, ctx.get("automatic", false))
		"discard":
			DeckSystem.discard_random(state, enemy)
		"discount":
			for card in p.hand: card.base_cost = maxi(0, card.base_cost - spec.amount)
			BattleEvents.hand_changed.emit(p.player_id)
		"generate":
			DeckSystem.add_to_hand(p, CardDB.make_instance(spec.id, p.player_id))
		"class_cards":
			var pool: Array = CardDB.class_pools.get(enemy.hero.hero_id, [])
			if pool.is_empty(): return
			for i in range(spec.count):
				var generated := CardDB.make_instance(state.pick(pool), p.player_id)
				generated.base_cost = maxi(0, generated.base_cost - spec.discount)
				DeckSystem.add_to_hand(p, generated)
		"shuffle":
			p.deck.append(CardDB.make_instance(spec.id, p.player_id))
			DeckSystem.shuffle(p.deck, state.rng)
		"draw_weapon":
			var pool := p.deck.filter(func(c): return c is WeaponInstance)
			if not pool.is_empty():
				var weapon: CardInstance = state.pick(pool)
				p.deck.erase(weapon)
				DeckSystem.add_to_hand(p, weapon)
