# =============================================================================
# win_condition_system.gd — Проверка условий победы
# =============================================================================
class_name WinConditionSystem
extends RefCounted

## Проверяет, кто проиграл / выиграл.
## Возвращает Dictionary: { "game_over": bool, "winner_id": String, "is_draw": bool }
static func check(state: GameState) -> Dictionary:
	var dead_players: Array[String] = []
	for pid in state.player_order:
		var p: PlayerState = state.players[pid]
		if p.hero == null or p.hero.is_dead():
			dead_players.append(pid)

	if dead_players.is_empty():
		return { "game_over": false, "winner_id": "", "is_draw": false }

	# Оба умерли — ничья
	if dead_players.size() >= 2:
		return { "game_over": true, "winner_id": "", "is_draw": true }

	# Один умер — другой победил
	var loser = dead_players[0]
	var winner = state.get_opponent_id(loser)
	return { "game_over": true, "winner_id": winner, "is_draw": false }

## Применяет результат проверки к state и эмитит battle_ended.
static func apply_result(state: GameState, result: Dictionary) -> void:
	if not result.get("game_over", false): return
	state.current_phase = GameState.Phase.GAME_OVER
	state.winner_id = result.get("winner_id", "")
	state.is_draw = result.get("is_draw", false)
	BattleEvents.battle_ended.emit(state.winner_id)
