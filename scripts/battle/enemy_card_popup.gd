# =============================================================================
# enemy_card_popup.gd — Попап разыгранной соперником карты (как в Hearthstone).
# Не модалка: ввод не перехватывает, бой не останавливает. Показ идёт очередью.
# =============================================================================
class_name EnemyCardPopup
extends Control

# Карта соперника показывается размером с настоящую карту и у правого края,
# чтобы не перекрывать поле боя (как в Hearthstone).
const CARD_SCALE := .40
const CENTER := Vector2(1792, 505)
const HOLD := 1.85      # сколько карта висит на экране
const FADE_IN := .22
const FADE_OUT := .32
var _queue: Array[Dictionary] = []
var _busy := false
var _preview: CardPreview
var _back: TextureRect
var _caption: Label
var _holder: Control
var _shadow: TextureRect

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	z_index = 1250
	_holder = Control.new()
	_holder.mouse_filter = MOUSE_FILTER_IGNORE
	_holder.size = size
	_holder.modulate.a = 0.
	add_child(_holder)
	_shadow = BattleArt.picture(_holder, BattleArt.ui("glow"), Rect2(CENTER - Vector2(150, 190), Vector2(300, 380)))
	_shadow.modulate = Color(.03,.02,.05,.75)
	_shadow.z_index = -1
	_preview = CardPreview.new()
	_preview.scale = Vector2.ONE * CARD_SCALE
	_preview.pivot_offset = CardPreview.BASE_SIZE * .5
	_preview.position = CENTER - CardPreview.BASE_SIZE * .5
	_holder.add_child(_preview)
	_back = BattleArt.picture(_holder, BattleArt.ui("card_back"), Rect2(CENTER - card_size()*.5, card_size()))
	_back.visible = false
	_caption = BattleArt.label(_holder, "Соперник разыгрывает", Rect2(CENTER.x - 200, CENTER.y - 190, 400, 44), 27, Color("ffd9a0"), 6)
	_holder.visible = false

## Ставит карту в очередь показа. Данные фиксируются в момент розыгрыша,
## чтобы попап не менялся, если карта потом усилилась или умерла.
func enqueue(card: CardInstance, hidden := false, note := "") -> void:
	if card == null or card.data == null: return
	_queue.append({
		"card": BattleArt.describe(card),
		"hidden": hidden,
		"note": note,
	})
	if not _busy: _next()

func queued() -> int:
	return _queue.size()

func is_showing() -> bool:
	return _busy

## Размер и центр карты в пикселях экрана — для автотестов раскладки.
func card_size() -> Vector2:
	return CardPreview.BASE_SIZE * CARD_SCALE

func card_center() -> Vector2:
	return CENTER

func _next() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var item: Dictionary = _queue.pop_front()
	_holder.visible = true
	_holder.modulate.a = 0.
	_caption.text = item.note if String(item.note) != "" else "Соперник разыгрывает"
	if item.hidden:
		_preview.visible = false
		_back.visible = true
	else:
		_preview.visible = true
		_back.visible = false
		_preview.set_card(item.card)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_holder, "modulate:a", 1., FADE_IN)
	var rest := CENTER.y - CardPreview.BASE_SIZE.y * .5
	tw.tween_property(_preview, "position:y", rest, FADE_IN + .10).from(rest + 26.)
	tw.tween_property(_preview, "scale", Vector2.ONE * CARD_SCALE, FADE_IN + .12).from(Vector2.ONE * CARD_SCALE * .92)
	await get_tree().create_timer(FADE_IN + HOLD).timeout
	if not is_inside_tree(): return
	var out := create_tween()
	out.tween_property(_holder, "modulate:a", 0., FADE_OUT)
	await out.finished
	_holder.visible = false
	_next()
