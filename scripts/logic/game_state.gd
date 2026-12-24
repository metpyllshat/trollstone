# =============================================================================
# game_state.gd — Состояние всей партии
# Single source of truth. Все системы пишут сюда, UI читает отсюда.
# =============================================================================
class_name GameState
extends RefCounted

enum Phase {
	NOT_STARTED,
	MULLIGAN,        # на будущее — замена стартовых карт
	TURN_START,
	MAIN,            # игрок принимает решения
	TURN_END,
	GAME_OVER
}

# --- Игроки ---
var players: Dictionary = {}          # player_id → PlayerState
var player_order: Array[String] = []  # ["player_1", "player_2"] — порядок ходов

# --- Текущий ход ---
var active_player_id: String = ""
var spells_this_turn: Array[StringName] = []
var previous_spells: Array[StringName] = []
var board_theme: StringName = &""
var discover_options: Array[CardInstance] = []
var turn_number: int = 0              # увеличивается каждый ход (1, 2, 3...)
var current_phase: Phase = Phase.NOT_STARTED
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# --- Результат ---
var winner_id: String = ""            # "" пока не закончилась
var is_draw: bool = false

# ============================================================================
# КОНСТРУКТОР
# ============================================================================
func _init() -> void:
	pass

func add_player(player: PlayerState) -> void:
	players[player.player_id] = player
	player_order.append(player.player_id)

func get_player(player_id: String) -> PlayerState:
	return players.get(player_id, null)

func get_active_player() -> PlayerState:
	return players.get(active_player_id, null)

func get_opponent_of(player_id: String) -> PlayerState:
	for pid in player_order:
		if pid != player_id:
			return players[pid]
	return null

func get_opponent_id(player_id: String) -> String:
	for pid in player_order:
		if pid != player_id:
			return pid
	return ""

# ============================================================================
# ХОДЫ
# ============================================================================
func switch_active_player() -> void:
	if player_order.is_empty(): return
	if active_player_id == "":
		active_player_id = player_order[0]
		return
	var idx = player_order.find(active_player_id)
	idx = (idx + 1) % player_order.size()
	active_player_id = player_order[idx]

func can_act(player: PlayerState) -> bool:
	return player != null and player == get_active_player() and current_phase == Phase.MAIN and discover_options.is_empty()

func pick(items: Array):
	return null if items.is_empty() else items[rng.randi_range(0, items.size() - 1)]

func in_play(character) -> bool:
	if character is HeroInstance:
		return not character.is_dead() and get_all_heroes().has(character)
	return character is MinionInstance and character.current_health > 0 and not character.pending_destroy and get_all_minions().has(character)

func targets_for(player: PlayerState, descriptor: TargetDescriptor) -> Array:
	return get_all_characters().filter(func(c):
		return in_play(c) and (descriptor == null or descriptor.matches(c, player.player_id))
	)

func is_game_over() -> bool:
	return current_phase == Phase.GAME_OVER

# ============================================================================
# ПОИСК ПЕРСОНАЖЕЙ ПО ВСЕМУ ПОЛЮ (для эффектов AoE и т.д.)
# ============================================================================
func get_all_minions() -> Array[MinionInstance]:
	var result: Array[MinionInstance] = []
	for pid in player_order:
		for m in players[pid].board:
			if not m.pending_destroy:
				result.append(m)
	return result

func find_minion_on_board(instance_id: int) -> MinionInstance:
	for pid in player_order:
		var minion := get_player(pid).find_minion_on_board(instance_id)
		if minion and not minion.pending_destroy and minion.current_health > 0:
			return minion
	return null

func get_all_heroes() -> Array[HeroInstance]:
	var result: Array[HeroInstance] = []
	for pid in player_order:
		if players[pid].hero:
			result.append(players[pid].hero)
	return result

func get_all_characters() -> Array:
	var result: Array = []
	result.append_array(get_all_heroes())
	result.append_array(get_all_minions())
	return result

func get_enemy_minions(player_id: String) -> Array[MinionInstance]:
	var opp = get_opponent_of(player_id)
	if opp == null: return []
	return opp.board.filter(func(m): return not m.pending_destroy)

func get_friendly_minions(player_id: String) -> Array[MinionInstance]:
	var p = get_player(player_id)
	if p == null: return []
	return p.board.filter(func(m): return not m.pending_destroy)

# ============================================================================
# DEBUG
# ============================================================================
func debug_print() -> void:
	print("=== GameState (turn %d, phase %s) ===" % [turn_number, Phase.keys()[current_phase]])
	print("Active: %s" % active_player_id)
	for pid in player_order:
		print("  ", players[pid].debug_string())
