# Визуальные события существуют в координатах стола. RNG эффектов не влияет на матч.
class_name BattleAnimator
extends Control

const BLAST := preload("res://shaders/impact.gdshader")
const SCHOOL := {"Гниль": Color("b7f531"), "Тильт": Color("58baff"), "Наезд": Color("ff7332"),
	"Панч": Color("ffe060"), "Dark Triad": Color("d046ff"), "Light Triad": Color("91ffd7")}
const TEAL := Color("6cffe3")
const GOLD := Color("ffcf51")
const FROST := Color("80e5ff")
const LILAC := Color("dd72ff")
var _timer := 0.
var _bursts: Array[Dictionary] = []
var _flights: Array[Dictionary] = []
var _random := RandomNumberGenerator.new()
var _next_hit := {}
var last_impact := 0.
var _glow: Texture2D

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920,1080)
	z_index = 850
	_glow = BattleArt.ui("glow")
	_random.randomize()

func after(delay: float, callback: Callable) -> void:
	if delay <= 0.: callback.call()
	else:
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(callback)

func burst(point: Vector2, color: Color, radius := 94., amount := 16, delay := 0.) -> void:
	if delay > 0.:
		after(delay, burst.bind(point,color,radius,amount,0.))
		return
	var wave := ColorRect.new()
	wave.mouse_filter = MOUSE_FILTER_IGNORE
	wave.size = Vector2.ONE * radius * 2.
	wave.position = point - wave.size*.5
	var mat := ShaderMaterial.new()
	mat.shader = BLAST
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("age", 0.)
	mat.set_shader_parameter("rays", float(_random.randi_range(5,13)))
	wave.material = mat
	add_child(wave)
	var tw := wave.create_tween()
	tw.tween_property(mat, "shader_parameter/age", 1., .49)
	tw.tween_callback(wave.queue_free)
	for i in range(amount):
		var velocity := Vector2.RIGHT.rotated(_random.randf_range(0,TAU)) * radius * _random.randf_range(1.5,4.)
		_bursts.append({"origin": point, "color": color.lerp(Color.WHITE,_random.randf_range(.0,.52)),
			"velocity": velocity, "start": _timer, "life": _random.randf_range(.32,.78), "width": _random.randf_range(1.6,4.7)})

func bolt(a: Vector2, b: Vector2, color: Color, delay := 0., lightning := false) -> void:
	var path := PackedVector2Array([a])
	var tangent := (b-a).normalized().orthogonal()
	var bend := _random.randf_range(-68.,68.)
	for i in range(1,20):
		var t := float(i) * .05
		var lateral := _random.randf_range(-23.,23.) if lightning else sin(t*PI)*bend
		path.append(a.lerp(b,t) + tangent*lateral)
	path.append(b)
	_flights.append({"path": path, "color": color, "start": _timer+delay, "lightning": lightning})

func begin_action() -> void:
	_next_hit.clear()
	last_impact = 0.

func impact(point: Vector2, amount: int, healing: bool, delay: float) -> float:
	# Синхронизируем полёт, вспышку и число даже у поздних заклинаний серии.
	var wait := maxf(delay, _next_hit.get(point, 0.))
	_next_hit[point] = wait + .16
	last_impact = maxf(last_impact, wait)
	var color := TEAL if healing else (Color("ffc64a") if amount == 0 else Color("ff6234"))
	burst(point, color, 63. + minf(amount*7., 60.), 12, wait)
	var value := ("+" if healing else "−") + str(amount) if amount > 0 else "Блок"
	after(wait, _number.bind(value, point, Color("abffb0") if healing else Color("fff1bf"), 47 if amount > 0 else 31))
	return wait

func _number(value: String, pos: Vector2, color: Color, fs: int) -> void:
	FloatingText.spawn(self, value, pos, color, fs)

