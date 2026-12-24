# =============================================================================
# hero_power_system.gd — Использование силы героя
# =============================================================================
class_name HeroPowerSystem
extends RefCounted

class UseResult:
	var success: bool = false
	var error: String = ""
	func _init(s: bool, e: String = "") -> void:
		success = s
		error = e

static func try_use(
	state: GameState,
	queue: EffectQueue,
	player: PlayerState,
	target = null
) -> UseResult:
	if state == null or state.current_phase != GameState.Phase.MAIN:
		return UseResult.new(false, "Сейчас нельзя использовать силу героя")
	if not state.can_act(player):
		return UseResult.new(false, "Не ваш ход")
	if player.hero == null:
		return UseResult.new(false, "Нет героя")
	if player.hero.hero_power_data == null:
		return UseResult.new(false, "Нет силы героя")
	if player.hero.hero_power_used_this_turn:
		return UseResult.new(false, "Сила героя уже использована")

	var power: HeroPowerData = player.hero.hero_power_data
	if not player.can_pay(power.cost):
		return UseResult.new(false, "Не хватает маны")

	# Проверка цели
	if power.requires_target:
		var options := state.targets_for(player, power.target_filter)
		if options.is_empty(): return UseResult.new(false, "Нет подходящей цели")
		if player.blind:
			target = state.pick(options)
		elif not options.has(target):
			return UseResult.new(false, "Неподходящая цель")
	elif target != null:
		return UseResult.new(false, "Эта сила не выбирает цель")

	# Списываем ману, помечаем использованной
	ManaSystem.spend(player, power.cost)
	player.hero.hero_power_used_this_turn = true

	# Эмитим событие
	BattleEvents.hero_power_used.emit(player.player_id, target)

	# В очередь
	var ctx := {
		"source": player.hero,
		"target": target,
		"player_id": player.player_id,
		"state": state,
	}
	queue.enqueue_many(power.effects, ctx)
	queue.resolve_all()

	return UseResult.new(true)
