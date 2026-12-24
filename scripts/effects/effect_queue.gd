# Один проход по одновременным смертям освобождает все места до призыва копий.
# Хрипы и реакции на смерть разрешаются до следующей волны исходного заклинания.
class_name EffectQueue
extends RefCounted

var _queue: Array[Dictionary] = []
var _state: GameState
var _resolving := false

func _init(game_state: GameState) -> void:
	_state = game_state

func enqueue(effect: Effect, ctx: Dictionary) -> void:
	if effect: _queue.append({"effect": effect, "ctx": ctx})

func enqueue_many(effects: Array, ctx: Dictionary) -> void:
	for e in effects: enqueue(e, ctx)

func resolve_all() -> void:
	if _resolving or _state.is_game_over(): return
	_resolving = true
	for step in range(1000):
		_process_deaths()
		var result := WinConditionSystem.check(_state)
		if result.game_over or _state.is_game_over():
			if not _state.is_game_over(): WinConditionSystem.apply_result(_state, result)
			_queue.clear()
			break
		if _queue.is_empty(): break
		var entry: Dictionary = _queue.pop_front()
		var effect: Effect = entry.effect
		var ctx: Dictionary = entry.ctx
		# Существо могло умереть или потерять способность от предыдущего триггера.
		if ctx.get("event", "") in ["turn_start", "turn_end"] and (not _state.in_play(ctx.source) or ctx.source.silenced):
			continue
		if effect.can_execute(ctx):
			effect.execute(ctx)
			BattleEvents.effect_resolved.emit(effect)
	if not _queue.is_empty():
		push_error("Слишком длинная цепочка эффектов")
		_queue.clear()
	_resolving = false

func _process_deaths() -> void:
	var after := _queue
	_queue = []
	while true:
		var deaths: Array[MinionInstance] = []
		for pid in _state.player_order:
			var p := _state.get_player(pid)
			for m in p.board.duplicate():
				if not m.pending_destroy and m.current_health > 0: continue
				p.board.erase(m)
				DeckSystem.send_to_graveyard(p, m)
				deaths.append(m)
		if deaths.is_empty(): break
		BoardSystem.refresh_auras(_state)
		for dead in deaths:
			BattleEvents.minion_died.emit(dead.owner_id, dead)
			BoardSystem.on_death(_state, dead)
			SecretSystem.on_minion_died(_state, dead)
			var ctx := {"source": dead, "target": null, "player_id": dead.owner_id, "state": _state}
			EffectTriggerSystem.fire(_state, self, "minion_died", ctx)
			enqueue_many(dead.active_deathrattles, ctx)
	_queue.append_array(after)
