# =============================================================================
# effect_gain_temp_mana.gd — Временные кристаллы маны
# =============================================================================
class_name EffectGainTempMana
extends Effect

@export var amount: int = 1

func execute(ctx: Dictionary) -> void:
	var player := _get_player(ctx)
	if player == null: return
	player.temp_mana += max(0, amount)
	BattleEvents.mana_changed.emit(player.player_id, player.get_total_available_mana(), player.max_mana)
