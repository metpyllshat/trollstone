# =============================================================================
# effect_clear_board.gd — Уничтожает всех существ на поле
# =============================================================================
class_name EffectClearBoard
extends Effect

func execute(ctx: Dictionary) -> void:
	var state := _get_state(ctx)
	if state == null: return
	for minion in state.get_all_minions():
		DamageSystem.destroy(_get_source(ctx), minion)
