extends Node

var viewport: SubViewport
var battle: BattleController
var errors: Array[String] = []
var checks := 0

func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	GameData.game_mode = "bot"
	GameData.selected_hero = GameData.heroes[0]
	battle = preload("res://scenes/battle/battle.tscn").instantiate()
	battle.debug_hero_2_id = "bogdan"
	viewport.add_child(battle)
	await _run()
	for error in errors: push_error(error)
	print("BATTLE INPUT | %d проверок, ошибок %d" % [checks, errors.size()])
	get_tree().quit(0 if errors.is_empty() else 1)

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: errors.append(label)

func _move(point: Vector2, held := false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	viewport.push_input(motion, true)

func _button(point: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	viewport.push_input(event, true)

func _click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	_move(point)
	_button(point, true, button)
	_button(point, false, button)

func _drag(start: Vector2, dest: Vector2) -> void:
	_move(start)
	_button(start, true)
	_move(start.lerp(dest, .2), true)
	_move(dest, true)
	_button(dest, false)

func _run() -> void:
	var p := battle._local
	var q := battle._enemy
	await get_tree().create_timer(.65).timeout
	var first := p.hand[0]
	_click(Vector2(520, 540))
	_check(battle._choices.selected.has(first), "Пометка стартовой карты")
	_click(Vector2(960, 920))
	await get_tree().create_timer(.45).timeout
	_check(battle.state.can_act(p) and not p.hand.has(first), "Подтверждение замены и начало хода")
	if not battle.state.can_act(p): return
	p.hand.clear()
	p.current_mana = 10
	p.max_mana = 10
	var hand := battle.player_hand_view
	for id in ["n_shkolnik", "n_pizza", "mat_matanaliz"]:
		DeckSystem.add_to_hand(p, CardDB.make_instance(id, p.player_id))
	battle._refresh_all_ui()
	await get_tree().create_timer(.3).timeout
	_drag(hand.position + hand.card_center(3, 0), Vector2(910, 620))
	_check(p.board.size() == 1, "Перетаскивание существа без доступной цели боевого клича")
	if p.board.is_empty(): return
	var m := p.board[0]
	await get_tree().create_timer(.5).timeout
	var pizza := hand.position + hand.card_center(2, 0)
	_click(pizza)
	_check(battle.targeting_arrow.visible, "Выбор цели кликом")
	_click(Vector2(1020, 700), MOUSE_BUTTON_RIGHT)
	_check(not battle.targeting_arrow.visible and p.hand.size() == 2, "Отмена правой кнопкой без расхода карты")
	await get_tree().create_timer(.25).timeout
	_drag(pizza, battle._point(m))
	_check(m.attack == 3 and m.current_health == 3, "Перетаскивание усиления на своего урода")
	await get_tree().create_timer(.4).timeout
	p.deck.append(CardDB.make_instance(&"mat_micro", p.player_id))
	p.deck.append(CardDB.make_instance(&"n_shablony", p.player_id))
	p.deck.append(CardDB.make_instance(&"mat_kadyk", p.player_id))
	_click(hand.position + hand.size * .5)
	await get_tree().create_timer(.6).timeout
	var options := battle.state.discover_options
	_check(options.size() == 3 and battle.end_turn_button.disabled, "Раскопка блокирует конец хода")
	if options.size() != 3: return
	var chosen := options[1]
	_click(Vector2(960, 540))
	_check(p.hand.has(chosen) and not p.deck.has(chosen) and battle.state.can_act(p), "Выбранное заклинание переходит в руку")
	await get_tree().process_frame
	p.reset_turn_flags()
	battle._refresh_all_ui()
	_drag(battle._point(m), battle._point(q.hero))
	_check(q.hero.current_health == 27, "Атака героя перетаскиванием существа")
	await get_tree().create_timer(.55).timeout
	_check(battle._point(m).is_equal_approx(Vector2(944, 626)), "Возврат после выпада")
	_click(battle._center(battle.player_power_node))
	_check(p.hero.hero_power_used_this_turn, "Нажатие на силу героя")
	p.current_mana = 10
	p.hand.clear()
	for i in range(PlayerState.MAX_HAND_SIZE):
		var id := &"bog_borovichi" if i == 0 else &"n_shkolnik"
		DeckSystem.add_to_hand(p, CardDB.make_instance(id, p.player_id))
	battle._refresh_all_ui()
	await get_tree().create_timer(.35).timeout
	for node: HandCardNode in hand.nodes.values():
		var bounds := node.get_global_rect()
		_check(bounds.end.x < 710 and bounds.end.y <= 1080 and bounds.position.x >= 0, "Карта в полной руке не закрывает оружие и помещается на экране")
	_click(hand.position + hand.card_center(10, 0) - Vector2(45, 0))
	await get_tree().create_timer(.75).timeout
	_check(battle.table._city.visible and m.attack == 4, "Смена поля и усиление от Боровичей")
	p.hand.clear()
	p.current_mana = 10
	DeckSystem.add_to_hand(p, CardDB.make_instance(&"tim_baran", p.player_id))
	battle._refresh_all_ui()
	await get_tree().create_timer(.3).timeout
	_click(hand.position + hand.size * .5)
	await get_tree().create_timer(.6).timeout
	_check(p.hero.form_id == &"tim_baran" and not p.hero.hero_power_used_this_turn, "Замена героя и обновление силы")
	_drag(battle._center(battle.player_power_node), battle._point(q.hero))
	_check(q.hero.current_health == 24, "Прицельная сила нового героя")
	_drag(battle._point(p.hero), battle._point(q.hero))
	_check(q.hero.current_health == 18, "Атака героя после превращения")
	await get_tree().create_timer(.6).timeout
	_click(battle._center(battle.end_turn_button))
	_check(battle.state.get_active_player() == q, "Передача хода боту")
