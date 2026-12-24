# =============================================================================
# effect_increase_enemy_card_cost.gd — Душним
# Увеличивает cost случайной карты в руке противника
# =============================================================================
class_name EffectIncreaseEnemyCardCost
extends Effect

@export var amount: int = 1
@export var max_cost: int = 10

func execute(ctx: Dictionary) -> void:
	var opp := _get_opponent(ctx)
	if opp == null or opp.hand.is_empty(): return
	var state := _get_state(ctx)
	if state == null: return
	var card: CardInstance = opp.hand[state.rng.randi_range(0, opp.hand.size() - 1)]
	if card.current_cost < max_cost:
		card.current_cost = mini(max_cost, card.current_cost + amount)
		BattleEvents.hand_changed.emit(opp.player_id)
		BattleEvents.animation_requested.emit({"kind": "increase_cost", "target": opp.hero})
