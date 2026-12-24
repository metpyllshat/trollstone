class_name TurnManager
extends RefCounted

var state: GameState

func _init(game_state: GameState) -> void:
	state = game_state

func start_battle() -> void:
	state.current_phase = GameState.Phase.NOT_STARTED
	BattleEvents.battle_started.emit(state)
	start_turn()

func start_turn() -> void:
	if state.is_game_over(): return
	state.turn_number += 1
	state.current_phase = GameState.Phase.TURN_START
	var active := state.get_active_player()
	active.reset_turn_flags()
	ManaSystem.start_of_turn_refill(active)
	var queue := EffectQueue.new(state)
	if active.hero.upkeep_damage > 0:
		DamageSystem.deal(state, null, active.hero, active.hero.upkeep_damage)
		queue.resolve_all()
		if state.is_game_over(): return
	for m in state.get_all_minions():
		for dot in m.periodic_damage:
			DamageSystem.deal(state, dot.source, m, dot.amount)
	queue.resolve_all()
	if state.is_game_over(): return
	EffectTriggerSystem.fire(state, queue, "turn_start", {"player_id": active.player_id})
	if state.is_game_over(): return
	DeckSystem.draw_one(active, state)
	queue.resolve_all()
	if state.is_game_over(): return
	state.current_phase = GameState.Phase.MAIN
	BattleEvents.turn_started.emit(active.player_id, state.turn_number)

func end_turn() -> void:
	var active := state.get_active_player()
	if not state.can_act(active): return
	state.current_phase = GameState.Phase.TURN_END
	EffectTriggerSystem.fire(state, EffectQueue.new(state), "turn_end", {"player_id": active.player_id})
	if state.is_game_over(): return

	for card in active.hand.duplicate():
		if card.expires_at_end: DeckSystem.discard(active, card, "expired")
	active.unused_mana = active.get_total_available_mana()
	active.temp_mana = 0
	active.locked_this_turn = 0
	active.spell_damage = 0
	active.spells_blocked = false
	active.blind = false
	active.hero.redirect_id = -1
	active.hero.extra_damage = 0
	active.hero.clear_temporary_attack()
	for character in state.get_all_characters():
		if character.owner_id != active.player_id: continue
		if not character.skip_thaw: character.is_frozen = false
		character.skip_thaw = false
	state.previous_spells = state.spells_this_turn
	state.spells_this_turn = []
	BattleEvents.turn_ended.emit(active.player_id)
	state.switch_active_player()
	start_turn()
