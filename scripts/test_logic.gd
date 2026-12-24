extends Node

var failures: Array[String] = []

func _ready() -> void:
	_test_card_registry()
	_test_deterministic_setup_and_opening_hands()
	_test_play_validation_and_counters()
	_test_coin_and_mana()
	_test_weapon_attack_and_durability()
	_test_taunt_poison_and_deathrattle()
	_test_secret_effects()
	_test_win_conditions()
	preload("res://scripts/tests/card_scenarios.gd").new().run(failures)
	if failures.is_empty():
		print("LOGIC TESTS PASSED")
		get_tree().quit(0)
	else:
		push_error("LOGIC TESTS FAILED: %d" % failures.size())
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _new_game(seed_value: int = 71234) -> GameState:
	return BattleSetup.create_game_state(GameData.heroes[0], GameData.heroes[2], 0, seed_value)

func _set_main_turn(state: GameState, player_id: String = "player_1") -> void:
	state.active_player_id = player_id
	state.current_phase = GameState.Phase.MAIN

func _make_minion(owner_id: String, card_id: String, attack: int, health: int, taunt: bool = false, poisonous: bool = false) -> MinionInstance:
	var data := MinionCardData.new()
	data.id = StringName(card_id)
	data.card_name = card_id
	data.cost = 2
	data.base_attack = attack
	data.base_health = health
	data.has_taunt = taunt
	data.has_poisonous = poisonous
	return MinionInstance.new(data, owner_id)

func _put_in_hand(player: PlayerState, card: CardInstance) -> void:
	card.zone = CardInstance.Zone.HAND
	player.hand.append(card)

func _put_secret(player: PlayerState, card_id: String) -> CardInstance:
	var data := CardDB.get_card(StringName(card_id))
	if not (data is SpellCardData):
		_expect(false, "Secret card data missing: " + card_id)
		return null
	var secret := CardInstance.new(data, player.player_id)
	secret.zone = CardInstance.Zone.SECRET_AREA
	player.secrets.append(secret)
	return secret

func _test_card_registry() -> void:
	_expect(not GameData.heroes.is_empty(), "No heroes loaded")
	_expect(CardDB._cards.size() >= 80, "Card registry appears incomplete")
	for card_id in CardDB._cards:
		var card: CardData = CardDB.get_card(card_id)
		_expect(card != null, "Null card resource: " + String(card_id))
		if card is SpellCardData and not card.is_secret and card.on_play_effects.is_empty():
			_expect(false, "Нет реализации заклинания " + String(card.id))
		if card is SpellCardData and card.is_secret and card.secret_trigger.is_empty():
			_expect(false, "Нет триггера секрета " + String(card.id))

func _test_deterministic_setup_and_opening_hands() -> void:
	var first := _new_game(4411)
	var second := _new_game(4411)
	var first_player := first.get_player("player_1")
	var second_player := second.get_player("player_1")
	_expect(first_player.hand.size() == DeckSystem.STARTING_HAND_SIZE_FIRST, "First player opening hand size")
	_expect(first.get_player("player_2").hand.size() == DeckSystem.STARTING_HAND_SIZE_SECOND + 1, "Second player hand should include the Coin")
	_expect(first.get_player("player_2").hand.back().data.id == &"n_moneta", "Second player should receive the Coin")
	_expect(first_player.deck.size() == second_player.deck.size(), "Seeded deck sizes differ")
	for index in range(min(first_player.deck.size(), second_player.deck.size())):
		_expect(first_player.deck[index].data.id == second_player.deck[index].data.id, "Seeded deck order differs at %d" % index)

func _test_play_validation_and_counters() -> void:
	var state := _new_game()
	var player := state.get_player("player_1")
	var minion := _make_minion(player.player_id, "test_playable", 2, 3)
	_put_in_hand(player, minion)
	_set_main_turn(state)
	player.current_mana = 0
	var failed := PlaySystem.try_play_card(state, EffectQueue.new(state), player, minion)
	_expect(not failed.success, "Unaffordable minion was played")
	_expect(player.hand.has(minion) and player.board.is_empty(), "Rejected card changed zones")
	player.current_mana = 2
	var played := PlaySystem.try_play_card(state, EffectQueue.new(state), player, minion)
	_expect(played.success, "Affordable minion was rejected")
	_expect(player.board.has(minion), "Played minion is missing from board")
	_expect(player.cards_played_this_turn == 1 and player.minions_played_this_turn == 1, "Card play counters were not updated")

