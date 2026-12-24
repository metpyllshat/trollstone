class_name PlaySystem
extends RefCounted

class PlayResult:
	var success: bool
	var error: String
	func _init(s: bool, e := "") -> void:
		success = s
		error = e

## Общие проверки для интерфейса, бота, команд матча и случайных заклинаний.
## Здесь нет выборки RNG. Наведение мыши не влияет на ход боя.
static func condition_error(state: GameState, p: PlayerState, data: CardData) -> String:
	if data is MinionCardData or data.requirement in [&"space", &"steal"]:
		if p.board.size() >= PlayerState.MAX_BOARD_SIZE: return "Ваше поле заполнено"
	match data.requirement:
		&"enemy_space":
			if state.get_opponent_of(p.player_id).board.size() >= PlayerState.MAX_BOARD_SIZE: return "Поле противника заполнено"
		&"enemy_minion", &"steal":
			if state.get_enemy_minions(p.player_id).is_empty(): return "Нет вражеских существ"
		&"spell_in_deck":
			if not p.deck.any(func(c): return c.data is SpellCardData): return "В колоде нет заклинаний"
		&"previous_spell":
			if state.previous_spells.is_empty(): return "В прошлом ходу не было заклинаний"
		&"weapon", &"samurai":
			if p.hero.weapon == null: return "Сначала экипируйте оружие"
			if data.requirement == &"samurai" and p.dead_sisters.size() < 3:
				return "Погибло сестёр %d из 3" % p.dead_sisters.size()
	if data is SpellCardData and data.is_secret:
		if p.secrets.size() >= PlayerState.MAX_SECRETS: return "У вас уже пять секретов"
		if p.secrets.any(func(c): return c.data.id == data.id): return "Такой секрет уже действует"
	if data.requires_target and not data is MinionCardData and state.targets_for(p, data.target_filter).is_empty():
		return "Нет подходящей цели"
	return ""

static func play_error(state: GameState, p: PlayerState, card: CardInstance) -> String:
	if state == null or not state.can_act(p): return "Сейчас нельзя разыгрывать карты"
	if card == null or card.data == null or card.owner_id != p.player_id: return "Карта недоступна"
	if card.zone != CardInstance.Zone.HAND or not p.hand.has(card): return "Карта не в руке"
	if p.spells_blocked and card.data is SpellCardData: return "Заклинания заблокированы на этот ход"
	if not p.can_pay(card.current_cost): return "Не хватает маны (%d/%d)" % [p.get_total_available_mana(), card.current_cost]
	return condition_error(state, p, card.data)

static func needs_target(state: GameState, p: PlayerState, card: CardInstance) -> bool:
	if not card.data.requires_target or p.blind: return false
	# Боевой клич без доступных целей пропускается, существо можно поставить.
	return not card is MinionInstance or not state.targets_for(p, card.data.target_filter).is_empty()

static func try_play_card(state: GameState, queue: EffectQueue, player: PlayerState, card: CardInstance, target = null, board_index := -1) -> PlayResult:
	var error := play_error(state, player, card)
	if error != "": return PlayResult.new(false, error)
	if needs_target(state, player, card):
		if not state.targets_for(player, card.data.target_filter).has(target):
			return PlayResult.new(false, "Неподходящая цель")
	elif target != null:
		return PlayResult.new(false, "Цель для этой карты не выбирается")
	if player.blind and card.data.requires_target:
		target = state.pick(state.targets_for(player, card.data.target_filter))
	ManaSystem.spend(player, card.current_cost)
	DeckSystem.remove_from_hand(player, card)
	player.cards_played_this_turn += 1
	card.zone = CardInstance.Zone.REMOVED
	card.expires_at_end = false
	BattleEvents.card_played.emit(player.player_id, card, target)
	if card.data is SpellCardData:
		_cast(state, queue, player, card, target, false, [])
		return PlayResult.new(true)

	if card is MinionInstance:
		player.minions_played_this_turn += 1
		BoardSystem.summon(state, player, card, board_index)
	elif card is WeaponInstance:
		if player.hero.weapon: DeckSystem.send_to_graveyard(player, player.hero.weapon)
		player.hero.equip_weapon(card)
	elif card is HeroCardInstance:
		_play_hero_card(player, card)
	var ctx := {"source": card, "target": target, "player_id": player.player_id, "state": state}
	if not card.data.requires_target or target != null:
		queue.enqueue_many(card.data.on_play_effects, ctx)
	EffectTriggerSystem.fire(state, queue, "card_played", ctx)
	return PlayResult.new(true)

static func cast_free(state: GameState, player: PlayerState, id: StringName, chain: Array) -> void:
	var card := CardDB.make_instance(id, player.player_id)
	var target = null
	if card.data.requires_target:
		target = state.pick(state.targets_for(player, card.data.target_filter))
	card.zone = CardInstance.Zone.REMOVED
	_cast(state, EffectQueue.new(state), player, card, target, true, chain)

static func _cast(state: GameState, queue: EffectQueue, player: PlayerState, spell: CardInstance, target, automatic: bool, chain: Array) -> void:
	var pid := player.player_id
	player.spells_cast_this_turn += 1
	BattleEvents.spell_cast.emit(pid, spell, target)
	if SecretSystem.on_enemy_spell(state, pid, spell):
		queue.resolve_all()
		return
	state.spells_this_turn.append(spell.data.id)
	if spell.data.is_secret:
		spell.zone = CardInstance.Zone.SECRET_AREA
		player.secrets.append(spell)
	else:
		DeckSystem.send_to_graveyard(player, spell)
	var ctx := {"source": spell, "target": target, "player_id": pid, "state": state, "automatic": automatic, "chain": chain}
	queue.enqueue_many(spell.data.on_play_effects, ctx)
	if automatic:
		queue.resolve_all()
	else:
		EffectTriggerSystem.fire(state, queue, "card_played", ctx)
		if "echo" in spell.data.traits and not state.is_game_over():
			var echo := CardDB.make_instance(spell.data.id, pid)
			echo.expires_at_end = true
			DeckSystem.add_to_hand(player, echo)

static func _play_hero_card(player: PlayerState, card: HeroCardInstance) -> void:
	var hero := player.hero
	var data: HeroCardData = card.data
	hero.hero_name = data.replacement_name
	hero.form_id = data.id
	if data.replacement_health > 0:
		hero.max_health = data.replacement_health
		hero.current_health = mini(hero.current_health, hero.max_health)
	hero.max_health += data.max_health_bonus
	hero.current_health += data.max_health_bonus
	if data.heal_amount > 0:
		BattleEvents.healing_done.emit(card, hero, hero.heal(data.heal_amount))
	hero.armor += data.armor_gain
	hero.add_temporary_attack(data.hero_attack_bonus)
	hero.upkeep_damage = data.upkeep_damage
	if data.replacement_power:
		hero.hero_power_data = data.replacement_power
		hero.hero_power_used_this_turn = false
	DeckSystem.send_to_graveyard(player, card)
	BattleEvents.hero_changed.emit(player.player_id, data)
