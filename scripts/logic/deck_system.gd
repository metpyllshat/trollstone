class_name DeckSystem
extends RefCounted

const STARTING_HAND_SIZE_FIRST := 3
const STARTING_HAND_SIZE_SECOND := 4

static func shuffle(deck: Array[CardInstance], rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp

static func add_to_hand(player: PlayerState, card: CardInstance) -> CardInstance:
	card.owner_id = player.player_id
	if player.hand.size() >= PlayerState.MAX_HAND_SIZE:
		send_to_graveyard(player, card)
		BattleEvents.hand_overflow.emit(player.player_id, card)
		BattleEvents.card_discarded.emit(player.player_id, card, "hand_full")
		return null
	card.zone = CardInstance.Zone.HAND
	card.spell_tax = player.spell_tax if card.data is SpellCardData else 0
	player.hand.append(card)
	BattleEvents.card_drawn.emit(player.player_id, card)
	return card

static func draw_one(player: PlayerState, state: GameState = null, discount := 0, temporary := false) -> CardInstance:
	if player.deck.is_empty():
		player.fatigue_counter += 1
		var amount := player.fatigue_counter
		BattleEvents.fatigue_damage.emit(player.player_id, amount)
		if state:
			DamageSystem.deal(state, null, player.hero, amount)
		elif player.hero:
			BattleEvents.damage_dealt.emit(null, player.hero, player.hero.take_damage(amount))
		return null
	var card: CardInstance = player.deck.pop_back()
	card.base_cost = maxi(0, card.base_cost - discount)
	card.expires_at_end = temporary
	return add_to_hand(player, card)

static func draw_many(player: PlayerState, count: int, state: GameState = null) -> Array[CardInstance]:
	var drawn: Array[CardInstance] = []
	for i in range(count):
		var c := draw_one(player, state)
		if c: drawn.append(c)
	return drawn

static func mulligan(player: PlayerState, selected_cards: Array[CardInstance], rng: RandomNumberGenerator = null) -> Array[CardInstance]:
	var returned: Array[CardInstance] = []
	for card in selected_cards:
		if card == null or card.data.id == &"n_moneta" or not remove_from_hand(player, card): continue
		card.zone = CardInstance.Zone.DECK
		returned.append(card)
	# Убранные экземпляры не могут вернуться той же раздачей.
	var result := draw_many(player, mini(returned.size(), player.deck.size()))
	player.deck.append_array(returned)
	if not returned.is_empty(): shuffle(player.deck, rng)
	return result

static func remove_from_hand(player: PlayerState, card: CardInstance) -> bool:
	var idx := player.hand.find(card)
	if idx == -1: return false
	player.hand.remove_at(idx)
	card.spell_tax = 0
	return true

static func send_to_graveyard(player: PlayerState, card: CardInstance) -> void:
	card.zone = CardInstance.Zone.GRAVEYARD
	player.graveyard.append(card)

static func discard(player: PlayerState, card: CardInstance, reason: String) -> void:
	if not remove_from_hand(player, card): return
	send_to_graveyard(player, card)
	BattleEvents.card_discarded.emit(player.player_id, card, reason)

static func discard_random(state: GameState, player: PlayerState) -> void:
	if not player.hand.is_empty():
		discard(player, state.pick(player.hand), "discard")

static func discover(state: GameState, player: PlayerState, count: int, automatic: bool) -> void:
	var pool: Array[CardInstance] = []
	var seen := {}
	for card in player.deck:
		if card.data is SpellCardData and not seen.has(card.data.id):
			seen[card.data.id] = true
			pool.append(card)
	var options: Array[CardInstance] = []
	while not pool.is_empty() and options.size() < count:
		options.append(pool.pop_at(state.rng.randi_range(0, pool.size() - 1)))
	if options.is_empty(): return
	if automatic or options.size() == 1:
		var card: CardInstance = state.pick(options)
		player.deck.erase(card)
		add_to_hand(player, card)
	else:
		state.discover_options = options

static func choose_discovery(state: GameState, player: PlayerState, card_id: int) -> bool:
	if state.current_phase != GameState.Phase.MAIN or player != state.get_active_player(): return false
	for card in state.discover_options:
		if card.instance_id == card_id and player.deck.has(card):
			state.discover_options.clear()
			player.deck.erase(card)
			add_to_hand(player, card)
			return true
	return false
