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
const EMBER := Color("ff9b3d")
const ASH := Color("8d7c6e")

# --- Снаряды ---------------------------------------------------------------
# Любой урон/лечение/баф приходит видимым снарядом. Полёт всегда 0.42–0.78 с,
# чтобы эффект не выглядел мгновенным тиком.
const SHOT_SPEED := 2300.
const SHOT_MIN := .42
const SHOT_MAX := .78
const SHOT_TRAIL := .14
const STUTTER_PHRASE := "ты с-с-слабак"

# --- Призыв ----------------------------------------------------------------
const SUMMON_RISE := .55
const SUMMON_HOLD := .45
const SUMMON_SETTLE := .45
# Карта при призыве должна быть размером с карту в руке, а не на пол-экрана.
const SUMMON_SCALE := .26
const SUMMON_SCALE_END := .30
const LEGENDARY_TOTAL := 2.70
const LEGENDARY_SLAM := 1.55
const BURN_SPOT := Vector2(1648, 872)

var _timer := 0.
var _bursts: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _random := RandomNumberGenerator.new()
var _next_hit := {}
var last_impact := 0.
var _glow: Texture2D
var _dim: ColorRect
var _dim_tween: Tween
var _font: Font

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920,1080)
	z_index = 850
	_glow = BattleArt.ui("glow")
	_font = GameData.font_belwe if GameData.font_belwe else ThemeDB.fallback_font
	# Слой затемнения фона для призывов. Лежит под собственными частицами
	# аниматора, поэтому не гасит ни карту, ни свечение.
	_dim = ColorRect.new()
	_dim.color = Color(.04,.03,.05,0.)
	_dim.size = size
	_dim.mouse_filter = MOUSE_FILTER_IGNORE
	_dim.z_index = -100
	add_child(_dim)
	_random.randomize()

func after(delay: float, callback: Callable) -> void:
	if delay <= 0.: callback.call()
	else:
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(callback)

# ============================================================================
# ЧАСТИЦЫ
# ============================================================================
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
			"velocity": velocity, "start": _timer, "life": _random.randf_range(.32,.78),
			"width": _random.randf_range(1.6,4.7), "shape": "spark", "size": 5.})

## Частицы одного типа: spark | ember | ash | leaf.
## gravity тянет вниз, lift поднимает вверх — пепел и листья летят вверх.
func particles(point: Vector2, color: Color, count: int, delay := 0., opts := {}) -> void:
	if delay > 0.:
		after(delay, particles.bind(point, color, count, 0., opts))
		return
	var shape := String(opts.get("shape", "spark"))
	var speed: float = opts.get("speed", 900.)
	var life: float = opts.get("life", .6)
	var gravity: float = opts.get("gravity", 192.)
	var lift: float = opts.get("lift", 0.)
	var width: float = opts.get("width", 3.)
	var size: float = opts.get("size", 5.)
	var sideways: float = opts.get("sideways", 1.)
	var spread: float = opts.get("spread", 0.)
	for i in range(count):
		var dir := Vector2.RIGHT.rotated(_random.randf_range(0., TAU))
		match shape:
			"ash": dir = Vector2(_random.randf_range(-.55,.55), _random.randf_range(-1.15,-.3))
			"leaf": dir = Vector2(_random.randf_range(-.85,.85), _random.randf_range(-1.,-.15))
			"ember": dir = Vector2(_random.randf_range(-.45,.45), _random.randf_range(-1.25,-.45))
		var origin := point + Vector2(_random.randf_range(-spread,spread), _random.randf_range(-spread*.6,spread*.6))
		_bursts.append({
			"origin": origin,
			"color": color.lerp(Color.WHITE, _random.randf_range(0., .32)),
			"velocity": dir.normalized() * speed * _random.randf_range(.45, 1.),
			"start": _timer, "life": life * _random.randf_range(.72, 1.25),
			"width": width * _random.randf_range(.6, 1.2),
			"gravity": gravity, "lift": lift, "shape": shape,
			"size": size * _random.randf_range(.7, 1.3),
			"spin": _random.randf_range(-5., 5.), "sideways": sideways,
			"wobble": _random.randf_range(0., TAU)
		})

