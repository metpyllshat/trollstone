class_name CardHoverPreview
extends Control

const PREVIEW_SCALE := .74
const DISPLAY_SIZE := CardPreview.BASE_SIZE * PREVIEW_SCALE
var _preview: CardPreview
var _timer: Timer
var _pending: CardInstance
var _point: Vector2

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 1400
	_preview = CardPreview.new()
	_preview.scale = Vector2.ONE * PREVIEW_SCALE
	_preview.visible = false
	add_child(_preview)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = .20
	_timer.timeout.connect(_show_now)
	add_child(_timer)

func show_card(card: CardInstance, point: Vector2) -> void:
	hide_preview()
	_pending = card
	_point = point
	_timer.start()

func hide_preview() -> void:
	_timer.stop()
	_pending = null
	_preview.visible = false

func _show_now() -> void:
	if not _pending: return
	_preview.set_card(BattleArt.describe(_pending))
	var pos := _point - Vector2(-42, DISPLAY_SIZE.y*.5)
	if _point.x > 960: pos.x = _point.x - DISPLAY_SIZE.x - 42
	pos.y = clampf(pos.y, 12, 1070 - DISPLAY_SIZE.y)
	if _pending.zone == CardInstance.Zone.HAND:
		pos = Vector2(38, 204)
	_preview.position = pos
	_preview.visible = true
	_preview.modulate.a = 0.
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_preview, "modulate:a", 1., .12)
	tw.tween_property(_preview, "position:y", pos.y, .15).from(pos.y+18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _process(_delta: float) -> void:
	if _preview.visible:
		_preview.set_tilt(((get_local_mouse_position()-_point)/100.).limit_length(1.))
