class_name BoardView
extends Control

signal minion_clicked(minion: MinionInstance)
signal minion_hovered(minion: MinionInstance, point: Vector2)
signal minion_unhovered(minion: MinionInstance)
signal minion_attack_drag_started(minion: MinionInstance)
signal minion_attack_drag_moved(minion: MinionInstance, point: Vector2)
signal minion_attack_drag_ended(minion: MinionInstance, point: Vector2)

const STEP := 132.
var nodes := {}

func slot(count: int, index: int) -> Vector2:
	# Все фигурки опираются точно на выгравированные гнёзда.
	return Vector2(58 + (floori((7-count)*.5) + index)*STEP, size.y*.5)

func bind(player: PlayerState) -> void:
	for id in nodes.keys():
		if not player.find_minion_on_board(id):
			nodes[id].mouse_filter = MOUSE_FILTER_IGNORE
			nodes[id].queue_free()
			nodes.erase(id)
	for i in range(player.board.size()):
		var m := player.board[i]
		var node: MinionNode = nodes.get(m.instance_id)
		var initial := node == null
		if initial:
			node = MinionNode.new()
			nodes[m.instance_id] = node
			add_child(node)
			node.minion_clicked.connect(minion_clicked.emit)
			node.minion_hovered.connect(minion_hovered.emit)
			node.minion_unhovered.connect(minion_unhovered.emit)
			node.attack_drag_started.connect(minion_attack_drag_started.emit)
			node.attack_drag_moved.connect(minion_attack_drag_moved.emit)
			node.attack_drag_ended.connect(minion_attack_drag_ended.emit)
		node.bind(m)
		node.move_to(slot(player.board.size(), i) - node.size*.5, initial)

func mark_valid_targets(predicate: Callable) -> void:
	for node in nodes.values(): node.mark_valid_target(predicate.call(node.minion))

func detach(id: int) -> MinionNode:
	var node: MinionNode = nodes.get(id)
	nodes.erase(id)
	return node