func attack_lunge(node: Control, point: Vector2) -> void:
	if node == null: return
	if node.has_meta("lunge"):
		var old: Tween = node.get_meta("lunge")
		if old.is_valid(): old.kill()
		node.position = node.get_meta("attack_origin")
	var origin := node.position
	var start := node.global_position + node.size*.5 - global_position
	var diff := point - start
	var step := diff.limit_length(maxf(28.,diff.length()-65.))
	node.z_index = 500
	node.set_meta("attack_origin", origin)
	var tw := node.create_tween()
	node.set_meta("lunge", tw)
	tw.tween_property(node, "position", origin - diff.normalized()*19., .095)
	tw.parallel().tween_property(node, "scale", Vector2.ONE*1.14, .095)
	tw.tween_property(node, "position", origin+step, .112).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(node, "scale", Vector2.ONE*.94, .112)
	tw.tween_property(node, "position", origin, .24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "scale", Vector2.ONE, .21)
	tw.tween_callback(func():
		node.z_index = 0
		node.remove_meta("lunge")
		node.remove_meta("attack_origin")
	)
	bolt(start, point, GOLD, .04)
	burst(point, GOLD, 112., 24, .19)

func death(node: Control, pos: Vector2, delay: float) -> void:
	delay = maxf(delay, _next_hit.get(pos, 0.))
	burst(pos, Color("f1964b"), 108., 25, delay)
	if not node: return
	node.mouse_filter = MOUSE_FILTER_IGNORE
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate", Color(1.95,1.32,.82), .07)
	tw.tween_property(node, "rotation", _random.randf_range(-.5,.5), .25)
	tw.parallel().tween_property(node, "scale", Vector2.ONE*.21, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(node, "modulate:a", 0., .25)
	tw.tween_callback(node.queue_free)

func play(card: CardInstance, start: Vector2, dest: Vector2, hidden: bool) -> void:
	var ghost: Control
	if hidden:
		ghost = BattleArt.picture(self, BattleArt.ui("card_back"), Rect2(0,0,146,208))
	else:
		ghost = CardPreview.new()
		add_child(ghost)
		ghost.set_card(BattleArt.describe(card))
	var zoom := 1. if hidden else .30
	ghost.pivot_offset = ghost.size*.5
	ghost.scale = Vector2.ONE * zoom
	ghost.position = start - ghost.pivot_offset
	ghost.rotation = -.18
	var tw := ghost.create_tween().set_parallel(true)
	tw.tween_property(ghost, "position", dest - ghost.pivot_offset, .33).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "scale", Vector2.ONE * zoom * 1.37, .15)
	tw.tween_property(ghost, "rotation", .08, .30)
	tw.tween_property(ghost, "modulate:a", 0., .18).set_delay(.15)
	tw.tween_property(ghost, "scale", Vector2.ONE * .03, .20).set_delay(.15)
	tw.chain().tween_callback(ghost.queue_free)

func _process(delta: float) -> void:
	_timer += delta
	if _flights.is_empty() and _bursts.is_empty(): return
	for i in range(_flights.size()-1,-1,-1):
		if _timer - _flights[i].start > .38: _flights.remove_at(i)
	for i in range(_bursts.size()-1,-1,-1):
		if _timer - _bursts[i].start >= _bursts[i].life: _bursts.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for v in _bursts:
		var age: float = _timer - v.start
		var k: float = 1.-age/v.life
		var p: Vector2 = v.origin + v.velocity*(1.-exp(-age*3.))*.34 + Vector2.DOWN * age * age * 192.
		var trail: Vector2 = v.velocity*.038*k + Vector2.DOWN * 11.*age
		draw_line(p,p-trail,Color(v.color,k),maxf(.7,v.width*k),true)
		if _glow: draw_texture_rect(_glow, Rect2(p-Vector2.ONE*11.,Vector2.ONE*22.), false,Color(v.color,.61*k))
	for flight in _flights:
		var t: float = (_timer - flight.start)/.22
		if t < 0: continue
		var alpha := clampf(2.5-t*1.5,0.,1.)
		var path: PackedVector2Array = flight.path
		var end := mini(20,ceili(t*20.))
		if end < 1: continue
		var start := 0 if flight.lightning else maxi(0,int((t-.49)*20))
		if start >= end: continue
		var segment := path.slice(start,end+1)
		for w in [22.,10.,4.]:
			draw_polyline(segment,Color(flight.color,alpha*3./w),w,true)
		draw_polyline(segment,Color(Color.WHITE,alpha),2.,true)
		if _glow: draw_texture_rect(_glow, Rect2(path[end]-Vector2.ONE*47.,Vector2.ONE*94.),false,Color(flight.color,alpha))
