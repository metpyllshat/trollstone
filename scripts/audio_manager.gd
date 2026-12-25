# =============================================================================
# audio_manager.gd — Autoload "AudioManager"
# Музыка меню/боя, SFX, клики по кнопкам и уникальные заглушки карт.
# Все файлы лежат в assets/audio и генерируются tools/generate_audio.py.
# =============================================================================
extends Node

const MUSIC := {
	"menu": "res://assets/audio/music/menu.ogg",
	"battle": "res://assets/audio/music/battle.ogg",
}
const SFX_DIR := "res://assets/audio/sfx/"
const CARDS_DIR := "res://assets/audio/cards/"
const SFX_NAMES := ["summon", "legendary", "death", "attack", "damage", "heal",
	"burn", "click", "end_turn"]
const POOL_SIZE := 10

var context := ""
var muted := false
var _music: AudioStreamPlayer
var _music_tween: Tween
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
## В headless-прогонах (автотесты) ничего не грузим и не играем: без звуковой
## карты воспроизведение оставляет занятые ресурсы и ругается на выходе.
var _headless := DisplayServer.get_name() == "headless"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_pool.append(player)
	muted = Settings.muted
	_apply_mute()
	# Любая кнопка в любой сцене щёлкает сама — не нужно обвязывать вручную.
	get_tree().node_added.connect(_on_node_added)

## Останавливаем всё при выходе, иначе движок ругается на занятые ресурсы.
func _exit_tree() -> void:
	if _music != null:
		_music.stop()
		_music.stream = null
	for player in _pool:
		player.stop()
		player.stream = null
	_streams.clear()

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(func(): play_sfx("click", -6.))

## Быстрое заглушение с клавиатуры: M. LineEdit перехватывает ввод раньше,
## поэтому в полях ник/адрес буква M печатается как обычно.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M and not event.ctrl_pressed and not event.alt_pressed:
			Settings.set_muted(not Settings.muted)
			set_muted(Settings.muted)
			get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# МУЗЫКА
# ---------------------------------------------------------------------------
## Переключает фоновую тему: "menu" или "battle". Повторный вызов не перезапускает трек.
func set_context(next_context: String) -> void:
	if _headless:
		context = next_context if MUSIC.has(next_context) else context
		return
	if next_context == context and _music.playing:
		return
	var path: String = MUSIC.get(next_context, "")
	if path.is_empty():
		return
	var stream := _stream(path)
	if stream == null:
		push_warning("[Audio] Нет файла музыки: %s" % path)
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	context = next_context
	_music.stream = stream
	_music.volume_db = -18.
	_music.play()
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", 0., 1.1)

func stop_music() -> void:
	context = ""
	_music.stop()

# ---------------------------------------------------------------------------
# ЗВУКИ
# ---------------------------------------------------------------------------
func play_sfx(id: String, volume_db := 0., pitch := 1.) -> void:
	if muted or _headless:
		return
	var stream := _stream(SFX_DIR + id + ".ogg")
	if stream == null:
		return
	var player := _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()

## Уникальная заглушка конкретной карты: assets/audio/cards/<id>.ogg
func play_card(card_id: StringName, volume_db := -7.) -> void:
	if _headless:
		return
	var path := CARDS_DIR + String(card_id) + ".ogg"
	if not ResourceLoader.exists(path):
		return
	play_sfx_file(path, volume_db)

func play_sfx_file(path: String, volume_db := 0., pitch := 1.) -> void:
	if _headless:
		return
	if muted:
		return
	var stream := _stream(path)
	if stream == null:
		return
	var player := _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()

## Для автотестов: сколько звуков реально нашлось на диске.
func missing_assets() -> Array[String]:
	var missing: Array[String] = []
	for key in MUSIC:
		if not ResourceLoader.exists(MUSIC[key]):
			missing.append(String(MUSIC[key]))
	for id in SFX_NAMES:
		if not ResourceLoader.exists(SFX_DIR + id + ".ogg"):
			missing.append(SFX_DIR + id + ".ogg")
	return missing

func card_stub_path(card_id: StringName) -> String:
	return CARDS_DIR + String(card_id) + ".ogg"

# ---------------------------------------------------------------------------
# ЗАГЛУШЕНИЕ
# ---------------------------------------------------------------------------
func set_muted(value: bool) -> void:
	muted = value
	Settings.muted = value
	_apply_mute()
	if not muted and context == "":
		set_context("menu")

func toggle_muted() -> void:
	set_muted(not muted)

func _apply_mute() -> void:
	for bus_name in ["Music", "SFX"]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx != -1:
			AudioServer.set_bus_mute(idx, muted)

func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	if not ResourceLoader.exists(path):
		_streams[path] = null
		return null
	var stream := load(path) as AudioStream
	_streams[path] = stream
	return stream
