# =============================================================================
# card_database.gd — Глобальный реестр всех CardData в игре
# При старте конвертирует данные из GameData в Resource.
# =============================================================================
extends Node

var _cards: Dictionary = {}  # id (StringName) → CardData

func _ready() -> void:
	_build_from_game_data()
	print("[CardDB] Загружено карт: %d" % _cards.size())

var spell_pool: Array[StringName] = []
var class_pools: Dictionary = {}

func _build_from_game_data() -> void:
	# Нейтральные
	for d in GameData.neutral_cards:
		_register(CardMigration.dict_to_card_data(d))
	# Классовые из всех героев
	for hero in GameData.heroes:
		var ids: Array[StringName] = []
		for d in hero.get("class_deck", []):
			_register(CardMigration.dict_to_card_data(d))
			ids.append(StringName(d.id))
		class_pools[StringName(hero.id)] = ids
	for id in _cards:
		if _cards[id] is SpellCardData:
			spell_pool.append(id)
	for token in CardRules.TOKENS:
		_register(CardMigration.dict_to_card_data(token))

func _register(card: CardData) -> void:
	if card.id == "":
		push_warning("Карта без id: %s" % card.card_name)
		return
	_cards[card.id] = card

func get_card(id: StringName) -> CardData:
	return _cards.get(id, null)

func has_card(id: StringName) -> bool:
	return _cards.has(id)

## Создаёт runtime-инстансы для колоды героя, разворачивая copies
func build_deck_instances(hero_dict: Dictionary, owner_id: String) -> Array:
	var result: Array = []
	# Нейтральные
	for d in GameData.neutral_cards:
		var copies: int = d.get("copies", 1)
		for i in range(copies):
			result.append(make_instance(d.get("id", ""), owner_id))
	# Классовые
	for d in hero_dict.get("class_deck", []):
		var copies: int = d.get("copies", 1)
		for i in range(copies):
			result.append(make_instance(d.get("id", ""), owner_id))
	return result

func make_instance(card_id: StringName, owner_id: String) -> CardInstance:
	var data: CardData = get_card(card_id)
	if data == null:
		push_error("Карта не найдена в БД: %s" % card_id)
		return null
	if data is MinionCardData:
		return MinionInstance.new(data, owner_id)
	if data is WeaponCardData:
		return WeaponInstance.new(data, owner_id)
	if data is HeroCardData:
		return HeroCardInstance.new(data, owner_id)
	return CardInstance.new(data, owner_id)
