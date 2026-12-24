class_name EffectDraw
extends Effect

@export var count := 1
@export var for_opponent := false

func execute(ctx: Dictionary) -> void:
	var player := _get_opponent(ctx) if for_opponent else _get_player(ctx)
	if player == null: return
	if spec.get("if_friendly", false) and (ctx.target == null or ctx.target.owner_id != player.player_id): return
	for i in range(count):
		DeckSystem.draw_one(player, _get_state(ctx), spec.get("discount", 0), spec.get("temporary", false))