func _test_coin_and_mana() -> void:
	var state := _new_game()
	var player := state.get_player("player_2")
	var coin: CardInstance = player.hand.back()
	_set_main_turn(state, "player_2")
	player.max_mana = 1
	player.current_mana = 1
	var result := PlaySystem.try_play_card(state, EffectQueue.new(state), player, coin)
	_expect(result.success, "Coin was rejected")
	_expect(player.temp_mana == 1 and player.get_total_available_mana() == 2, "Coin did not grant temporary mana")
	player.reset_turn_flags()
	_expect(player.temp_mana == 0, "Temporary mana survived turn reset")

func _test_weapon_attack_and_durability() -> void:
	var state := _new_game()
	var player := state.get_player("player_1")
	var opponent := state.get_player("player_2")
	var weapon_data := WeaponCardData.new()
	weapon_data.id = &"test_weapon"
	weapon_data.card_name = "Test Weapon"
	weapon_data.cost = 0
	weapon_data.weapon_attack = 3
	weapon_data.durability = 1
	var weapon := WeaponInstance.new(weapon_data, player.player_id)
	_put_in_hand(player, weapon)
	_set_main_turn(state)
	var result := PlaySystem.try_play_card(state, EffectQueue.new(state), player, weapon)
	_expect(result.success and player.hero.weapon == weapon, "Weapon did not equip")
	var attack := CombatSystem.perform_attack(state, EffectQueue.new(state), player.hero, opponent.hero)
	_expect(attack.success, "Hero weapon attack failed")
	_expect(opponent.hero.current_health == 27, "Weapon damage was not applied")
	_expect(player.hero.weapon == null and weapon.durability == 0, "Weapon durability did not break weapon")
	_expect(weapon.zone == CardInstance.Zone.GRAVEYARD and player.graveyard.has(weapon), "Broken weapon was not moved to graveyard")

func _test_taunt_poison_and_deathrattle() -> void:
	var state := _new_game()
	var player := state.get_player("player_1")
	var opponent := state.get_player("player_2")
	_set_main_turn(state)
	var attacker := _make_minion(player.player_id, "test_poison", 3, 4, false, true)
	attacker.summoning_sickness = false
	attacker.summoned_this_turn = false
	player.board.append(attacker)
	var taunt := _make_minion(opponent.player_id, "test_taunt", 1, 8, true)
	opponent.board.append(taunt)
	var blocked := CombatSystem.can_attack(state, attacker, opponent.hero)
	_expect(not blocked.success, "Taunt failed to block a hero attack")
	var attack := CombatSystem.perform_attack(state, EffectQueue.new(state), attacker, taunt)
	_expect(attack.success, "Attack against taunt was rejected")
	_expect(not opponent.board.has(taunt), "Poison did not destroy attacked minion")
	_expect(opponent.hero.current_health == 30, "Attacker bypassed taunt")

	var draw_data := SpellCardData.new()
	draw_data.id = &"test_draw"
	draw_data.card_name = "Test Draw"
	player.deck.append(CardInstance.new(draw_data, player.player_id))
	var dying := _make_minion(player.player_id, "test_deathrattle", 1, 1)
	var draw_effect := EffectDraw.new()
	draw_effect.count = 1
	dying.active_deathrattles = [draw_effect]
	dying.pending_destroy = true
	player.board.append(dying)
	EffectQueue.new(state).resolve_all()
	_expect(not player.board.has(dying) and player.graveyard.has(dying), "Death cleanup failed with an empty effect queue")
	_expect(player.hand.any(func(card): return card.data.id == &"test_draw"), "Deathrattle did not draw a card")

