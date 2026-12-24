class_name HeroPowerNode
extends Control

signal power_clicked(hero: HeroInstance)
signal power_drag_started(hero: HeroInstance)
signal power_drag_moved(hero: HeroInstance, point: Vector2)
signal power_drag_ended(hero: HeroInstance, point: Vector2)

var owner_player: PlayerState
var _active := false
var _press: Vector2
var _drag := false
var _symbol: TextureRect
var _glow: TextureRect
var _cost: Label
var _used: Label

func _ready() -> void:
	pivot_offset = size * .5
	_glow = BattleArt.glow(self, Rect2(-41,-41,170,170), Color("cdff49"))
	_symbol = BattleArt.picture(self, null, Rect2(Vector2.ZERO, size))
	_cost = BattleArt.badge(self, "mana", Rect2(43,49,55,55), 25)
	_used = BattleArt.label(self, "×", Rect2(0,0,87,86), 43, Color("ebcd8f"))
	mouse_entered.connect(func(): create_tween().tween_property(self, "scale", Vector2.ONE*1.085, .12))
	mouse_exited.connect(func(): create_tween().tween_property(self, "scale", Vector2.ONE, .12))

func bind(p: PlayerState, active: bool, local: bool) -> void:
	owner_player = p
	_active = active and local
	var h := p.hero
	var power := h.hero_power_data
	visible = power != null
	if not visible: return
	var mat := BattleArt.paint(_symbol, BattleArt.art(power.id, power.icon_path, true), 1)
	_cost.text = str(power.cost)
	_used.visible = h.hero_power_used_this_turn
	var ready_now := active and not _used.visible and p.can_pay(power.cost)
	_glow.visible = ready_now
	mat.set_shader_parameter("rim", Color("c0ff6b") if ready_now else Color.TRANSPARENT)
	mat.set_shader_parameter("grey", .92 if _used.visible else 0.)
	_symbol.modulate = Color("7f7779") if _used.visible else Color.WHITE
	tooltip_text = "%s\n%s" % [power.power_name, power.description]

func _gui_input(event: InputEvent) -> void:
	if not _active: return
	var hero := owner_player.hero
	if not event is InputEventMouse: return
	var point: Vector2 = get_global_transform() * event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = point
			_drag = false
		elif _drag:
			_drag = false
			power_drag_ended.emit(hero, point)
		else: power_clicked.emit(hero)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if not hero.hero_power_data.requires_target or hero.hero_power_used_this_turn or owner_player.blind: return
		if not _drag and _press.distance_to(point) > 7.:
			_drag = true
			power_drag_started.emit(hero)
		if _drag: power_drag_moved.emit(hero, point)
