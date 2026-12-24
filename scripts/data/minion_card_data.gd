# =============================================================================
# minion_card_data.gd — Карта-миньон
# =============================================================================
class_name MinionCardData
extends CardData

@export_group("Stats")
@export var base_attack: int = 1   # ЯРОСТЬ
@export var base_health: int = 1   # ПСИХИКА

@export_group("Tribe")
@export var tribe: String = "Урод"

@export_group("Keywords")
@export var has_taunt: bool = false           # провокация
@export var has_charge: bool = false          # рывок
@export var has_rush: bool = false            # натиск
@export var has_divine_shield: bool = false   # божественный щит
@export var has_windfury: bool = false        # неистовство ветра
@export var has_stealth: bool = false         # маскировка
@export var has_poisonous: bool = false       # яд
@export var has_lifesteal: bool = false       # похищение жизни

@export_group("Triggered Effects")
## Эффекты предсмертного хрипа
@export var deathrattle_effects: Array[Effect] = []

func _init():
	card_type = CardType.MINION