func _test_secret_effects() -> void:
	var state := _new_game()
	var caster := state.get_player("player_1")
	var defender := state.get_player("player_2")
	_set_main_turn(state)
	caster.current_mana = 10
	var counter_secret := _put_secret(defender, "pab_chivooo")
	var spell := CardInstance.new(CardDB.get_card(&"pab_kubok"), caster.player_id)
	_put_in_hand(caster, spell)
	var result := PlaySystem.try_play_card(state, EffectQueue.new(state), caster, spell, defender.hero)
	_expect(result.success, "Spell with counter secret did not resolve as a successful play")
	_expect(defender.hero.current_health == 30, "Countered spell still dealt damage")
	_expect(defender.graveyard.has(counter_secret) and caster.graveyard.has(spell), "Counter secret or spell did not reach graveyard")

	state = _new_game()
	caster = state.get_player("player_1")
	defender = state.get_player("player_2")
	_set_main_turn(state)
	caster.current_mana = 10
	var return_secret := _put_secret(defender, "bog_fenomen")
	spell = CardInstance.new(CardDB.get_card(&"pab_kubok"), caster.player_id)
	_put_in_hand(caster, spell)
	result = PlaySystem.try_play_card(state, EffectQueue.new(state), caster, spell, defender.hero)
	_expect(result.success and caster.hand.has(spell), "Spell return secret did not return spell to hand")
	_expect(spell.current_cost == 6 and defender.hero.current_health == 30, "Returned spell cost or damage is incorrect")
	_expect(defender.graveyard.has(return_secret), "Spell return secret was not consumed")

	state = _new_game()
	caster = state.get_player("player_1")
	defender = state.get_player("player_2")
	_set_main_turn(state)
	caster.current_mana = 10
	var copy_secret := _put_secret(defender, "mat_passiv")
	spell = CardInstance.new(CardDB.get_card(&"pab_kubok"), caster.player_id)
	_put_in_hand(caster, spell)
	result = PlaySystem.try_play_card(state, EffectQueue.new(state), caster, spell, defender.hero)
	var copied_count := 0
	for copied_card in defender.hand:
		if copied_card.data.id == &"pab_kubok":
			copied_count += 1
	_expect(result.success and copied_count == 1, "Spell copy secret did not create a copy")
	_expect(defender.graveyard.has(copy_secret) and defender.hero.current_health == 27, "Copied spell resolution is incorrect")

	state = _new_game()
	caster = state.get_player("player_1")
	defender = state.get_player("player_2")
	_set_main_turn(state)
	var attacker := _make_minion(caster.player_id, "test_saper_attacker", 3, 4)
	attacker.summoning_sickness = false
	attacker.summoned_this_turn = false
	caster.board.append(attacker)
	var defender_minion := _make_minion(defender.player_id, "test_saper_target", 1, 5)
	defender.board.append(defender_minion)
	var saper := _put_secret(defender, "mat_saper")
	CombatSystem.perform_attack(state, EffectQueue.new(state), attacker, defender_minion)
	_expect(not caster.board.has(attacker) and defender_minion.current_health == 5, "Attack secret failed to punish and stop a lethal attacker")
	_expect(defender.graveyard.has(saper), "Attack secret was not consumed")

	state = _new_game()
	caster = state.get_player("player_1")
	defender = state.get_player("player_2")
	_set_main_turn(state)
	attacker = _make_minion(caster.player_id, "test_damage_attacker", 4, 4)
	attacker.summoning_sickness = false
	attacker.summoned_this_turn = false
	caster.board.append(attacker)
	var damage_secret := _put_secret(defender, "mat_gorshok")
	CombatSystem.perform_attack(state, EffectQueue.new(state), attacker, defender.hero)
	_expect(defender.hero.current_health == 30, "Damage prevention secret failed")
	_expect(defender.graveyard.has(damage_secret), "Damage prevention secret was not consumed")

func _test_win_conditions() -> void:
	var state := _new_game()
	state.get_player("player_2").hero.current_health = 0
	var result := WinConditionSystem.check(state)
	_expect(result.game_over and result.winner_id == "player_1" and not result.is_draw, "Single hero defeat winner is wrong")
	state.get_player("player_1").hero.current_health = 0
	result = WinConditionSystem.check(state)
	_expect(result.game_over and result.is_draw, "Simultaneous hero defeat should be a draw")
