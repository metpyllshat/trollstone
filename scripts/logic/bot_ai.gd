class_name BotAI
extends RefCounted

## Оценка не использует генератор случайных чисел матча.
static func next_command(state: GameState, player: PlayerState) -> Dictionary:
	if not state.discover_options.is_empty():
		var best: CardInstance = state.discover_options.front()
		for card in state.discover_options:
			if card.current_cost > best.current_cost: best = card
		return BattleCommands.command("discover", null, best)
	var best_attack := {}
	var attackers: Array = [player.hero]
	attackers.append_array(player.board)
	for attacker in attackers:
		var attack := choose_attack(state, player, attacker)
		if attack.get("score", -INF) > best_attack.get("score", -INF):
			best_attack = attack
			best_attack.attacker = attacker
	if best_attack.get("score", 0) < 1000:
		var choice := choose_card_action(state, player)
		if not choice.is_empty():
			return BattleCommands.command("play_card", choice.target, choice.card)
		var power := _power_action(state, player)
		if not power.is_empty(): return power
	if not best_attack.is_empty():
		return BattleCommands.command("attack", best_attack.target if not player.blind else null, null, best_attack.attacker)
	return BattleCommands.command("end_turn")

static func choose_card_action(state: GameState, player: PlayerState) -> Dictionary:
	var best := {}
	var best_score := 0.0
	for card in player.hand:
		if not PlaySystem.play_error(state, player, card).is_empty(): continue
		var targets: Array = [null]
		if PlaySystem.needs_target(state, player, card):
			targets = state.targets_for(player, card.data.target_filter)
		for target in targets:
			var score := _card_score(card, target, player, state)
			if score > best_score:
				best_score = score
				best = {"card": card, "target": target, "score": score}
	return best

static func _power_action(state: GameState, p: PlayerState) -> Dictionary:
	var power := p.hero.hero_power_data
	if power == null or p.hero.hero_power_used_this_turn or not p.can_pay(power.cost): return {}
	if not power.requires_target: return BattleCommands.command("hero_power")
	var best = null
	var score := 0
	for t in state.targets_for(p, power.target_filter):
		var value := 0
		if power.effects.front() is EffectHeal:
			if t.owner_id == p.player_id: value = t.max_health - t.current_health
		elif power.effects.size() > 1:
			if t.owner_id != p.player_id and t.current_health == 1 and not t.has_divine_shield: value = 10
			elif t.owner_id == p.player_id and t.current_health > 1: value = 5
		elif t.owner_id != p.player_id:
			value = 7 if t.current_health <= 3 else 2
		if value > score:
			best = t
			score = value
	if best == null: return {}
	return BattleCommands.command("hero_power", null if p.blind else best)

static func _card_score(card: CardInstance, target, p: PlayerState, state: GameState) -> float:
	var score := 1.0 + card.data.cost * 0.1
	if card is MinionInstance:
		score += card.attack * 0.9 + card.current_health * 0.75
		if card.has_taunt: score += 1.4
		if card.has_charge or card.has_rush: score += 0.8
	elif card is WeaponInstance:
		if p.hero.weapon and p.hero.weapon.permanent: return -1
		score += card.attack * 1.25 + card.durability * 0.65
	elif card is HeroCardInstance:
		score += 4.0
	if target != null:
		var friendly: bool = p.player_id == target.owner_id
		var rating: float = 1.0 + float(target.attack) * 0.4
		for effect in card.data.on_play_effects:
			if effect is EffectBuff and effect.attack_bonus > 0:
				return score + rating if friendly else -1
			if effect is EffectDealDamage:
				if friendly: return -1
				if target.current_health <= effect.amount + p.spell_damage:
					return 1000 if target is HeroInstance else score + rating + 5.0
		if friendly: return -1
		score += rating
	if card.data.id == &"n_moneta":
		var mana := p.get_total_available_mana()
		if not p.hand.any(func(c): return c.current_cost == mana + 1) and mana != 1: return -1
	if card.data.id in [&"ole_butylka", &"ole_sdacha", &"ole_jpstyle"] and p.hero.attack == 0: return -1
	if card.data.id in [&"bog_0days", &"bog_pacany"] and p.board.is_empty(): return -1
	if card.data.id == &"pab_arifmetika" and state.get_opponent_of(p.player_id).unused_mana <= card.current_cost: return -1
	return score

static func choose_attack(state: GameState, player: PlayerState, attacker) -> Dictionary:
	var best := {}
	for target in CombatSystem.legal_targets(state, attacker):
		var score := _attack_score(attacker, target)
		if score > best.get("score", -INF): best = {"target": target, "score": score}
	return best

static func _attack_score(attacker, target) -> float:
	if target is HeroInstance:
		if target.current_health + target.armor + target.thorn_shield <= attacker.attack: return 1000.0
		return 2.0 + attacker.attack * 0.15
	var kills: bool = not target.has_divine_shield and (target.current_health <= attacker.attack or (attacker is MinionInstance and attacker.has_poisonous))
	var dies: bool = attacker.current_health <= target.attack or (target.has_poisonous and attacker is MinionInstance)
	var score: float = 3.0 + target.attack * 0.5
	if kills: score += 3.0
	if dies: score -= 2.0 + attacker.attack * 0.4
	if target.has_taunt: score += 4.0
	return score
