class_name MinionNode
extends Control

signal minion_clicked(minion: MinionInstance)
signal minion_hovered(minion: MinionInstance, point: Vector2)
signal minion_unhovered(minion: MinionInstance)
signal attack_drag_started(minion: MinionInstance)
signal attack_drag_moved(minion: MinionInstance, point: Vector2)
signal attack_drag_ended(minion: MinionInstance, point: Vector2)

const MINION_SIZE := Vector2(116,139)
var minion: MinionInstance
var can_be_attacker := false
var marked := false
var _press: Vector2
var _dragging := false
var _art: TextureRect
var _frame: TextureRect
var _atk: Label
var _hp: Label
var _aura: TextureRect
var _shield: TextureRect
var _poison: TextureRect
var _tag: Label
var _surface: ShaderMaterial
var _slide: Tween
var home: Vector2

func _ready() -> void:
	size = MINION_SIZE
	pivot_offset = size*.5
	mouse_filter = MOUSE_FILTER_STOP
	var shade := BattleArt.picture(self, BattleArt.ui("minion"), Rect2(4,10,117,139))
	shade.modulate = Color(0,0,0,.68)
	BattleArt.glow(self, Rect2(-40,-18,201,222), Color(0,0,0,.9))
	_aura = BattleArt.glow(self, Rect2(-53,-45,222,239), Color.TRANSPARENT)
	_art = BattleArt.picture(self, null, Rect2(12,10,92,114))
	_frame = BattleArt.picture(self, null, Rect2(Vector2.ZERO, size))
	_shield = BattleArt.glow(self, Rect2(-44,-27,201,194), Color(1.,.78,.07,.35))
	_poison = BattleArt.picture(self, BattleArt.ui("poison"), Rect2(41,105,34,37))
	_tag = BattleArt.label(self, "", Rect2(15,3,86,25), 18, Color("ffe993"))
	_atk = BattleArt.badge(self, "attack", Rect2(-5,90,54,54), 27)
	_hp = BattleArt.badge(self, "health", Rect2(71,87,49,60), 27)
	mouse_entered.connect(func():
		if _dragging: return
		minion_hovered.emit(minion, get_global_mouse_position())
		create_tween().tween_property(self, "scale", Vector2.ONE*1.055, .1)
	)
	mouse_exited.connect(func():
		minion_unhovered.emit(minion)
		if _surface: _surface.set_shader_parameter("tilt", Vector2.ZERO)
		create_tween().tween_property(self, "scale", Vector2.ONE, .1)
	)

func bind(m: MinionInstance) -> void:
	minion = m
	_surface = BattleArt.paint(_art, BattleArt.art(m.data.id, m.data.portrait_path), 3)
	_surface.set_shader_parameter("frost", float(m.is_frozen))
	_surface.set_shader_parameter("stealth", float(m.has_stealth))
	_surface.set_shader_parameter("grey", .65 if m.silenced else 0.)
	_surface.set_shader_parameter("shine", .85 if m.has_divine_shield else .1)
	_frame.texture = BattleArt.ui("guard" if m.has_taunt else "minion")
	_atk.text = str(m.attack)
	_hp.text = str(m.current_health)
	_atk.add_theme_color_override("font_color", Color("cbff66") if m.attack > m.data.base_attack else Color.WHITE)
	_hp.add_theme_color_override("font_color", Color("ff7458") if m.current_health < m.max_health else (Color("d3ff6e") if m.max_health > m.data.base_health else Color.WHITE))
	_poison.visible = m.has_poisonous
	_shield.visible = m.has_divine_shield
	_tag.text = ""
	if m.has_windfury: _tag.text = "×%d" % maxi(0, 2 - m.attacks_this_turn)
	if m.has_stealth: _tag.text = "Тень"
	if m.summoning_sickness: _tag.text = "Zz"
	if m.silenced: _tag.text = "Тишь"
	if not m.periodic_damage.is_empty(): _tag.text = "Гниль"
	if m.has_taunt: _tag.text = "Страж"
	if m.is_frozen: _tag.text = "Лёд"
	_update_marks()

func move_to(point: Vector2, initial: bool) -> void:
	if not initial and home == point: return
	home = point
	if _slide: _slide.kill()
	_slide = create_tween().set_parallel(true)
	if initial:
		position = home
		_slide.tween_property(self, "scale", Vector2.ONE, .36).from(Vector2.ONE*.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_slide.tween_property(self, "modulate:a", 1., .18).from(0.)
	else:
		_slide.tween_property(self, "position", point, .23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func mark_can_attack(value: bool) -> void:
	can_be_attacker = value
	_update_marks()

func mark_valid_target(value: bool) -> void:
	marked = value
	_update_marks()

func _update_marks() -> void:
	var color := Color.TRANSPARENT
	if can_be_attacker: color = Color("b0ff3b")
	if minion.has_divine_shield: color = Color("ffe93a")
	if marked: color = Color("ff6b42")
	_aura.modulate = color
	_surface.set_shader_parameter("rim", color)
	queue_redraw()

func _draw() -> void:
	if minion and minion.has_divine_shield:
		draw_arc(size*.5, 68, 0, TAU, 72, Color("ffd3448c"), 8, true)
		draw_arc(size*.5, 68, 0, TAU, 72, Color("fffca3"), 2, true)
		draw_arc(size*.5, 63, 3.7, 4.55, 16, Color.WHITE, 3, true)

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse: return
	var point: Vector2 = get_global_transform() * event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: _press = point
		elif _dragging:
			_dragging = false
			attack_drag_ended.emit(minion, point)
		else: minion_clicked.emit(minion)
	elif event is InputEventMouseMotion:
		_surface.set_shader_parameter("tilt", (event.position/size - Vector2(.5,.5))*2.)
		if not can_be_attacker or (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0: return
		if not _dragging and point.distance_to(_press) > 7:
			_dragging = true
			minion_unhovered.emit(minion)
			attack_drag_started.emit(minion)
		if _dragging: attack_drag_moved.emit(minion, point)
