# =============================================================================
# mana_system.gd — Управление маной
# =============================================================================
class_name ManaSystem
extends RefCounted

## Вызывается в начале хода. Прибавляет 1 к max_mana, пополняет current.
static func start_of_turn_refill(player: PlayerState) -> void:
	if player.max_mana < PlayerState.MAX_MANA:
		player.max_mana += 1
	player.current_mana = player.max_mana
	player.locked_this_turn = mini(player.overload_locked, player.max_mana)
	if player.overload_locked > 0:
		player.current_mana = max(0, player.current_mana - player.overload_locked)
		player.overload_locked = 0
	BattleEvents.mana_changed.emit(player.player_id, player.get_total_available_mana(), player.max_mana)

## Тратит ману на карту/способность.
static func spend(player: PlayerState, amount: int) -> bool:
	if not player.can_pay(amount): return false
	player.pay_mana(amount)
	BattleEvents.mana_changed.emit(player.player_id, player.get_total_available_mana(), player.max_mana)
	return true

## Даёт временную ману до конца хода.
static func grant_temp_mana(player: PlayerState, amount: int) -> void:
	player.temp_mana += amount
	BattleEvents.mana_changed.emit(player.player_id, player.get_total_available_mana(), player.max_mana)

## Даёт ПОСТОЯННУЮ ману (увеличивает max_mana)
static func grant_permanent_mana(player: PlayerState, amount: int, empty := false) -> void:
	var gain := mini(PlayerState.MAX_MANA - player.max_mana, amount)
	player.max_mana += gain
	if not empty:
		player.current_mana += gain
	BattleEvents.mana_changed.emit(player.player_id, player.get_total_available_mana(), player.max_mana)
