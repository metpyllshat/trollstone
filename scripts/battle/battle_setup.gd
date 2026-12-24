# =============================================================================
# battle_setup.gd — Создаёт стартовое состояние партии
# Чисто фабрика. Никаких узлов.
# =============================================================================
class_name BattleSetup
extends RefCounted

const STARTING_HEALTH: int = 30

## Создаёт GameState из двух выбранных героев (Dictionary из GameData).
## who_goes_first: 0 = первый игрок, 1 = второй (для тестов фиксируем),
##                 -1 = случайно.
static func create_game_state(
	hero_dict_1: Dictionary,
	hero_dict_2: Dictionary,
	who_goes_first: int = -1,
	seed_value: int = -1
) -> GameState:
	CardInstance.reset_id_sequence()
	var state := GameState.new()
	if seed_value >= 0:
		state.rng.seed = seed_value
	else:
		state.rng.randomize()

	# --- Игроки ---
	var p1 := _create_player("player_1", "Игрок 1", hero_dict_1)
	var p2 := _create_player("player_2", "Игрок 2", hero_dict_2)
	state.add_player(p1)
	state.add_player(p2)

	# --- Тасование колод ---
	DeckSystem.shuffle(p1.deck, state.rng)
	DeckSystem.shuffle(p2.deck, state.rng)

	# --- Кто ходит первым ---
	var first_idx: int = who_goes_first
	if first_idx < 0:
		first_idx = state.rng.randi_range(0, 1)
	if first_idx > 1:
		first_idx = 0
	state.active_player_id = state.player_order[first_idx]

	# --- Раздача стартовых рук ---
	# Первый игрок: 3 карты
	# Второй игрок получает дополнительную карту и Монету.
	var first_player: PlayerState = state.players[state.player_order[first_idx]]
	var second_player: PlayerState = state.players[state.player_order[1 - first_idx]]
	DeckSystem.draw_many(first_player, DeckSystem.STARTING_HAND_SIZE_FIRST)
	DeckSystem.draw_many(second_player, DeckSystem.STARTING_HAND_SIZE_SECOND)
	_add_coin(second_player)

	# --- Готово ---
	state.current_phase = GameState.Phase.NOT_STARTED
	state.turn_number = 0
	return state

static func _add_coin(player: PlayerState) -> void:
	DeckSystem.add_to_hand(player, CardDB.make_instance(&"n_moneta", player.player_id))

# ============================================================================
# ПРИВАТНОЕ
# ============================================================================
static func _create_player(player_id: String, display: String, hero_dict: Dictionary) -> PlayerState:
	var hero := _create_hero_instance(player_id, hero_dict)
	var player := PlayerState.new(player_id, display, hero)

	# Колода
	var deck_arr := CardDB.build_deck_instances(hero_dict, player_id)
	for c in deck_arr:
		if c:
			player.deck.append(c)

	return player

static func _create_hero_instance(player_id: String, hero_dict: Dictionary) -> HeroInstance:
	var hero := HeroInstance.new()
	hero.owner_id = player_id
	hero.hero_id = hero_dict.get("id", "")
	hero.hero_name = hero_dict.get("name", "Безымянный")
	hero.max_health = hero_dict.get("health", STARTING_HEALTH)
	hero.current_health = hero.max_health
	hero.hero_power_data = HeroPowerFactory.build(hero_dict)
	hero.set_meta("hero_power_dict", hero_dict.get("hero_power", {}))
	hero.set_meta("color", hero_dict.get("color", Color.WHITE))
	return hero
