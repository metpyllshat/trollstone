# =============================================================================
# effect_buff.gd — Бафф/дебафф ярости и психики миньона
# =============================================================================
class_name EffectBuff
extends Effect

@export var attack_bonus: int = 0     # ярость
@export var health_bonus: int = 0     # психика (увеличивает И max И current)
@export var grant_taunt: bool = false
@export var grant_divine_shield: bool = false
@export var grant_windfury: bool = false
@export var random_friendly_minion: bool = false

func execute(ctx: Dictionary) -> void:
	var t = _get_target(ctx)
	if random_friendly_minion:
		var state := _get_state(ctx)
		if state == null:
			return
		var candidates := state.get_friendly_minions(String(ctx.get("player_id", "")))
		if candidates.is_empty():
			return
		t = candidates[state.rng.randi_range(0, candidates.size() - 1)]
	if not t is MinionInstance or not _get_state(ctx).in_play(t): return
	var m: MinionInstance = t

	if attack_bonus != 0:
		m.attack = max(0, m.attack + attack_bonus)
	if health_bonus != 0:
		m.max_health += health_bonus
		m.current_health += health_bonus
		if m.current_health <= 0:
			m.pending_destroy = true

	if grant_taunt:         m.has_taunt = true
	if grant_divine_shield: m.has_divine_shield = true
	if grant_windfury:
		m.has_windfury = true
		m.max_attacks_per_turn = 2

	BattleEvents.minion_stats_changed.emit(m)
