# Бесплатные заклинания разрешаются по одному. Запрещаем повтор предка
# в текущей цепочке, иначе «Шаблончики» могут зациклиться на самих себе.
class_name EffectCast
extends Effect

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	var player := _get_player(ctx)
	var chain: Array = ctx.get("chain", []).duplicate()
	chain.append(ctx.source.data.id)
	var pool := state.previous_spells if spec.op == "replay_spell" else CardDB.spell_pool
	for i in range(spec.get("count", 1)):
		if state.is_game_over(): break
		var choices := pool.filter(func(id):
			if id in chain: return false
			var data := CardDB.get_card(id) as SpellCardData
			return data != null and PlaySystem.condition_error(state, player, data).is_empty()
		)
		if choices.is_empty(): break
		PlaySystem.cast_free(state, player, state.pick(choices), chain)
