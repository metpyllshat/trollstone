class_name EffectSummon
extends Effect

@export var minion_id: StringName
@export var count := 1
@export var for_opponent := false

func execute(ctx: Dictionary) -> void:
	var owner := _get_opponent(ctx) if for_opponent else _get_player(ctx)
	var template := CardDB.get_card(minion_id) as MinionCardData
	if owner == null or template == null: return
	var available := mini(count, PlayerState.MAX_BOARD_SIZE - owner.board.size())
	var bonus := count - available if spec.get("buff_overflow", false) else 0
	for i in range(available):
		var m := MinionInstance.new(template, owner.player_id)
		m.attack += bonus
		m.max_health += bonus
		m.current_health += bonus
		BoardSystem.summon(_get_state(ctx), owner, m)
