# =============================================================================
# profile.gd — Autoload "Profile"
# Локальный профиль игрока: ник и статистика матчей (общая и по героям).
# Хранится в user://profile.cfg (ConfigFile), ничего не уходит в сеть.
# =============================================================================
extends Node

const PATH := "user://profile.cfg"

var nickname := ""
var matches := 0
var wins := 0
var losses := 0
var draws := 0
## hero_id -> { "matches": int, "wins": int, "losses": int, "draws": int }
var heroes := {}
## Для автотестов: false — изменения живут только в памяти и не пишутся в файл.
var persist := true

func _ready() -> void:
	load_profile()
	print("[Profile] Ник: %s · матчей: %d · побед: %d" % [nickname if not nickname.is_empty() else "—", matches, wins])

func needs_setup() -> bool:
	return nickname.strip_edges().is_empty()

func set_nickname(value: String) -> void:
	var clean := value.strip_edges()
	if clean.is_empty():
		return
	nickname = clean.substr(0, 20)
	save_profile()

func _hero_entry(hero_id: String) -> Dictionary:
	if not heroes.has(hero_id):
		heroes[hero_id] = {"matches": 0, "wins": 0, "losses": 0, "draws": 0}
	return heroes[hero_id]

## result: "win" | "loss" | "draw"
func record_match(hero_id: String, result: String) -> void:
	matches += 1
	var entry := _hero_entry(hero_id)
	entry["matches"] = int(entry.get("matches", 0)) + 1
	match result:
		"win":
			wins += 1
			entry["wins"] = int(entry.get("wins", 0)) + 1
		"loss":
			losses += 1
			entry["losses"] = int(entry.get("losses", 0)) + 1
		_:
			draws += 1
			entry["draws"] = int(entry.get("draws", 0)) + 1
	heroes[hero_id] = entry
	save_profile()

func winrate() -> float:
	if matches <= 0:
		return 0.
	return float(wins) / float(matches) * 100.

func hero_stats(hero_id: String) -> Dictionary:
	return _hero_entry(hero_id).duplicate()

func hero_winrate(hero_id: String) -> float:
	var entry := hero_stats(hero_id)
	var played := int(entry.get("matches", 0))
	if played <= 0:
		return 0.
	return float(entry.get("wins", 0)) / float(played) * 100.

func hero_ids_played() -> Array[String]:
	var result: Array[String] = []
	for hero_id in heroes.keys():
		if int(heroes[hero_id].get("matches", 0)) > 0:
			result.append(String(hero_id))
	return result

func reset_stats() -> void:
	matches = 0
	wins = 0
	losses = 0
	draws = 0
	heroes = {}
	save_profile()

func save_profile() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("profile", "nickname", nickname)
	config.set_value("stats", "matches", matches)
	config.set_value("stats", "wins", wins)
	config.set_value("stats", "losses", losses)
	config.set_value("stats", "draws", draws)
	for hero_id in heroes:
		config.set_value("heroes", String(hero_id), heroes[hero_id])
	var err := config.save(PATH)
	if err != OK:
		push_warning("[Profile] Не удалось сохранить профиль: %d" % err)

func load_profile() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	nickname = String(config.get_value("profile", "nickname", ""))
	matches = int(config.get_value("stats", "matches", 0))
	wins = int(config.get_value("stats", "wins", 0))
	losses = int(config.get_value("stats", "losses", 0))
	draws = int(config.get_value("stats", "draws", 0))
	heroes.clear()
	if config.has_section("heroes"):
		for key in config.get_section_keys("heroes"):
			var value = config.get_value("heroes", key, {})
			if value is Dictionary:
				heroes[String(key)] = value

## Для автотестов: очистить состояние в памяти (без записи на диск).
func clear_memory() -> void:
	nickname = ""
	matches = 0
	wins = 0
	losses = 0
	draws = 0
	heroes = {}
