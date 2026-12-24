class_name TargetingArrow
extends Control

var origin: Vector2
var point: Vector2
var tint: Color
var _elapsed := 0.

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920,1080)
	z_index = 1500
	hide()

func start(from: Vector2) -> void:
	origin = from
	show()
	update_target(get_local_mouse_position(),0)

func update_target(to: Vector2, valid: int) -> void:
	point = to
	tint = Color("c4ff68") if valid > 0 else (Color("ff573b") if valid < 0 else Color("ffd06e"))
	queue_redraw()

func _process(delta: float) -> void:
	if visible:
		_elapsed += delta
		queue_redraw()

func _draw() -> void:
	if origin.distance_to(point) < 18: return
	var dir := origin.direction_to(point)
	var mid := origin.lerp(point,.5) + dir.orthogonal() * minf(46., origin.distance_to(point)*.14)
	var arrow := mid.direction_to(point)
	var base := point - arrow*28.
	var path := PackedVector2Array()
	for i in range(25):
		var t := i/24.
		path.append(origin.bezier_interpolate(mid,mid,base,t))
	draw_polyline(path,Color("220e16aa"),13.,true)
	draw_polyline(path,tint.darkened(.36),7.,true)
	draw_polyline(path,Color("fffada"),2.,true)
	for i in range(9):
		var t := fmod(i/9. + _elapsed*.6,1.)
		var pos := origin.bezier_interpolate(mid,mid,base,t)
		draw_circle(pos,3.+t*4.,tint,true,-1.,true)
	var edge := arrow.orthogonal()*17.
	draw_colored_polygon(PackedVector2Array([point,base+edge,base,base-edge]),tint)
	draw_arc(point,27.,0,TAU,42,tint,2.,true)