func _leaf(point: Vector2, angle: float, radius: float, color: Color) -> void:
	if radius < .9: return
	var points := PackedVector2Array()
	for i in range(12):
		var a := TAU * float(i) / 12.
		points.append(point + Vector2(cos(a)*radius, sin(a)*radius*.42).rotated(angle))
	draw_colored_polygon(points, color)

## Расходящееся кольцо света — мягкое свечение вокруг цели.
func ring(point: Vector2, color: Color, radius := 110., time := .8, delay := 0.) -> void:
	if delay > 0.:
		after(delay, ring.bind(point, color, radius, time, 0.))
		return
	if _glow == null: return
	var node := BattleArt.picture(self, _glow, Rect2(point - Vector2.ONE*radius*.5, Vector2.ONE*radius))
	node.pivot_offset = node.size*.5
	node.modulate = Color(color, 0.)
	node.z_index = -20
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "modulate:a", color.a if color.a < 1. else .85, time*.3)
	tw.tween_property(node, "scale", Vector2.ONE*1.45, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(node, "modulate:a", 0., time*.45)
	tw.chain().tween_callback(node.queue_free)

# ============================================================================
# СНАРЯДЫ
# ============================================================================
# --- Наблюдаемость для автотестов (scripts/tests/battle_fx.gd) ---
func shot_count() -> int:
	return _shots.size()

func particle_count() -> int:
	return _bursts.size()

func dim_alpha() -> float:
	return _dim.color.a

func last_shot_time() -> float:
	return float(_shots[-1].dur) if not _shots.is_empty() else 0.

func flight_time(a: Vector2, b: Vector2) -> float:
	return clampf(a.distance_to(b)/SHOT_SPEED, SHOT_MIN, SHOT_MAX)

## Запускает снаряд от a к b. Возвращает момент прилёта относительно сейчас.
## opts: duration, text, size, zigzag, thin
func shoot(a: Vector2, b: Vector2, color: Color, delay := 0., opts := {}) -> float:
	var duration := float(opts.get("duration", 0.))
	if duration <= 0.: duration = flight_time(a, b)
	if delay > 0.:
		after(delay, _push_shot.bind(a, b, color, opts.duplicate(true), duration))
	else:
		_push_shot(a, b, color, opts.duplicate(true), duration)
	return delay + duration

func _push_shot(a: Vector2, b: Vector2, color: Color, opts: Dictionary, duration: float) -> void:
	_shots.append({
		"from": a, "to": b, "color": color, "start": _timer, "dur": maxf(.16, duration),
		"arc": _random.randf_range(-1., 1.) * minf(96., a.distance_to(b) * .14),
		"wobble": _random.randf_range(0., TAU),
		"thin": bool(opts.get("thin", false)),
		"text": String(opts.get("text", "")),
		"zigzag": bool(opts.get("zigzag", false)),
		"size": float(opts.get("size", 46.)),
	})

func _shot_point(shot: Dictionary, t: float) -> Vector2:
	var a: Vector2 = shot.from
	var b: Vector2 = shot.to
	var k := clampf(t, 0., 1.)
	var point := a.lerp(b, k)
	var normal := (b - a).normalized().orthogonal()
	point += normal * sin(k*PI) * float(shot.arc)
	if shot.zigzag:
		point += normal * sin(k*22. + float(shot.wobble)) * 9. * (1. - k)
	return point

func _shot_alive(shot: Dictionary) -> float:
	return clampf((_timer - float(shot.start)) / float(shot.dur), 0., 1.)

## Совместимость: старые вызовы «молнии» теперь летят настоящим снарядом.
func bolt(a: Vector2, b: Vector2, color: Color, delay := 0., lightning := false) -> float:
	return shoot(a, b, color, delay, {"zigzag": lightning, "size": 52.})

## Слоги оскорбления летят во врага по очереди: каждый — отдельный снаряд.
func stutter(from: Vector2, to: Vector2, delay := 0., phrase := STUTTER_PHRASE) -> float:
	var parts := split_syllables(phrase)
	if parts.is_empty(): parts = ["б-"]
	var arrive := delay
	for i in range(parts.size()):
		var start := delay + .11 * float(i)
		var spread := Vector2(_random.randf_range(-30.,30.), _random.randf_range(-18.,18.))
		var duration := clampf(flight_time(from, to) * _random.randf_range(.85, 1.12), SHOT_MIN*.85, SHOT_MAX)
		shoot(from + spread, to, LILAC, start, {"duration": duration, "text": String(parts[i]), "size": 40.})
		after(start + duration, burst.bind(to, LILAC, 54., 7, 0.))
		arrive = maxf(arrive, start + duration)
	return arrive

## Делит текст на слоги по гласным. Используется для «Заикания» Тимохи.
static func split_syllables(text: String) -> Array:
	var vowels := "аеёиоуыэюяАЕЁИОУЫЭЮЯ"
	var result: Array = []
	var current := ""
	for i in range(text.length()):
		var ch := text[i]
		if ch == " " or ch == "-":
			if not current.is_empty():
				result.append(current)
				current = ""
			continue
		current += ch
		if vowels.contains(ch) and current.length() >= 2:
			result.append(current)
			current = ""
	if not current.is_empty():
		if result.is_empty(): result.append(current)
		else: result[-1] = String(result[-1]) + current
	return result

# ============================================================================
# УРОН / ЛЕЧЕНИЕ
# ============================================================================
func begin_action() -> void:
	_next_hit.clear()
	last_impact = 0.

## from — точка источника: если задана, к цели летит снаряд, а вспышка и число
## появляются ровно в момент его прилёта.
func impact(point: Vector2, amount: int, healing: bool, delay: float, from := Vector2.INF) -> float:
	# Синхронизируем полёт, вспышку и число даже у поздних заклинаний серии.
	var wait := maxf(delay, _next_hit.get(point, 0.))
	var color := TEAL if healing else (Color("ffc64a") if amount == 0 else Color("ff6234"))
	if from != Vector2.INF and from.distance_to(point) > 80.:
		# Снаряд не может прилететь быстрее 0.42 с: попадание происходит
		# ровно в момент прилёта, поэтому число ждёт снаряд, а не наоборот.
		var travel := clampf(flight_time(from, point), SHOT_MIN, SHOT_MAX)
		wait = maxf(wait, travel)
		shoot(from, point, color, 0., {"duration": travel, "size": 52.})
	_next_hit[point] = wait + .16
	last_impact = maxf(last_impact, wait)
	burst(point, color, 63. + minf(amount*7., 60.), 12, wait)
	ring(point, Color(color, .55), 132., .5, wait)
	var value := ("+" if healing else "−") + str(amount) if amount > 0 else "Блок"
	after(wait, _number.bind(value, point, Color("abffb0") if healing else Color("fff1bf"), 47 if amount > 0 else 31))
	return wait

func _number(value: String, pos: Vector2, color: Color, fs: int) -> void:
	FloatingText.spawn(self, value, pos, color, fs)

## «Фотосинтез» Пабло: зелёное лечение, листья, мягкое свечение вокруг цели.
func photosynthesis(point: Vector2, delay := 0.) -> float:
	var green := Color("7cf05a")
	ring(point, Color(green, .8), 190., .95, delay)
	for i in range(3):
		ring(point, Color(green, .5), 96. + 30.*float(i), .75, delay + .13*float(i))
	particles(point + Vector2(0, 46), green, 26, delay, {"shape": "leaf", "speed": 250.,
		"life": 1.15, "gravity": -60., "lift": 40., "size": 9., "sideways": .7, "spread": 46.})
	particles(point, Color("d6ff9a"), 14, delay + .18, {"shape": "ember", "speed": 210.,
		"life": .9, "gravity": -30., "lift": 90., "size": 4.})
	burst(point, Color("a8ff7a"), 74., 10, delay + .34)
	return delay + .95

# ============================================================================
# ПРИЗЫВ
# ============================================================================
func _set_dim(alpha: float, time: float) -> void:
	if _dim_tween: _dim_tween.kill()
	_dim_tween = create_tween()
	_dim_tween.tween_property(_dim, "color:a", alpha, maxf(.02, time))

func _card_ghost(card: CardInstance) -> Control:
	if card == null or card.data == null:
		return null
	var ghost := CardPreview.new()
	add_child(ghost)
	ghost.set_card(BattleArt.describe(card))
	ghost.pivot_offset = ghost.size*.5
	return ghost

## Призыв существа: карта выезжает снизу по центру, растёт, светится по редкости.
## Возвращает момент «прибытия» карты на стол.
func summon(card: CardInstance, dest: Vector2, delay := 0.) -> float:
	var data: CardData = card.data if card else null
	if data and data.is_legendary():
		return legendary_summon(card, dest, delay)
	var color: Color = BattleArt.RARITY[data.rarity] if data else BattleArt.RARITY[0]
	after(delay, _set_dim.bind(.26, .22))
	after(delay + (SUMMON_RISE + SUMMON_HOLD + SUMMON_SETTLE)*.62, _set_dim.bind(0., .55))
	var ghost := _card_ghost(card)
	if ghost == null: return delay
	var start := Vector2(944, 1160)
	ghost.modulate.a = 0.
	ghost.scale = Vector2.ONE * SUMMON_SCALE
	ghost.position = start - ghost.size*.5
	ghost.z_index = 20
	var tw := ghost.create_tween().set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 1., .18)
	tw.tween_property(ghost, "rotation", .03, SUMMON_RISE).from(-.16)
	tw.tween_property(ghost, "position", dest - ghost.size*.5, SUMMON_RISE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "scale", Vector2.ONE*SUMMON_SCALE_END, SUMMON_RISE)
	after(delay + SUMMON_RISE + SUMMON_HOLD*.7, func():
		if not is_instance_valid(ghost): return
		var out := ghost.create_tween()
		out.tween_property(ghost, "scale", Vector2.ONE*SUMMON_SCALE*.8, .20)
		out.parallel().tween_property(ghost, "modulate:a", 0., .28)
		out.tween_callback(ghost.queue_free)
	)
	ring(dest, Color(color, .85), 210., .75, delay + SUMMON_RISE*.6)
	burst(dest, color, 84., 12, delay + SUMMON_RISE*.85)
	return delay + SUMMON_RISE + SUMMON_HOLD*.6

