class_name FloatingText
extends Label

static func spawn(parent: Node, value: String, pos: Vector2, tint: Color, fs: int) -> FloatingText:
	var node := FloatingText.new()
	node.text = value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", fs)
	if GameData.font_belwe: node.add_theme_font_override("font", GameData.font_belwe)
	node.add_theme_color_override("font_color", tint)
	node.add_theme_color_override("font_outline_color", Color("260e16"))
	node.add_theme_constant_override("outline_size", 9)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.z_index = 50
	parent.add_child(node)
	node.size = Vector2(190,80)
	node.pivot_offset = node.size*.5
	node.position = pos - node.pivot_offset
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "scale", Vector2.ONE*1.12, .18).from(Vector2.ONE*.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", node.position.y-98., .87).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 0., .34).set_delay(.53)
	tw.chain().tween_callback(node.queue_free)
	return node
