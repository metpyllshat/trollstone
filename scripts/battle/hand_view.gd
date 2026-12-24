class_name HandView
extends Control

signal card_clicked(card: CardInstance)
signal card_hovered(card: CardInstance, point: Vector2)
signal card_unhovered(card: CardInstance)
signal card_drag_started(card: CardInstance)
signal card_drag_moved(card: CardInstance, point: Vector2)
signal card_drag_ended(card: CardInstance, point: Vector2)

@export var face_down := false
var nodes := {}

func bind(player: PlayerState) -> void:
	for id in nodes.keys():
		if not player.find_card_in_hand(id):
			nodes[id].mouse_filter = MOUSE_FILTER_IGNORE
			nodes[id].queue_free()
			nodes.erase(id)
	var n := player.hand.size()
	for i in range(n):
		var card := player.hand[i]
		var node: HandCardNode = nodes.get(card.instance_id)
		var initial := node == null
		if initial:
			node = HandCardNode.new()
			nodes[card.instance_id] = node
			add_child(node)
			node.bind(card, face_down)
			node.card_clicked.connect(card_clicked.emit)
			node.card_hovered.connect(card_hovered.emit)
			node.card_unhovered.connect(card_unhovered.emit)
			node.drag_started.connect(card_drag_started.emit)
			node.drag_moved.connect(card_drag_moved.emit)
			node.drag_ended.connect(card_drag_ended.emit)
		node.refresh()
		var center := card_center(n, i)
		var t := center.x / (size.x * .5) - 1.
		var pos := center - HandCardNode.CARD_SIZE*.5
		node.arrange(pos, t * (-.26 if face_down else .20), i, initial)

func card_center(count: int, index: int) -> Vector2:
	var width := 84. if face_down else HandCardNode.CARD_SIZE.x
	var step := minf(43. if face_down else 114., (size.x - width) / maxi(1,count-1))
	var offset := (index - .5 * (count-1)) * step
	var t := offset / (size.x * .5)
	return size*.5 + Vector2(offset, t*t*(-17. if face_down else 19.))

func mark_selected(id: int) -> void:
	for key in nodes: nodes[key].set_selected(key == id)

func clear_selection() -> void:
	mark_selected(-1)

func update_playable_states(predicate: Callable) -> void:
	for node in nodes.values(): node.set_playable(predicate.call(node.card))
