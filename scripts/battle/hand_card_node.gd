class_name HandCardNode
extends Control

signal card_clicked(card: CardInstance)
signal card_hovered(card: CardInstance, point: Vector2)
signal card_unhovered(card: CardInstance)
signal drag_started(card: CardInstance)
signal drag_moved(card: CardInstance, point: Vector2)
signal drag_ended(card: CardInstance, point: Vector2)

const CARD_SIZE := Vector2(142,201)
var card: CardInstance
var face_down := false
var playable := false
var selected := false
var dragging := false
var aiming := false
var _hovered := false
var _press: Vector2
var _home: Vector2
var _angle := 0.
var _order := 0
var _tween: Tween
var _glow: TextureRect
var _preview: CardPreview
var _cost := -1
var _expired := false
var _temporary: Label

func _ready() -> void:
	size = CARD_SIZE
	pivot_offset = size * .5
	mouse_filter = MOUSE_FILTER_STOP
	mouse_entered.connect(_enter)
	mouse_exited.connect(_leave)

func bind(instance: CardInstance, hidden := false) -> void:
	card = instance
	face_down = hidden
	if hidden:
		mouse_filter = MOUSE_FILTER_IGNORE
		BattleArt.picture(self, BattleArt.ui("card_back"), Rect2(Vector2.ZERO, size))
		return
	_glow = BattleArt.glow(self, Rect2(-55,-51,252,312), Color("a4ff39"))
	_preview = CardPreview.new()
	_preview.scale = Vector2.ONE * .30
	_preview.position = Vector2(-13,-10)
	add_child(_preview)
	_temporary = BattleArt.label(self, "На ход", Rect2(29,-18,95,30), 18, Color("ffb457"))
	refresh()

func refresh() -> void:
	if face_down: return
	if _cost != card.current_cost or _expired != card.expires_at_end:
		_preview.set_card(BattleArt.describe(card))
		_cost = card.current_cost
		_expired = card.expires_at_end
		_temporary.visible = _expired

func arrange(home: Vector2, angle: float, order: int, initial: bool) -> void:
	_home = home
	_angle = angle
	_order = order
	if initial:
		position = home + Vector2(90, -80 if face_down else 98)
		rotation = angle+.28
		modulate.a = 0.
		create_tween().tween_property(self, "modulate:a", 1., .16)
	if not dragging: _pose()

func set_playable(value: bool) -> void:
	if face_down: return
	playable = value
	_update_glow()

func set_selected(value: bool) -> void:
	if face_down or value == selected: return
	selected = value
	_update_glow()
	if not dragging: _pose()

func _update_glow() -> void:
	_glow.visible = playable or selected or _hovered
	_glow.modulate = Color("ffcf47") if selected else (Color("f2dfac") if _hovered else Color("adff54"))
	_preview.modulate = Color.WHITE if playable or selected or _hovered else Color(.82,.81,.84)

func _pose() -> void:
	if _tween: _tween.kill()
	var up := selected or _hovered
	var lift := -45. if up else 0.
	z_index = 40 if up else _order
	var zoom := .58 if face_down else (1.07 if up else 1.)
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", 0. if up else _angle, .16)
	_tween.tween_property(self, "position", _home + Vector2(0,lift), .16)
	_tween.tween_property(self, "scale", Vector2.ONE * zoom, .16)

func _enter() -> void:
	if face_down or dragging: return
	_hovered = true
	_update_glow()
	_pose()
	card_hovered.emit(card, get_global_mouse_position())

func _has_point(point: Vector2) -> bool:
	# Подъём карты не должен убирать из-под курсора её нижний край.
	if Rect2(Vector2.ZERO, size).has_point(point): return true
	if face_down or dragging or not (_hovered or selected): return false
	var relative := get_transform() * point - _home - pivot_offset
	return Rect2(-pivot_offset, size).has_point(relative.rotated(-_angle))

func _leave() -> void:
	if face_down: return
	_hovered = false
	if not dragging:
		_pose()
		_preview.set_tilt(Vector2.ZERO)
		_update_glow()
	card_unhovered.emit(card)

func _gui_input(event: InputEvent) -> void:
	if face_down: return
	if not event is InputEventMouse: return
	var point: Vector2 = get_global_transform() * event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = point
		elif dragging:
			dragging = false
			aiming = false
			_hovered = false
			modulate.a = 1.
			drag_ended.emit(card, point)
			if not is_queued_for_deletion():
				_update_glow()
				_pose()
		else:
			card_clicked.emit(card)
	elif event is InputEventMouseMotion:
		_preview.set_tilt((event.position/size - Vector2(.5,.5))*2.)
		if not playable or (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0: return
		if not dragging and point.distance_to(_press) > 7.:
			dragging = true
			if _tween: _tween.kill()
			z_index = 950
			rotation = 0
			scale = Vector2.ONE
			card_unhovered.emit(card)
			drag_started.emit(card)
		if dragging:
			if not aiming:
				global_position = point-size*.5
				rotation = clampf(event.velocity.x * .00009,-.18,.18)
			else:
				modulate.a = .72
			drag_moved.emit(card, point)
