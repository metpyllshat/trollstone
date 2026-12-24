class_name BattleChoices
extends ColorRect

signal confirmed(cards: Array[CardInstance])
signal discovered(card: CardInstance)
var selected: Array[CardInstance] = []
var _mulligan := false
var _confirm: Button

func _ready() -> void:
	size = Vector2(1920,1080)
	color = Color("0b0814c1")
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 2000

func present(cards: Array[CardInstance], mulligan: bool) -> void:
	_mulligan = mulligan
	var title := "Стартовая рука" if mulligan else "Мат. анализ"
	var hint := "Отметьте карты для замены" if mulligan else "Выберите заклинание из колоды"
	BattleArt.label(self,title,Rect2(250,94,1420,80),59,Color("ffdda2"),8)
	BattleArt.label(self,hint,Rect2(250,173,1420,42),29,Color("f0e3cd"),4,false)
	for i in range(cards.size()):
		_option(cards[i], i, cards.size())
	if mulligan:
		_confirm = Button.new()
		_confirm.text = "Оставить все"
		_confirm.position = Vector2(788,874)
		_confirm.size = Vector2(344,91)
		BattleArt.button(_confirm,30,true)
		add_child(_confirm)
		_confirm.pressed.connect(func(): confirmed.emit(selected))

func _option(card: CardInstance, index: int, count: int) -> void:
	var holder := Control.new()
	var shift := (index - (count-1)*.5)
	holder.size = Vector2(400,564)
	holder.position = Vector2(760 + shift*438,254)
	holder.pivot_offset = holder.size*.5
	add_child(holder)
	var glow := BattleArt.glow(holder,Rect2(-110,-110,620,784),Color("febb54bb"))
	glow.visible = false
	var preview := CardPreview.new()
	preview.scale = Vector2.ONE*.83
	preview.position = Vector2(-32,-28)
	holder.add_child(preview)
	preview.set_card(BattleArt.describe(card))
	var mark := BattleArt.label(holder, "Заменить", Rect2(20,220,360,100),53, Color("ffbb81"),11)
	mark.rotation = -.13
	mark.visible = false
	var tw := holder.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder,"position:y",254.,.38).from(450.).set_delay(index*.055)
	tw.tween_property(holder,"rotation",0.,.38).from(shift*.25).set_delay(index*.055)
	tw.tween_property(holder,"modulate:a",1.,.24).from(0.).set_delay(index*.055)
	holder.mouse_entered.connect(func():
		glow.visible = true
		holder.create_tween().tween_property(holder,"scale",Vector2.ONE*1.045,.13)
	)
	holder.mouse_exited.connect(func():
		glow.visible = false
		holder.create_tween().tween_property(holder,"scale",Vector2.ONE,.13)
	)
	holder.gui_input.connect(func(event):
		if event is InputEventMouseMotion:
			preview.set_tilt((event.position / holder.size - Vector2(.5,.5))*2.)
		if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed: return
		if not _mulligan:
			discovered.emit(card)
			return
		if selected.has(card): selected.erase(card)
		else: selected.append(card)
		mark.visible = selected.has(card)
		preview.modulate = Color("89534a") if mark.visible else Color.WHITE
		_confirm.text = "Заменить  ·  %d" % selected.size() if not selected.is_empty() else "Оставить все"
	)