## Легендарный призыв: рунный круг, лучи, подъём карты, удар о стол
## с тряской экрана и ударной волной. Полная длительность 2.7 с.
func legendary_summon(card: CardInstance, dest: Vector2, delay := 0.) -> float:
	var gold := Color("ffd24a")
	after(delay, _set_dim.bind(.55, .30))
	after(delay + LEGENDARY_TOTAL - .60, _set_dim.bind(0., .60))
	# 1. Вспышка на старте и вращающийся рунный круг под будущим существом.
	after(delay + .04, _legendary_flash.bind(dest, Color("fff0b8"), 1.10))
	after(delay + .10, _legendary_rune.bind(dest, gold))
	# 2. Веер лучей и восходящие искры.
	after(delay + .16, _legendary_rays.bind(dest, gold))
	particles(dest, gold, 34, delay + .22, {"shape": "ember", "speed": 430.,
		"life": 1.35, "gravity": -50., "lift": 70., "size": 6., "spread": 110.})
	particles(dest, Color("fff3c2"), 20, delay + .40, {"shape": "spark", "speed": 260.,
		"life": .95, "gravity": -20., "lift": 30., "width": 2.4, "spread": 80.})
	# 3. Сама карта поднимается снизу, крутясь, и «вбивается» в стол.
	var ghost := _card_ghost(card)
	if ghost == null: return delay + LEGENDARY_TOTAL
	var start := Vector2(944, 1300)
	var rise := LEGENDARY_SLAM - .06
	ghost.modulate.a = 0.
	ghost.scale = Vector2.ONE * SUMMON_SCALE
	ghost.position = start - ghost.size*.5
	ghost.z_index = 30
	var tw := ghost.create_tween().set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 1., .26)
	tw.tween_property(ghost, "rotation", 0., rise + .10).from(-.34)
	tw.tween_property(ghost, "position", dest - ghost.size*.5, rise).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ghost, "scale", Vector2.ONE*SUMMON_SCALE_END, rise)
	# 4. Удар: волны, пыль, вспышка и тряска.
	after(delay + LEGENDARY_SLAM, _legendary_slam.bind(dest, ghost))
	after(delay + LEGENDARY_TOTAL - .42, func():
		if not is_instance_valid(ghost): return
		var out := ghost.create_tween()
		out.tween_property(ghost, "scale", Vector2.ONE*SUMMON_SCALE*.7, .22)
		out.parallel().tween_property(ghost, "modulate:a", 0., .32)
		out.tween_callback(ghost.queue_free)
	)
	return delay + LEGENDARY_TOTAL - .55

