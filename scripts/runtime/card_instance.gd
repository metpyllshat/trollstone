# =============================================================================
# card_instance.gd — Живая карта в партии
# Привязана к CardData (шаблону), но имеет собственное состояние.
# =============================================================================
class_name CardInstance
extends RefCounted

static var _next_id: int = 0

static func reset_id_sequence() -> void:
	_next_id = 0

var instance_id: int             # уникальный id внутри партии
var data: CardData               # шаблон
var owner_id: String             # "player_1" / "player_2"
## Цена в руке без аур. Скидки и штрафы не меняют шаблон или чужую ауру.
var base_cost: int
var spell_tax: int = 0
var expires_at_end: bool = false
var current_cost: int:
	get: return base_cost + spell_tax
	set(value): base_cost = maxi(0, value - spell_tax)

## Где сейчас находится карта
enum Zone { DECK, HAND, BOARD, GRAVEYARD, SECRET_AREA, REMOVED }
var zone: Zone = Zone.DECK

func _init(card_data: CardData, owner: String):
	_next_id += 1
	instance_id = _next_id
	data = card_data
	owner_id = owner
	current_cost = card_data.cost

func is_minion_instance() -> bool: return false
func is_hero_instance()   -> bool: return false
func is_weapon_instance()  -> bool: return false
func is_hero_card_instance() -> bool: return false

func to_debug_string() -> String:
	return "[%d] %s (%s)" % [instance_id, data.card_name, owner_id]
