class_name BattleTable
extends Control

const BOARD := "res://assets/ui/backgrounds/trollstone_board.png"
const BOARD_SHADER := preload("res://shaders/board.gdshader")
var _surface: ShaderMaterial
var _pointer := Vector2.ZERO
var _table: TextureRect
var _time := 0.
var _sparks := []
var _industrial := false
var _flash: Tween
var _city: TextureRect
var _title: Label

func _ready() -> void:
	var backdrop := BattleArt.texture(BOARD)
	if backdrop:
		_table = BattleArt.picture(self, backdrop, Rect2(Vector2.ZERO, size))
		_table.show_behind_parent = true
		var relief := BattleArt.ui("relief")
		if relief:
			_surface = ShaderMaterial.new()
			_surface.shader = BOARD_SHADER
			_surface.set_shader_parameter("relief", relief)
			_surface.set_shader_parameter("flash", 0.)
			_surface.set_shader_parameter("industrial", 0.)
			_table.material = _surface
	_city = BattleArt.picture(self, BattleArt.art("bog_borovichi"), Rect2(394,305,1110,481))
	_city.mouse_filter = MOUSE_FILTER_IGNORE
	_city.visible = false
	var terrain := ShaderMaterial.new()
	terrain.shader = preload("res://shaders/terrain.gdshader")
	_city.material = terrain
	_title = BattleArt.label(self, "Б О Р О В И Ч И", Rect2(417,320,310,37), 22, Color("f3c990"))
	_title.visible = false
	var rand := RandomNumberGenerator.new()
	rand.seed = 1351
	for i in range(68):
		_sparks.append(Vector4(rand.randf(),rand.randf(),rand.randf(),rand.randf()))

func set_terrain(value: StringName) -> void:
	var enabled := value == &"borovichi"
	if _industrial == enabled: return
	_industrial = enabled
	_city.visible = enabled
	_title.visible = enabled
	if enabled:
		create_tween().tween_property(_city, "modulate:a", .70, .84).from(0.)
	if _surface:
		create_tween().tween_property(_surface, "shader_parameter/industrial", 1. if enabled else 0., .65)

func flash() -> void:
	if _surface:
		if _flash: _flash.kill()
		_flash = create_tween()
		_flash.tween_property(_surface, "shader_parameter/flash", .38, .065)
		_flash.tween_property(_surface, "shader_parameter/flash", 0., .44)

func _process(delta: float) -> void:
	var aim := ((get_local_mouse_position()/size - Vector2(.5,.5))*2.).limit_length(1.1)
	_pointer = _pointer.lerp(aim, 1.-exp(-delta*6.))
	if _surface: _surface.set_shader_parameter("pointer", _pointer)
	_time += delta
	queue_redraw()

func _draw() -> void:
	if _table == null:
		draw_rect(Rect2(290,68,1350,952), Color("49332b"))
		for y in [454,626]:
			for i in range(7):
				draw_rect(Rect2(493+i*132,y-67,110,134),Color("ba9560"),false,2.)
	var glow := BattleArt.ui("glow")
	for i in range(_sparks.size()):
		var r: Vector4 = _sparks[i]
		var fire := i < 32
		var t := fmod(_time*(.23+.37*r.y)+r.x,1.)
		var origin := Vector2(399,208) if fire else (Vector2(1399,311) if i%2 else Vector2(1481,777))
		var pos := origin + Vector2((r.z-.5)*124 + sin(t*4.+r.w*9.)*16., -t*(154.+r.y*71.))
		pos += _pointer * (8. + r.w*16.)
		var color := Color("ff9031") if fire else Color("aaff3b")
		color.a = sin(t*PI)*(.35+.65*r.w)
		var radius := 1. + r.w*(1.5 if fire else 4.2)
		if glow: draw_texture_rect(glow, Rect2(pos-Vector2.ONE*radius*5.,Vector2.ONE*radius*10.),false,Color(color,color.a*.56))
		if fire:
			draw_line(pos,pos + Vector2(-1.,3.+r.z*5.),color,radius,true)
		else:
			draw_arc(pos,radius,0,TAU,14,color,1.2,true)
			draw_circle(pos-Vector2(.36,.32)*radius,radius*.32,Color(Color.WHITE,color.a),true,-1.,true)
