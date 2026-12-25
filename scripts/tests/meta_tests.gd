# =============================================================================
# meta_tests.gd — headless-проверки блоков 2–3: аудио-ассеты, заглушки карт,
# музыка/SFX, заглушение звука, профиль (ник + статистика).
# Запуск: godot --headless --path . --scene res://scenes/test_meta.tscn
# Файл профиля на диске не трогаем: работаем в памяти и возвращаем как было.
# =============================================================================
extends Node

var errors: Array[String] = []
var checks := 0

func _ready() -> void:
	_test_audio_assets()
	_test_card_stubs()
	_test_music_context()
	_test_mute()
	_test_profile()
	_test_scenes()
	_test_screens_build()
	for error in errors: push_error(error)
	print("META TESTS | %d проверок, ошибок %d" % [checks, errors.size()])
	if errors.is_empty():
		print("META TESTS PASSED")
	get_tree().quit(0 if errors.is_empty() else 1)

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: errors.append(label)

func _size(path: String) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var file := FileAccess.open(path, FileAccess.READ)
	return 0 if file == null else file.get_length()

# ---------------------------------------------------------------------------
# 1. Музыка и SFX
# ---------------------------------------------------------------------------
func _test_audio_assets() -> void:
	_check(_size("res://assets/audio/music/menu.ogg") > 4096, "Трек меню на месте")
	_check(_size("res://assets/audio/music/battle.ogg") > 4096, "Трек боя на месте")
	_check(AudioManager.missing_assets().is_empty(),
		"Нет пропавших ассетов: %s" % str(AudioManager.missing_assets()))
	for id in ["summon", "legendary", "death", "attack", "damage", "heal", "burn", "click", "end_turn"]:
		_check(_size("res://assets/audio/sfx/%s.ogg" % id) > 512, "SFX %s на месте" % id)
	var stream: AudioStream = load("res://assets/audio/music/menu.ogg")
	_check(stream is AudioStreamOggVorbis, "Трек меню читается движком как OGG")

# ---------------------------------------------------------------------------
# 2. Заглушки карт: у каждой карты из данных есть свой .ogg
# ---------------------------------------------------------------------------
func _card_ids() -> Array[String]:
	var pattern := RegEx.new()
	pattern.compile("\"id\"\\s*:\\s*\"([a-z0-9_]+)\"")
	var result: Array[String] = []
	for path in ["res://scripts/game_data.gd", "res://scripts/data/card_rules.gd"]:
		if not FileAccess.file_exists(path):
			continue
		var text := FileAccess.get_file_as_string(path)
		for found in pattern.search_all(text):
			var id := found.get_string(1)
			if not result.has(id):
				result.append(id)
	return result

func _test_card_stubs() -> void:
	var ids := _card_ids()
	_check(ids.size() >= 100, "Карт в данных: %d" % ids.size())
	var missing: Array[String] = []
	for id in ids:
		if _size(AudioManager.card_stub_path(id)) < 512:
			missing.append(id)
	_check(missing.is_empty(), "Заглушки карт: пропущено %d (%s)" % [missing.size(), str(missing.slice(0, 5))])
	var folder := DirAccess.open("res://assets/audio/cards")
	_check(folder != null, "Папка заглушек карт существует")
	if folder != null:
		_check(folder.get_files().size() >= ids.size(),
			"Файлов заглушек: %d" % folder.get_files().size())
	var distinct := {}
	for id in ids.slice(0, 20):
		distinct[_size(AudioManager.card_stub_path(id))] = true
	_check(distinct.size() > 1, "Заглушки не однотипные по размеру")

# ---------------------------------------------------------------------------
# 3. Переключение музыкальных тем
# ---------------------------------------------------------------------------
func _test_music_context() -> void:
	AudioManager.set_context("menu")
	_check(AudioManager.context == "menu", "Контекст меню включается")
	AudioManager.set_context("battle")
	_check(AudioManager.context == "battle", "Контекст боя включается")

# ---------------------------------------------------------------------------
# 4. Заглушение
# ---------------------------------------------------------------------------
func _test_mute() -> void:
	var was := Settings.muted
	Settings.muted = true
	Settings._apply_mute()
	var music_idx := AudioServer.get_bus_index("Music")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	var master_idx := AudioServer.get_bus_index("Master")
	_check(music_idx != -1 and AudioServer.is_bus_mute(music_idx), "Mute глушит шину Music")
	_check(sfx_idx != -1 and AudioServer.is_bus_mute(sfx_idx), "Mute глушит шину SFX")
	_check(master_idx != -1 and AudioServer.is_bus_mute(master_idx), "Mute глушит Master")
	Settings.muted = false
	Settings._apply_mute()
	_check(not AudioServer.is_bus_mute(music_idx), "Снятие mute возвращает звук")
	Settings.muted = was
	Settings._apply_mute()
	_check(Settings.get("muted") != null, "У Settings есть поле muted")

