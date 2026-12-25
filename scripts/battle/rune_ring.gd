# =============================================================================
# rune_ring.gd — вращающийся рунный круг и «солнечные» лучи для легендарного
# призыва. Всё рисуется процедурно, без внешних ассетов.
# =============================================================================
class_name RuneRing
extends Control

## "ring" — круг с насечками и рунами, "rays" — веер лучей из центра.
var mode := "ring"
var radius := 150.
var thickness := 3.
var ticks := 24
var rays := 9
var spin := .55
var color := Color("ffd24a")
var _time := 0.

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2.ZERO

func _process(delta: float) -> void:
	_time += delta
	rotation = _time * spin
	queue_redraw()

func _draw() -> void:
	match mode:
		"rays": _draw_rays()
		_: _draw_ring()

func _draw_ring() -> void:
	draw_arc(Vector2.ZERO, radius, 0., TAU, 96, Color(color, .55), thickness, true)
	draw_arc(Vector2.ZERO, radius*.72, 0., TAU, 72, Color(color, .32), thickness*.6, true)
	for i in range(ticks):
		var angle := TAU*float(i)/float(ticks)
		var direction := Vector2.RIGHT.rotated(angle)
		var length := 16. if i % 3 == 0 else 8.
		draw_line(direction*radius, direction*(radius+length), Color(color, .8), 2.4, true)
	for i in range(6):
		var angle := TAU*float(i)/6. + .3
		var rune := Vector2.RIGHT.rotated(angle) * radius*.86
		draw_circle(rune, 4.2, Color(color, .8), true, -1., true)
		draw_line(rune, rune + Vector2.RIGHT.rotated(angle + .6)*11., Color(color, .6), 2., true)

func _draw_rays() -> void:
	for i in range(rays):
		var angle := TAU*float(i)/float(rays)
		var direction := Vector2.RIGHT.rotated(angle)
		var side := direction.orthogonal()
		var tip := direction * radius
		var wide := radius * .075
		# Внешняя часть пера — прозрачнее, ближе к центру — ярче.
		var outer := PackedVector2Array([side*wide*.2, tip - side*wide, tip + side*wide])
		draw_colored_polygon(outer, Color(color, .18))
		var inner := PackedVector2Array([side*wide*.12, tip*.55 - side*wide*.42, tip*.55 + side*wide*.42])
		draw_colored_polygon(inner, Color(color, .30))