var slam_count := 0

func _legendary_slam(point: Vector2, ghost: Control) -> void:
	slam_count += 1
	slam.emit(11.)
	if is_instance_valid(ghost):
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "scale", ghost.scale*1.16, .07)
		tw.tween_property(ghost, "scale", ghost.scale, .18)
	burst(point, Color("ffd97a"), 250., 46, 0.)
	ring(point, Color(1.,.87,.46,.95), 260., .55)
	ring(point, Color(1.,.95,.76,.7), 430., .82, .09)
	ring(point, Color(1.,.8,.35,.45), 640., 1.15, .18)
	particles(point + Vector2(0, 58), Color("c9a36a"), 34, 0., {"shape": "spark", "speed": 820.,
		"life": .78, "gravity": 620., "width": 2.4, "size": 4., "spread": 36.})
	particles(point, Color("ffe07a"), 30, .02, {"shape": "ember", "speed": 420.,
		"life": 1.15, "gravity": -40., "lift": 60., "size": 5., "spread": 30.})
	_legendary_flash(point, Color("fff6d0"), .62)

func _legendary_rune(point: Vector2, color: Color) -> void:
	var rune := RuneRing.new()
	add_child(rune)
	rune.mode = "ring"
	rune.position = point + Vector2(0, 30)
	rune.radius = 142.
	rune.color = color
	rune.z_index = -60
	rune.modulate.a = 0.
	rune.scale = Vector2.ONE * .55
	var tw := rune.create_tween().set_parallel(true)
	tw.tween_property(rune, "modulate:a", 1., .28)
	tw.tween_property(rune, "scale", Vector2.ONE*1.18, LEGENDARY_SLAM + .30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(rune, "modulate:a", 0., .60)
	tw.chain().tween_callback(rune.queue_free)

func _legendary_rays(point: Vector2, color: Color) -> void:
	for i in range(3):
		var ray := RuneRing.new()
		add_child(ray)
		ray.mode = "rays"
		ray.position = point
		ray.radius = 470. + 95.*float(i)
		ray.rays = 9 + i*4
		ray.spin = .18 + .09*float(i) * (-1. if i % 2 else 1.)
		ray.color = color
		ray.z_index = -70
		ray.modulate.a = 0.
		ray.rotation = .4*float(i)
		var tw := ray.create_tween().set_parallel(true)
		tw.tween_property(ray, "modulate:a", .55 - .11*float(i), .40 + .10*float(i))
		tw.chain().tween_property(ray, "modulate:a", 0., .75)
		tw.chain().tween_callback(ray.queue_free)

# ============================================================================
# СИГНАЛЫ
# ============================================================================
## Просьба подсветить поверхность стола — без жёсткой связи с таблицей.
signal flash_requested()
## Толчок экрана в момент удара легендарной карты о стол.
signal slam(strength: float)

func table_flash_signal() -> void:
	flash_requested.emit()

func _legendary_flash(point: Vector2, color: Color, span := 1.05) -> void:
	var wave := ColorRect.new()
	wave.mouse_filter = MOUSE_FILTER_IGNORE
	wave.size = Vector2.ONE * 1320.
	wave.position = point - wave.size*.5
	var mat := ShaderMaterial.new()
	mat.shader = BLAST
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("age", 0.)
	mat.set_shader_parameter("rays", 17.)
	wave.material = mat
	add_child(wave)
	var tw := wave.create_tween()
	tw.tween_property(mat, "shader_parameter/age", 1., span)
	tw.tween_callback(wave.queue_free)
	table_flash_signal()

## Смерть существа: карта рассыпается и сгорает с частицами, ~1.1 с.
func death(node: Control, pos: Vector2, delay: float) -> void:
	delay = maxf(delay, _next_hit.get(pos, 0.))
	burst(pos, Color("f1964b"), 108., 25, delay)
	particles(pos, EMBER, 22, delay + .04, {"shape": "ember", "speed": 330.,
		"life": .95, "gravity": 250., "size": 5., "spread": 44.})
	particles(pos, ASH, 26, delay + .10, {"shape": "ash", "speed": 210.,
		"life": 1.25, "gravity": -25., "lift": 130., "size": 7., "spread": 52., "sideways": 1.4})
	ring(pos, Color("ffb066", .6), 190., .7, delay + .05)
	if not node: return
	node.mouse_filter = MOUSE_FILTER_IGNORE
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate", Color(1.95,1.32,.82), .07)
	tw.parallel().tween_property(node, "scale", Vector2.ONE*1.04, .07)
	tw.tween_property(node, "rotation", _random.randf_range(-.5,.5), .62)
	tw.parallel().tween_property(node, "scale", Vector2.ONE*.16, .62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(node, "modulate:a", 0., .30).set_delay(.32)
	tw.parallel().tween_property(node, "modulate", Color(.6,.42,.32,1.), .30).set_delay(.32)
	tw.tween_callback(node.queue_free)

## Сгорание карты при переборе руки: карта тлеет с угла, три волны пламени,
## дым и пепел вверх, вспышка. ~1 с.
func burn(card: CardInstance, delay := 0., spot := BURN_SPOT) -> void:
	var ghost := _card_ghost(card)
	if ghost:
		ghost.scale = Vector2.ONE * SUMMON_SCALE_END
		ghost.position = spot - ghost.size*.5
		ghost.z_index = 40
		# Последовательность: вспыхнула → обуглилась → свернулась и погасла.
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate", Color(1.65, .92, .48, 1.), .10)
		tw.parallel().tween_property(ghost, "rotation", .06, .10)
		tw.tween_property(ghost, "modulate", Color(.40, .26, .19, .95), .22)
		tw.parallel().tween_property(ghost, "scale", Vector2(SUMMON_SCALE_END*.78, SUMMON_SCALE_END*1.08), .22)
		tw.tween_property(ghost, "rotation", .20, .26)
		tw.parallel().tween_property(ghost, "scale", Vector2(SUMMON_SCALE_END*.34, SUMMON_SCALE_END*.86), .26)
		tw.parallel().tween_property(ghost, "modulate:a", 0., .26)
		tw.tween_callback(ghost.queue_free)
	var flash := BattleArt.picture(self, _glow, Rect2(spot - Vector2(120,150), Vector2(240,300)))
	flash.modulate = Color(1., .58, .16, 0.)
	flash.z_index = 50
	var ftw := flash.create_tween()
	ftw.tween_property(flash, "modulate:a", .95, .09)
	ftw.tween_property(flash, "modulate:a", 0., .40)
	ftw.tween_callback(flash.queue_free)
	# Три волны пламени снизу карты + дым и пепел.
	for i in range(3):
		particles(spot + Vector2(_random.randf_range(-26., 26.), 62.), Color("ff7a1f"), 12, delay + .06*float(i),
			{"shape": "ember", "speed": 300., "life": .62, "gravity": 210., "size": 6., "spread": 26.})
	particles(spot + Vector2(0, 20), Color("ffd06a"), 12, delay + .10, {"shape": "spark",
		"speed": 240., "life": .48, "gravity": 260., "width": 2.2, "size": 3., "spread": 30.})
	particles(spot, Color("3a2f2a"), 16, delay + .06, {"shape": "ash", "speed": 150.,
		"life": 1.40, "gravity": -70., "lift": 210., "size": 11., "spread": 38., "sideways": 2.2})
	particles(spot, ASH, 18, delay + .12, {"shape": "ash", "speed": 230.,
		"life": 1., "gravity": -40., "lift": 170., "size": 7., "spread": 44., "sideways": 1.6})
	burst(spot, Color("ff7937"), 96., 16, delay)
	ring(spot, Color("ff9a3c", .6), 156., .55, delay + .04)
	after(delay + .12, func(): FloatingText.spawn(self, "Сгорела", spot + Vector2(0, -168), Color("ffb26b"), 30))

## Атака: выпад в сторону цели и снаряд-росчерк, который летит до неё.
## Возвращает момент удара, чтобы число урона совпало с попаданием.
func attack_lunge(node: Control, point: Vector2) -> float:
	var from: Vector2 = (node.global_position + node.size*.5 - global_position) if node else point
	# Сам выпад короткий, а росчерк-снаряд летит к цели столько же, сколько
	# летит урон по правилам (0.42–0.78 с), чтобы попадание читалось.
	var flight := clampf(flight_time(from, point), SHOT_MIN, SHOT_MAX)
	if node:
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
		tw.tween_property(node, "position", origin+step, .16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "scale", Vector2.ONE*.94, .16)
		tw.tween_property(node, "position", origin, .20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "scale", Vector2.ONE, .18)
		tw.tween_callback(func():
			node.z_index = 0
			node.remove_meta("lunge")
			node.remove_meta("attack_origin")
		)
		shoot(from, point, GOLD, .02, {"duration": flight, "thin": true, "size": 38.})
	burst(point, GOLD, 112., 24, flight)
	return flight

## Разыгрывание любой карты: карта летит из руки к цели (существующее поведение).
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

# ============================================================================
# ОТРИСОВКА
# ============================================================================
func _process(delta: float) -> void:
	_timer += delta
	if _shots.is_empty() and _bursts.is_empty(): return
	for i in range(_shots.size()-1,-1,-1):
		if _timer - float(_shots[i].start) > float(_shots[i].dur) + SHOT_TRAIL + .10:
			_shots.remove_at(i)
	for i in range(_bursts.size()-1,-1,-1):
		if _timer - _bursts[i].start >= _bursts[i].life: _bursts.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for v in _bursts:
		var age: float = _timer - v.start
		var k: float = 1.-age/v.life
		var gravity: float = v.get("gravity", 192.)
		var lift: float = v.get("lift", 0.)
		var p: Vector2 = v.origin + v.velocity*(1.-exp(-age*3.))*.34 + Vector2.DOWN*age*age*gravity - Vector2.UP*age*age*lift
		var sideways: float = v.get("sideways", 0.)
		if sideways != 0.:
			p.x += sin(age*3.4 + float(v.get("wobble",0.))) * float(v.get("size",5.)) * age * 26. * sideways
		var shape: String = v.get("shape", "spark")
		if shape == "leaf":
			_leaf(p, age*float(v.get("spin",3.)) + float(v.get("wobble",0.)), float(v.get("size",5.))*k, Color(v.color, k))
			continue
		if shape == "ash":
			draw_circle(p, maxf(.6, float(v.get("size",4.))*.5*k), Color(v.color, k*.72))
			continue
		var trail: Vector2 = v.velocity*.038*k + Vector2.DOWN * 11.*age
		draw_line(p,p-trail,Color(v.color,k),maxf(.7,v.width*k),true)
		if _glow: draw_texture_rect(_glow, Rect2(p-Vector2.ONE*11.,Vector2.ONE*22.), false,Color(v.color,.61*k))
	for shot in _shots:
		var t: float = _shot_alive(shot)
		var age := _timer - float(shot.start)
		if age < 0.: continue
		var fade := 1.
		if age > float(shot.dur): fade = clampf(1. - (age - float(shot.dur))/SHOT_TRAIL, 0., 1.)
		if fade <= 0.: continue
		var head: Vector2 = _shot_point(shot, t)
		var tail := PackedVector2Array()
		var span: float = SHOT_TRAIL / float(shot.dur)
		for i in range(9):
			tail.append(_shot_point(shot, t - span*(1. - float(i)/8.)))
		var color: Color = shot.color
		var widths: Array = [26., 13., 6.] if not shot.thin else [14., 7., 3.]
		for w in widths:
			draw_polyline(tail, Color(color, fade*2.1/float(w)), float(w), true)
		draw_polyline(tail, Color(1.,1.,1.,fade*.85), 2.6, true)
		var size: float = float(shot.size)
		if _glow: draw_texture_rect(_glow, Rect2(head - Vector2.ONE*size*.5, Vector2.ONE*size), false, Color(color, fade*.95))
		draw_circle(head, 6., Color(Color.WHITE, fade), true, -1., true)
		if String(shot.text) != "":
			_text(head + Vector2(-14., -size*.55), String(shot.text), fade)

func _text(point: Vector2, value: String, fade: float) -> void:
	if _font == null: return
	draw_string_outline(_font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 7, Color(0.09,0.07,0.11,fade))
	draw_string(_font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.93,0.86,1.,fade))
