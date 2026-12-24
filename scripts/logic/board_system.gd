# Вход на стол, смена владельца и пересчёт действующих аур.
class_name BoardSystem
extends RefCounted

static func summon(state: GameState, owner: PlayerState, m: MinionInstance, index := -1) -> bool:
	if owner.board.size() >= PlayerState.MAX_BOARD_SIZE or m == null: return false
	m.owner_id = owner.player_id
	m.zone = CardInstance.Zone.BOARD
	m.summoned_this_turn = true
	m.summoning_sickness = not (m.has_charge or m.has_rush)
	m.attacks_this_turn = 0
	if index < 0 or index > owner.board.size(): index = owner.board.size()
	owner.board.insert(index, m)
	refresh_auras(state)
	BattleEvents.minion_summoned.emit(owner.player_id, m, index)
	SecretSystem.on_minion_summoned(state, m)
	return true

static func change_owner(state: GameState, owner: PlayerState, m: MinionInstance) -> void:
	if m == null or not state.in_play(m) or m.owner_id == owner.player_id: return
	if owner.board.size() >= PlayerState.MAX_BOARD_SIZE: return
	state.get_player(m.owner_id).board.erase(m)
	owner.board.append(m)
	m.owner_id = owner.player_id
	m.summoned_this_turn = true
	m.summoning_sickness = not (m.has_charge or m.has_rush)
	m.attacks_this_turn = 0
	refresh_auras(state)
	BattleEvents.animation_requested.emit({"kind": "control", "target": m})
	BattleEvents.minion_stats_changed.emit(m)

static func copy_minion(original: MinionInstance, owner: PlayerState, one_one: bool) -> MinionInstance:
	var copy := MinionInstance.new(original.data, owner.player_id)
	if one_one:
		copy.attack = 1
		copy.max_health = 1
		copy.current_health = 1
	else:
		if original.silenced: copy.silence()
		copy.attack = maxi(0, original.attack - original.aura_bonus)
		copy.max_health = original.max_health - original.aura_bonus
		copy.current_health = mini(original.current_health, copy.max_health)
		copy.has_divine_shield = original.has_divine_shield
		copy.has_taunt = original.has_taunt
		copy.has_windfury = original.has_windfury
		copy.max_attacks_per_turn = original.max_attacks_per_turn
		copy.has_stealth = original.has_stealth
		copy.is_frozen = original.is_frozen
		copy.periodic_damage = original.periodic_damage.duplicate()
	return copy

static func refresh_auras(state: GameState) -> void:
	for pid in state.player_order:
		var p := state.get_player(pid)
		if p.hero.redirect_id >= 0 and not state.find_minion_on_board(p.hero.redirect_id):
			p.hero.redirect_id = -1
		var bonus := 0
		var tax := 0
		for m in state.get_friendly_minions(pid):
			if m.has_trait("team_aura"): bonus += 1
			if m.has_trait("spell_tax"): tax += 2
		for m in p.board:
			var delta := bonus - m.aura_bonus
			if delta == 0 or m.pending_destroy: continue
			m.attack = maxi(0, m.attack + delta)
			m.max_health += delta
			m.current_health = mini(m.current_health + maxi(0, delta), m.max_health)
			m.aura_bonus = bonus
			BattleEvents.minion_stats_changed.emit(m)
		var enemy := state.get_opponent_of(pid)
		if enemy and enemy.spell_tax != tax:
			enemy.spell_tax = tax
			for card in enemy.hand:
				if card.data is SpellCardData: card.spell_tax = tax
			BattleEvents.hand_changed.emit(enemy.player_id)

static func on_death(state: GameState, dead: MinionInstance) -> void:
	if "sister" not in dead.data.traits: return
	var p := state.get_player(dead.owner_id)
	p.dead_sisters[dead.data.id] = true
	for m in p.board:
		if (m.has_trait("junior") and "middle" in dead.data.traits) or (m.has_trait("middle") and "junior" in dead.data.traits):
			buff(m, 2, 0)

static func buff(m: MinionInstance, attack: int, health: int) -> void:
	m.attack = maxi(0, m.attack + attack)
	m.max_health += health
	m.current_health += health
	if m.current_health <= 0: m.pending_destroy = true
	BattleEvents.minion_stats_changed.emit(m)

static func freeze(state: GameState, target) -> void:
	if not state.in_play(target): return
	target.is_frozen = true
	# Если эта возможность атаки уже потрачена, пропускается следующая.
	target.skip_thaw = target.owner_id == state.active_player_id and (
		target.attacks_this_turn >= target.max_attacks_per_turn or (target is MinionInstance and target.summoning_sickness))
	BattleEvents.animation_requested.emit({"kind": "freeze", "target": target})
