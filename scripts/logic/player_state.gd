# =============================================================================
# player_state.gd — Состояние одного игрока
# Содержит: героя, колоду, руку, поле, кладбище, ману.
# Чистые данные + операции над ними. Не знает про другие системы.
# =============================================================================
class_name PlayerState
extends RefCounted

# --- Идентификация ---
var player_id: String = ""           # "player_1" / "player_2"
var display_name: String = ""        # для UI
var hero: HeroInstance = null

# --- Зоны ---
var deck: Array[CardInstance] = []           # верх — конец массива (pop_back для добора)
var hand: Array[CardInstance] = []
var board: Array[MinionInstance] = []        # максимум 7
var graveyard: Array[CardInstance] = []
var secrets: Array[CardInstance] = []        # секреты в игре

# --- Мана ---
var max_mana: int = 0                # «кристаллов всего» (0..10)
var current_mana: int = 0            # «доступной маны на ход»
var temp_mana: int = 0               # бонусные кристаллы на этот ход (Innervate-like)
var overload_locked: int = 0
var locked_this_turn := 0
var unused_mana := 0
var spell_damage := 0
var spell_tax := 0
var spells_blocked := false
var block_next_turn := false
var blind := false
var blind_next_turn := false
var dead_sisters: Dictionary = {}
const MAX_SECRETS := 5

# --- Лимиты ---
const MAX_HAND_SIZE: int = 10
const MAX_BOARD_SIZE: int = 7
const MAX_MANA: int = 10

# --- Статистика партии (для логов и AI) ---
var fatigue_counter: int = 0         # каждое срабатывание +1
var cards_played_this_turn: int = 0
var minions_played_this_turn: int = 0
var spells_cast_this_turn: int = 0
var damage_dealt_this_turn: int = 0

# ============================================================================
# КОНСТРУКТОР
# ============================================================================
func _init(p_id: String, p_name: String, hero_instance: HeroInstance) -> void:
	player_id = p_id
	display_name = p_name
	hero = hero_instance
	if hero:
		hero.owner_id = p_id

# ============================================================================
# МАНА
# ============================================================================
func get_total_available_mana() -> int:
	return current_mana + temp_mana

func can_pay(amount: int) -> bool:
	return get_total_available_mana() >= amount

## Тратим ману (сначала временную, потом основную)
func pay_mana(amount: int) -> void:
	if amount <= 0: return
	var remaining = amount
	if temp_mana > 0:
		var from_temp = min(temp_mana, remaining)
		temp_mana -= from_temp
		remaining -= from_temp
	current_mana -= remaining
	if current_mana < 0: current_mana = 0

# ============================================================================
# КАРТЫ — поиск
# ============================================================================
func find_card_in_hand(instance_id: int) -> CardInstance:
	for c in hand:
		if c.instance_id == instance_id: return c
	return null

func find_minion_on_board(instance_id: int) -> MinionInstance:
	for m in board:
		if m.instance_id == instance_id: return m
	return null

func get_taunt_minions() -> Array[MinionInstance]:
	var result: Array[MinionInstance] = []
	for m in board:
		if m.has_taunt and not m.has_stealth and not m.pending_destroy:
			result.append(m)
	return result

func has_taunt_on_board() -> bool:
	for m in board:
		if m.has_taunt and not m.has_stealth and not m.pending_destroy:
			return true
	return false

# ============================================================================
# СБРОС ПОХОДОВЫХ ФЛАГОВ
# ============================================================================
func reset_turn_flags() -> void:
	cards_played_this_turn = 0
	minions_played_this_turn = 0
	spells_cast_this_turn = 0
	damage_dealt_this_turn = 0
	temp_mana = 0
	spell_damage = 0
	spells_blocked = block_next_turn
	block_next_turn = false
	blind = blind_next_turn
	blind_next_turn = false
	for m in board:
		m.attacks_this_turn = 0
		m.summoned_this_turn = false
		m.summoning_sickness = false
	if hero:
		hero.damage_limit = 0
		hero.attacks_this_turn = 0
		hero.hero_power_used_this_turn = false
		if hero.weapon and hero.weapon.durability <= 0:
			hero.lose_weapon()

# ============================================================================
# DEBUG
# ============================================================================
func debug_string() -> String:
	return "[%s] HP=%d Mana=%d/%d Hand=%d Deck=%d Board=%d" % [
		display_name,
		hero.current_health if hero else -1,
		get_total_available_mana(),
		max_mana,
		hand.size(),
		deck.size(),
		board.size()
	]
