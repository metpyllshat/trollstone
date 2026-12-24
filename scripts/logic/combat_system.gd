class_name CombatSystem
extends RefCounted

class AttackResult:
	var success: bool
	var error: String
	func _init(s: bool, e := "") -> void:
		success = s
		error = e

static func can_attack(state: GameState, attacker, target) -> AttackResult:
	if state == null or not state.can_act(state.get_active_player()):
		return AttackResult.new(false, "Сейчас нельзя атаковать")
	if not state.in_play(attacker) or not state.in_play(target):
		return AttackResult.new(false, "Атакующий или цель отсутствует на поле")
	if attacker.owner_id != state.active_player_id:
		return AttackResult.new(false, "Не ваш ход")
	if attacker.is_frozen: return AttackResult.new(false, "Заморожен")
	if attacker.attack <= 0: return AttackResult.new(false, "Нет ярости")
	if attacker.attacks_this_turn >= attacker.max_attacks_per_turn:
		return AttackResult.new(false, "Уже атаковал")
	if target.owner_id == attacker.owner_id: return AttackResult.new(false, "Нельзя атаковать своих")
	if target is MinionInstance and target.has_stealth: return AttackResult.new(false, "Цель в маскировке")
	if attacker is MinionInstance:
		if attacker.summoning_sickness and not (attacker.has_charge or attacker.has_rush):
			return AttackResult.new(false, "Существо только что призвано")
		if attacker.has_rush and not attacker.has_charge and attacker.summoned_this_turn and target is HeroInstance:
			return AttackResult.new(false, "Натиск позволяет атаковать только существ в первый ход")
		if attacker.has_trait("ignore_taunt"): return AttackResult.new(true)
	if state.get_player(target.owner_id).has_taunt_on_board() and not (target is MinionInstance and target.has_taunt):
		return AttackResult.new(false, "Сначала уничтожьте провокатора")
	return AttackResult.new(true)

static func legal_targets(state: GameState, attacker) -> Array:
	return state.get_all_characters().filter(func(t): return can_attack(state, attacker, t).success)

static func perform_attack(state: GameState, queue: EffectQueue, attacker, target) -> AttackResult:
	var player := state.get_active_player()
	if player != null and player.blind:
		var available := legal_targets(state, attacker)
		if available.is_empty(): return AttackResult.new(false, "Нет целей для атаки")
		target = state.pick(available)
	var validation := can_attack(state, attacker, target)
	if not validation.success: return validation
	attacker.attacks_this_turn += 1
	var weapon: WeaponInstance = attacker.weapon if attacker is HeroInstance else null
	var immune_before: bool = attacker is HeroInstance and attacker.is_immune
	if weapon and weapon.immune_on_attack: attacker.is_immune = true
	if attacker is MinionInstance: attacker.has_stealth = false
	BattleEvents.minion_attacked.emit(attacker, target)
	var stopped := SecretSystem.intercept_attack(state, attacker, target)
	if not stopped:
		# Оба удара берут значения до первого урона. Героем вне своего хода не контратакуют.
		var counter: int = target.attack if target is MinionInstance else 0
		var thorns: bool = target is HeroInstance and target.thorn_shield > 0
		var dealt := DamageSystem.deal(state, attacker, target, attacker.attack)
		if weapon and weapon.lethal_strike:
			if target is MinionInstance: DamageSystem.destroy(attacker, target)
			weapon.lethal_strike = false
		if attacker is MinionInstance and attacker.has_trait("freeze_attack") and dealt > 0:
			BoardSystem.freeze(state, target)
		if counter > 0: DamageSystem.deal(state, target, attacker, counter)
		if thorns: DamageSystem.deal(state, target, attacker, 1)
		SecretSystem.on_minion_attacks_hero(state, attacker, target)
		if weapon and "repair_on_kill" in weapon.data.traits and target is MinionInstance and target.pending_destroy:
			weapon.durability += 1
		if attacker is MinionInstance and attacker.has_trait("shuffle_after_attack") and state.in_play(attacker):
			player.board.erase(attacker)
			attacker.zone = CardInstance.Zone.REMOVED
			player.deck.append(MinionInstance.new(attacker.data, player.player_id))
			DeckSystem.shuffle(player.deck, state.rng)
			BoardSystem.refresh_auras(state)
			BattleEvents.animation_requested.emit({"kind": "shuffle", "target": attacker})
	if weapon and weapon.consume_durability():
		DeckSystem.send_to_graveyard(player, weapon)
		attacker.lose_weapon()
	queue.resolve_all()
	if attacker is HeroInstance: attacker.is_immune = immune_before
	return AttackResult.new(true)
