# Одинаковая команда применяется локально, хостом и при повторе подтверждённого хода.
class_name BattleCommands
extends RefCounted

static func command(kind: String, target = null, card: CardInstance = null, attacker = null) -> Dictionary:
	var action := {"type": kind}
	if card: action["card_id"] = card.instance_id
	if target is HeroInstance: action["target_owner_id"] = target.owner_id
	if target is MinionInstance: action["target_instance_id"] = target.instance_id
	if attacker is HeroInstance: action["attacker_owner_id"] = attacker.owner_id
	if attacker is MinionInstance: action["attacker_instance_id"] = attacker.instance_id
	return action

static func apply(state: GameState, queue: EffectQueue, turns: TurnManager, actor_id: String, action: Dictionary) -> String:
	if state == null or state.active_player_id != actor_id or state.current_phase != GameState.Phase.MAIN: return "Сейчас нельзя ходить"
	var p := state.get_player(actor_id)
	if p == null or not action.get("type") is String: return "Некорректная команда"
	for key in ["card_id", "attacker_instance_id", "target_instance_id"]:
		if action.has(key) and not action[key] is int: return "Некорректный номер карты"
	if not state.discover_options.is_empty():
		if action.type == "discover" and DeckSystem.choose_discovery(state, p, action.get("card_id", -1)): return ""
		return "Сначала выберите одно из предложенных заклинаний"
	var target = null
	if action.has("target_instance_id") and action.target_instance_id >= 0:
		target = state.find_minion_on_board(action.target_instance_id)
		if target == null: return "На поле нет такой цели"
	elif action.has("target_owner_id") and action.target_owner_id != "":
		if not action.target_owner_id is String: return "Неверный герой"
		var owner := state.get_player(action.target_owner_id)
		if not owner: return "Неверный герой"
		target = owner.hero
	match action.type:
		"play_card":
			var card := p.find_card_in_hand(action.get("card_id", -1))
			return PlaySystem.try_play_card(state, queue, p, card, target).error
		"hero_power":
			return HeroPowerSystem.try_use(state, queue, p, target).error
		"attack":
			var attacker = p.find_minion_on_board(action.get("attacker_instance_id", -1))
			if action.get("attacker_owner_id") == actor_id: attacker = p.hero
			if attacker == null or (target == null and not p.blind): return "Нет атакующего или цели"
			return CombatSystem.perform_attack(state, queue, attacker, target).error
		"end_turn":
			turns.end_turn()
			return ""
		_:
			return "Неизвестная команда"
