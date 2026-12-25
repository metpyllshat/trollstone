# =============================================================================
# settings_manager.gd — Autoload "Settings"
# =============================================================================
extends Node

const SETTINGS_PATH := "user://settings.cfg"

const BUS_MASTER := "Master"
const BUS_MUSIC  := "Music"
const BUS_SFX    := "SFX"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

var master_volume: float = 1.0
var music_volume:  float = 0.8
var sfx_volume:    float = 0.8
var resolution_index: int = -1   # FIX: -1 = "ещё не определено, выберем автоматически"
var fullscreen: bool = false
## Полное заглушение всего звука (кнопка в настройках).
var muted: bool = false

signal settings_changed

func _ready() -> void:
	_ensure_audio_buses()
	load_settings()
	# FIX: Если индекс не был загружен из файла (первый запуск) — подбираем
	if resolution_index < 0 or resolution_index >= RESOLUTIONS.size():
		resolution_index = _detect_best_resolution_index()
		print("[Settings] Авто-разрешение: %s" % get_resolution_string(resolution_index))
	apply_all()

# ---------------------------------------------------------------------------
# FIX: Определяем лучшее разрешение по размеру экрана
# Берём самое большое, которое влезает с запасом (90% экрана),
# чтобы оставить место для панели задач и рамки окна.
# ---------------------------------------------------------------------------
func _detect_best_resolution_index() -> int:
	var screen_size := DisplayServer.screen_get_size()
	# Запас 10% — панель задач, рамки окна, масштабирование ОС
	var usable := Vector2i(
		int(screen_size.x * 0.9),
		int(screen_size.y * 0.85)  # снизу панель задач обычно ~60px
	)

	var best := 0  # fallback — самое маленькое (1280x720)
	for i in range(RESOLUTIONS.size()):
		var res := RESOLUTIONS[i]
		if res.x <= usable.x and res.y <= usable.y:
			best = i
		else:
			break  # массив отсортирован по возрастанию, дальше будет только больше

	return best

# ---------------------------------------------------------------------------
# ПРИМЕНЕНИЕ
# ---------------------------------------------------------------------------
func apply_all() -> void:
	_apply_volume(BUS_MASTER, master_volume)
	_apply_volume(BUS_MUSIC,  music_volume)
	_apply_volume(BUS_SFX,    sfx_volume)
	_apply_mute()
	_apply_resolution()
	settings_changed.emit()

func _apply_mute() -> void:
	for bus_name in [BUS_MASTER, BUS_MUSIC, BUS_SFX]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx != -1:
			AudioServer.set_bus_mute(idx, muted)

func set_muted(value: bool) -> void:
	muted = value
	_apply_mute()
	save_settings()

func toggle_muted() -> void:
	set_muted(not muted)

func _apply_volume(bus_name: String, value: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if value <= 0.001:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(value))

func _apply_resolution() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		return

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var res := get_resolution()

	# FIX: Safety clamp — никогда не делаем окно больше экрана
	var screen_size := DisplayServer.screen_get_size()
	res.x = mini(res.x, screen_size.x - 20)
	res.y = mini(res.y, screen_size.y - 80)  # 80px запас под панель задач

	DisplayServer.window_set_size(res)

	# Центрируем
	var pos := (screen_size - res) / 2
	pos.x = maxi(pos.x, 0)
	pos.y = maxi(pos.y, 0)
	DisplayServer.window_set_position(pos)

func get_resolution() -> Vector2i:
	if resolution_index >= 0 and resolution_index < RESOLUTIONS.size():
		return RESOLUTIONS[resolution_index]
	return RESOLUTIONS[0]  # FIX: fallback на минимальное, а не на 1080p

func get_resolution_string(idx: int) -> String:
	if idx >= 0 and idx < RESOLUTIONS.size():
		var r := RESOLUTIONS[idx]
		return "%d × %d" % [r.x, r.y]
	return "???"

# ---------------------------------------------------------------------------
# СОХРАНЕНИЕ / ЗАГРУЗКА
# ---------------------------------------------------------------------------
func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume",   master_volume)
	config.set_value("audio", "music_volume",    music_volume)
	config.set_value("audio", "sfx_volume",      sfx_volume)
	config.set_value("video", "resolution_index", resolution_index)
	config.set_value("video", "fullscreen",       fullscreen)
	config.set_value("audio", "muted",            muted)
	var err := config.save(SETTINGS_PATH)
	if err != OK:
		push_warning("[Settings] Не удалось сохранить: %d" % err)
	else:
		print("[Settings] Сохранено.")

func load_settings() -> void:
	var config := ConfigFile.new()
	var err := config.load(SETTINGS_PATH)
	if err != OK:
		print("[Settings] Файл не найден, первый запуск.")
		return
	master_volume    = config.get_value("audio", "master_volume",   master_volume)
	music_volume     = config.get_value("audio", "music_volume",    music_volume)
	sfx_volume       = config.get_value("audio", "sfx_volume",      sfx_volume)
	resolution_index = config.get_value("video", "resolution_index", resolution_index)
	fullscreen       = config.get_value("video", "fullscreen",       fullscreen)
	muted            = config.get_value("audio", "muted",            muted)
	print("[Settings] Загружено.")

# ---------------------------------------------------------------------------
# ГАРАНТИЯ ШИН
# ---------------------------------------------------------------------------
func _ensure_audio_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)
			print("[Settings] Создана шина: %s" % bus_name)
