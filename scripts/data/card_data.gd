# =============================================================================
# card_data.gd — Базовый шаблон карты (Resource)
# Хранит ВСЁ статичное: id, имя, текст, кост, эффекты.
# Не хранит ничего изменяемого — для этого есть CardInstance.
# =============================================================================
class_name CardData
extends Resource

enum CardType { MINION, SPELL, WEAPON, HERO_CARD }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

@export var id: StringName = ""
@export var card_name: String = "???"
@export_multiline var description: String = ""
@export var cost: int = 0
@export var card_type: CardType = CardType.MINION
@export var rarity: Rarity = Rarity.COMMON

@export_group("Visuals")
@export var portrait_path: String = ""
@export var tint: Color = Color.WHITE
## Явный флаг легендарности. Включает отдельную анимацию призыва.
## Даже если флаг не выставлен, редкость LEGENDARY считается легендарной.
@export var legendary: bool = false

@export_group("Effects")
## Эффекты, срабатывающие при розыгрыше карты (Боевой клич / тело заклинания)
@export var on_play_effects: Array[Effect] = []

## Триггеры — эффекты, висящие на карте (срабатывают по событиям)
## Формат: { "trigger": "on_turn_end", "effects": [...] }
@export var triggers: Array[Dictionary] = []

@export_group("Targeting")
## Нужна ли цель при розыгрыше
@export var requires_target: bool = false
@export var target_filter: TargetDescriptor = null
## Дополнительное условие розыгрыша и постоянные свойства шаблона.
@export var requirement: StringName = &""
@export var traits: Array = []

func is_minion() -> bool:    return card_type == CardType.MINION
func is_spell() -> bool:     return card_type == CardType.SPELL
func is_weapon() -> bool:    return card_type == CardType.WEAPON
func is_hero_card() -> bool: return card_type == CardType.HERO_CARD
func is_legendary() -> bool: return legendary or rarity == Rarity.LEGENDARY
