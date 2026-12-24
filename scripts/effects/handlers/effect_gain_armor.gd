# =============================================================================
# effect_gain_armor.gd — Даёт броню герою владельцу
# =============================================================================
class_name EffectGainArmor
extends Effect

@export var amount: int = 2

func execute(ctx: Dictionary) -> void:
	var player := _get_player(ctx)
	if player == null or player.hero == null: return
	player.hero.armor += amount
	BattleEvents.armor_changed.emit(player.hero, player.hero.armor)
