# Секреты реагируют во время чужого хода в порядке выкладывания.
class_name SecretSystem
extends RefCounted

static func on_enemy_spell(state: GameState, caster_id: String, spell: CardInstance) -> bool:
	var owner := state.get_opponent_of(caster_id)
	var caster := state.get_player(caster_id)
	if not _enabled(state, owner): return false
	for secret in owner.secrets.duplicate():
		match secret.data.secret_trigger:
			"enemy_spell_copy":
				_reveal(owner, secret)
				var copy := CardInstance.new(spell.data, owner.player_id)
				copy.base_cost = spell.base_cost
				DeckSystem.add_to_hand(owner, copy)
			"enemy_spell_counter":
				_reveal(owner, secret)
				DeckSystem.send_to_graveyard(caster, spell)
				return true
			"enemy_spell_return":
				_reveal(owner, secret)
				spell.base_cost = mini(10, spell.base_cost + 3)
				DeckSystem.add_to_hand(caster, spell)
				return true
	return false

static func before_damage(state: GameState, target, amount: int) -> bool:
	if amount <= 0 or not target is HeroInstance: return false
	return _consume(state, state.get_player(target.owner_id), "hero_damaged") != null

## true отменяет оставшиеся стадии атаки.
static func intercept_attack(state: GameState, attacker, target) -> bool:
	var owner := state.get_player(target.owner_id)
	if not _enabled(state, owner): return false
	for secret in owner.secrets.duplicate():
		match secret.data.secret_trigger:
			"character_attacked":
				_reveal(owner, secret)
				DamageSystem.deal(state, secret, attacker, 6)
				if not state.in_play(attacker): return true
			"hero_attacked":
				if target is HeroInstance:
					_reveal(owner, secret)
					return true
	return false

static func on_minion_summoned(state: GameState, summoned: MinionInstance) -> void:
	var owner := state.get_opponent_of(summoned.owner_id)
	if owner == null or owner.board.size() >= PlayerState.MAX_BOARD_SIZE: return
	if _consume(state, owner, "enemy_minion_summoned"):
		BoardSystem.summon(state, owner, BoardSystem.copy_minion(summoned, owner, false))

static func on_minion_died(state: GameState, dead: MinionInstance) -> void:
	var owner := state.get_player(dead.owner_id)
	if not _enabled(state, owner): return
	for secret in owner.secrets.duplicate():
		match secret.data.secret_trigger:
			"revive_copy":
				if owner.board.size() >= PlayerState.MAX_BOARD_SIZE: continue
				_reveal(owner, secret)
				BoardSystem.summon(state, owner, BoardSystem.copy_minion(dead, owner, true))
			"avenge":
				var attacker = DamageSystem.killer(state, dead)
				if attacker == null or dead.attack <= 0: continue
				_reveal(owner, secret)
				DamageSystem.deal(state, secret, attacker, dead.attack)

static func on_damage(state: GameState, source, target, amount: int) -> void:
	if amount <= 3 or not source is MinionInstance or source.owner_id == target.owner_id: return
	if not state.in_play(source): return
	var secret := _consume(state, state.get_player(target.owner_id), "enemy_minion_damage")
	if secret: DamageSystem.destroy(secret, source)

static func on_minion_attacks_hero(state: GameState, attacker, target) -> void:
	if not attacker is MinionInstance or not target is HeroInstance: return
	var secret := _consume(state, state.get_player(target.owner_id), "enemy_minion_attacks_hero")
	if secret:
		DamageSystem.missiles(state, secret, target.owner_id, 6)

static func _enabled(state: GameState, owner: PlayerState) -> bool:
	return owner != null and owner.player_id != state.active_player_id and not owner.secrets.is_empty()

static func _consume(state: GameState, owner: PlayerState, trigger_name: String) -> CardInstance:
	if not _enabled(state, owner): return null
	for secret in owner.secrets:
		if secret.data.secret_trigger == trigger_name:
			_reveal(owner, secret)
			return secret
	return null

static func _reveal(owner: PlayerState, secret: CardInstance) -> void:
	owner.secrets.erase(secret)
	DeckSystem.send_to_graveyard(owner, secret)
	BattleEvents.secret_triggered.emit(owner.player_id, secret)
