# Единый путь урона для боя, заклинаний, секретов, усталости и триггеров.
class_name DamageSystem
extends RefCounted

static func spell_bonus(ctx: Dictionary) -> int:
	var source = ctx.get("source")
	if source is CardInstance and source.data is SpellCardData:
		return ctx.state.get_player(ctx.player_id).spell_damage
	return 0

static func deal(state: GameState, source, target, amount: int) -> int:
	if amount <= 0 or not state.in_play(target): return 0
	var owner := state.get_player(target.owner_id)
	var actual := 0
	if target is HeroInstance:
		if target.is_immune: return 0
		if target.redirect_id >= 0:
			var recipient := state.find_minion_on_board(target.redirect_id)
			target.redirect_id = -1
			if recipient:
				BattleEvents.animation_requested.emit({"kind": "redirect", "source": target, "target": recipient})
				return deal(state, source, recipient, amount)
		if SecretSystem.before_damage(state, target, amount):
			BattleEvents.damage_dealt.emit(source, target, 0)
			return 0
		var armor_before: int = target.armor
		var shield_before: int = target.thorn_shield
		actual = target.take_damage(amount)
		actual += armor_before - target.armor + shield_before - target.thorn_shield
		if armor_before != target.armor:
			BattleEvents.armor_changed.emit(target, target.armor)
	else:
		actual = target.take_damage(amount)
		if actual > 0:
			target.last_damage_source = source
			if target.has_trait("discard_when_damaged"):
				DeckSystem.discard_random(state, state.get_opponent_of(owner.player_id))
			if source is MinionInstance and source.has_poisonous:
				target.pending_destroy = true
	BattleEvents.damage_dealt.emit(source, target, actual)
	if actual <= 0: return 0
	if source is MinionInstance and source.has_lifesteal:
		var hero := state.get_player(source.owner_id).hero
		var healed := hero.heal(actual)
		if healed > 0: BattleEvents.healing_done.emit(source, hero, healed)
	SecretSystem.on_damage(state, source, target, actual)
	return actual

static func destroy(source, m: MinionInstance) -> void:
	if m.pending_destroy: return
	m.last_damage_source = source
	m.current_health = 0
	m.pending_destroy = true

## Для заклинания и силы героя убийцей считается герой заклинателя.
static func killer(state: GameState, victim: MinionInstance):
	var source = victim.last_damage_source
	if source is CardInstance and not source is MinionInstance:
		source = state.get_player(source.owner_id).hero
	if source != null and state.in_play(source):
		return source
	return null

static func enemies(state: GameState, pid: String) -> Array:
	var result: Array = state.get_enemy_minions(pid)
	var hero := state.get_opponent_of(pid).hero
	# Не добавляем героя в типизированный массив существ.
	var characters: Array = []
	characters.append_array(result)
	if not hero.is_dead(): characters.append(hero)
	return characters

static func missiles(state: GameState, source, pid: String, count: int, low := 1, high := 1, bonus := 0) -> void:
	for i in range(count):
		var victim = state.pick(enemies(state, pid))
		if victim == null: return
		var amount := low if low == high else state.rng.randi_range(low, high)
		deal(state, source, victim, amount + bonus)
