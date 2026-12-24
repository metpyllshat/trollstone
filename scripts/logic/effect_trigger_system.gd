# =============================================================================
# effect_trigger_system.gd — Разрешение событийных эффектов на картах
# =============================================================================
class_name EffectTriggerSystem
extends RefCounted

static func fire(state: GameState, queue: EffectQueue, event_name: String, event_context: Dictionary = {}) -> void:
	if state == null or queue == null:
		return
	for player_id in state.player_order:
		var player: PlayerState = state.get_player(player_id)
		if player == null:
			continue
		for minion in player.board.duplicate():
			if minion.pending_destroy:
				continue
			for trigger in minion.active_triggers:
				if String(trigger.get("event", "")) != event_name:
					continue
				if bool(trigger.get("owner_turn_only", false)) and String(event_context.get("player_id", "")) != player_id:
					continue
				var required_side := String(trigger.get("side", "any"))
				var event_player := String(event_context.get("player_id", ""))
				if required_side == "friendly" and event_player != player_id:
					continue
				if required_side == "enemy" and event_player == player_id:
					continue
				var trigger_ctx := {
					"source": minion,
					"target": event_context.get("target", null),
					"player_id": player_id,
					"state": state,
					"event": event_name,
					"event_context": event_context
				}
				queue.enqueue_many(trigger.get("effects", []), trigger_ctx)
	if not queue._resolving:
		queue.resolve_all()