# ---------------------------------------------------------------------------
# 5. Профиль: ник и статистика (в памяти, без записи на диск)
# ---------------------------------------------------------------------------
func _test_profile() -> void:
	var saved_name := Profile.nickname
	var saved_matches := Profile.matches
	var saved_wins := Profile.wins
	var saved_losses := Profile.losses
	var saved_draws := Profile.draws
	var saved_heroes: Dictionary = Profile.heroes.duplicate(true)
	var file_before := FileAccess.get_modified_time("user://profile.cfg")

	# Ничего не пишем на диск: профиль пользователя не должен пострадать.
	Profile.persist = false
	Profile.clear_memory()
	_check(Profile.needs_setup(), "Пустой ник требует настройки")
	Profile.set_nickname("  Тестовый Тролль  ")
	_check(Profile.nickname == "Тестовый Тролль", "Ник обрезается по краям")
	_check(not Profile.needs_setup(), "После ввода ника настройка не нужна")
	_check(Profile.matches == 0 and Profile.winrate() == 0., "Нулевая статистика: винрейт 0")

	Profile.record_match("pablo", "win")
	Profile.record_match("pablo", "loss")
	Profile.record_match("tim_pricel", "win")
	Profile.record_match("dasha", "draw")
	_check(Profile.matches == 4, "4 матча записаны")
	_check(Profile.wins == 2 and Profile.losses == 1 and Profile.draws == 1, "W/L/D посчитаны")
	_check(absf(Profile.winrate() - 50.) < .01, "Общий винрейт 50%% (%.1f)" % Profile.winrate())
	_check(int(Profile.hero_stats("pablo").get("matches", 0)) == 2, "Статистика по герою копится")
	_check(absf(Profile.hero_winrate("pablo") - 50.) < .01, "Винрейт героя 50%%")
	_check(Profile.hero_ids_played().size() == 3, "Сыгранных героев: 3")
	_check(int(Profile.hero_stats("unplayed_hero").get("matches", 0)) == 0,
		"Несыгранный герой — нули, без ошибок")

	# Возвращаем профиль пользователя как было.
	Profile.nickname = saved_name
	Profile.matches = saved_matches
	Profile.wins = saved_wins
	Profile.losses = saved_losses
	Profile.draws = saved_draws
	Profile.heroes = saved_heroes
	Profile.persist = true
	_check(Profile.matches == saved_matches, "Профиль восстановлен после теста")
	_check(FileAccess.get_modified_time("user://profile.cfg") == file_before,
		"Тест не изменил файл профиля на диске")

# ---------------------------------------------------------------------------
# 6. Сцены и порядок экранов
# ---------------------------------------------------------------------------
func _test_scenes() -> void:
	for path in ["res://scenes/profile.tscn", "res://scenes/multiplayer_lobby.tscn",
			"res://scenes/hero_select.tscn", "res://scenes/main_menu.tscn"]:
		_check(ResourceLoader.exists(path), "Сцена есть: %s" % path)
	var menu := FileAccess.get_file_as_string("res://scripts/main_menu.gd")
	var hero_select := FileAccess.get_file_as_string("res://scripts/hero_select.gd")
	_check(menu.contains("hero_select.tscn") and not menu.contains("multiplayer_lobby.tscn"),
		"Мультиплеер идёт сначала в выбор героя")
	_check(hero_select.contains("multiplayer_lobby.tscn"),
		"Из выбора героя сетевой режим ведёт в лобби")
	var lobby := FileAccess.get_file_as_string("res://scripts/network/multiplayer_lobby.gd")
	_check(not lobby.contains("_populate_heroes") and lobby.contains("start_match"),
		"В лобби нет выбора героя, есть старт хостом")
	_check(NetworkManager.has_method("set_ready") and NetworkManager.has_method("can_start")
		and NetworkManager.has_method("start_match"), "Сетевой слой умеет готовность и старт")
	_check(NetworkManager.has_method("nickname_for"), "Сетевой слой отдаёт ники игроков")

# ---------------------------------------------------------------------------
# 7. Экраны действительно собираются (профиль, лобби, меню)
# ---------------------------------------------------------------------------
func _test_screens_build() -> void:
	for path in ["res://scenes/profile.tscn", "res://scenes/multiplayer_lobby.tscn",
			"res://scenes/main_menu.tscn"]:
		var packed: PackedScene = load(path)
		if packed == null:
			_check(false, "Сцена не загрузилась: %s" % path)
			continue
		var screen := packed.instantiate()
		add_child(screen)
		_check(screen.is_inside_tree(), "Экран собирается без ошибок: %s" % path)
		if path.ends_with("profile.tscn"):
			_check(screen.get("summary_label") != null and screen.get("nickname_input") != null,
				"Экран профиля строит ник и сводку")
		if path.ends_with("multiplayer_lobby.tscn"):
			_check(screen.get("host_row") != null and screen.get("start_button") != null,
				"Лобби строит список игроков и кнопку старта")
			_check(screen.get("start_button").disabled, "«Начать игру» недоступна без второго игрока")
		if path.ends_with("main_menu.tscn"):
			_check(screen.get("profile_badge") != null, "В меню есть бейдж игрока")
		screen.queue_free()
