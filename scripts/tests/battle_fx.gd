# =============================================================================
# battle_fx.gd — headless-проверка визуального слоя боя (блок 1).
# Прогоняет призыв, легендарный призыв, снаряды, «Фотосинтез», «Заикание»,
# попап карты врага, сгорание карты и три состояния кнопки хода.
# Запуск: godot --headless --path . --scene res://scenes/test_battle_fx.tscn
# =============================================================================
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
	battle.debug_hero_2_id = "pablo"
	viewport.add_child(battle)
	await _run()
	for error in errors: push_error(error)
	print("BATTLE FX | %d проверок, ошибок %d" % [checks, errors.size()])
	get_tree().quit(0 if errors.is_empty() else 1)

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: errors.append(label)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _hero(id: String) -> Dictionary:
	for h in GameData.heroes:
		if h.id == id: return h
	return {}

func _run() -> void:
	var p := battle._local
	var q := battle._enemy
	await _wait(.5)

	# --- 1.1 Легендарность в данных карты --------------------------------
	var dasha := CardDB.get_card(&"mat_dasha")
	_check(dasha != null and dasha.is_legendary(), "Флаг legendary у легендарной карты")
	_check(not CardDB.get_card(&"n_shkolnik").is_legendary(), "Обычная карта не легендарная")
	_check(HeroPowerFactory.build(_hero("pablo")).id == &"pablo_power", "Сила Пабло опознаётся по id")
	_check(HeroPowerFactory.build(_hero("timoha")).id == &"timoha_power", "Сила Тимохи опознаётся по id")

	battle._finish_mulligan([])
	await _wait(.4)
	_check(battle.state.can_act(p), "Ход игрока начался")

	# --- 1.1 Призыв существа --------------------------------------------
	p.hand.clear()
	p.current_mana = 10
	p.max_mana = 10
	DeckSystem.add_to_hand(p, CardDB.make_instance(&"n_shkolnik", p.player_id))
	battle._refresh_all_ui()
	await get_tree().process_frame
	var plain: CardInstance = p.hand[0]
	_check(battle._apply(p.player_id, BattleCommands.command("play_card", null, plain)), "Обычное существо разыграно")
	await _wait(.55)
	_check(battle.animator.dim_alpha() > .04, "Фон затемняется при призыве")
	_check(battle.player_board_view.nodes.size() == 1, "Существо встало на стол")
	await _wait(1.9)
	_check(battle.animator.dim_alpha() < .06, "Затемнение снимается после призыва")

	# --- 1.1 Легендарный призыв -----------------------------------------
	DeckSystem.add_to_hand(p, CardDB.make_instance(&"mat_dasha", p.player_id))
	battle._refresh_all_ui()
	await get_tree().process_frame
	var legend: CardInstance = p.hand[-1]
	_check(battle._apply(p.player_id, BattleCommands.command("play_card", null, legend)), "Легендарное существо разыграно")
	await _wait(.45)
	_check(battle.animator.dim_alpha() > .18, "Легендарный призыв затемняет стол сильнее")
	await _wait(1.20)
	_check(battle.animator.dim_alpha() > .10, "Легендарный призыв длится дольше обычного")
	await _wait(1.70)
	_check(battle.animator.dim_alpha() < .06, "Легендарный призыв завершается")
	_check(battle.animator.slam_count >= 1, "Легендарный удар: волна, пыль и тряска")
	_check(BattleAnimator.SUMMON_SCALE_END <= .32, "Карта призыва размером с карту в руке")

	# --- 1.1 Снаряды урона и лечения ------------------------------------
	battle.animator.begin_action()
	var before := battle.animator.shot_count()
	DamageSystem.deal(battle.state, p.board[0], q.hero, 3)
	await get_tree().process_frame
	_check(battle.animator.shot_count() > before, "Урон приходит видимым снарядом")
	var travel := battle.animator.last_shot_time()
	_check(travel >= .42 and travel <= .78, "Полёт снаряда 0.42–0.78 с (%.2f)" % travel)

	battle.animator.begin_action()
	before = battle.animator.shot_count()
	battle._on_heal(p.hero, q.hero, 2)
	await get_tree().process_frame
	_check(battle.animator.shot_count() > before, "Лечение приходит видимым снарядом")

	# --- 1.2 «Фотосинтез» и «Заикание» -----------------------------------
	var leaves := battle.animator.particle_count()
	battle.animator.photosynthesis(Vector2(944, 540))
	_check(battle.animator.particle_count() > leaves, "«Фотосинтез»: листья и свечение")

	var syllables := BattleAnimator.split_syllables(BattleAnimator.STUTTER_PHRASE)
	_check(syllables.size() >= 3, "Текст «Заикания» делится на слоги (%d)" % syllables.size())
	battle.animator.begin_action()
	var arrive := battle.animator.stutter(Vector2(200, 900), Vector2(944, 400))
	await _wait(.30)
	_check(battle.animator.shot_count() >= 2, "«Заикание»: снаряд на каждый слог")
	_check(arrive >= .42, "Слоги летят по очереди, а не мгновенно")

	# --- 1.3 Попап карты врага ------------------------------------------
	var enemy_card := CardDB.make_instance(&"n_pizza", q.player_id)
	battle._on_played(q.player_id, enemy_card, null)
	await _wait(.12)
	_check(battle.enemy_card_popup.is_showing(), "Попап карты врага показан")
	var popup_size := battle.enemy_card_popup.card_size()
	var popup_center := battle.enemy_card_popup.card_center()
	_check(popup_size.x <= 260. and popup_size.y <= 330., "Попап размером с карту, а не на пол-экрана")
	_check(popup_center.x > 1500., "Попап у правого края, поле не перекрывает")
	battle._on_played(q.player_id, enemy_card, null)
	_check(battle.enemy_card_popup.queued() >= 1, "Второй попап встал в очередь")

	# --- 1.1 Сгорание карты и смерть существа ---------------------------
	battle.animator.begin_action()
	battle._impact_delay = 0.
	var parts := battle.animator.particle_count()
	battle._on_discard(p.player_id, CardDB.make_instance(&"n_pizza", p.player_id), "hand_full")
	await _wait(.25)
	_check(battle.animator.particle_count() > parts, "Сгорание карты: вспышка и пепел")

	var doomed: MinionInstance = p.board[0]
	battle.animator.begin_action()
	battle._impact_delay = 0.
	parts = battle.animator.particle_count()
	battle._on_death(p.player_id, doomed)
	await _wait(.25)
	_check(battle.animator.particle_count() > parts, "Смерть существа с частицами")

	# --- 1.4 Три состояния кнопки хода ----------------------------------
	for m in p.board: m.attack = 0
	p.hand.clear()
	p.current_mana = 0
	battle._refresh_all_ui()
	var button := battle.end_turn_button
	_check(button.text == "Закончить ход" and not button.disabled, "Кнопка хода активна в свой ход")
	var box := button.get_theme_stylebox("normal") as StyleBoxTexture
	_check(box != null and box.modulate_color.g > box.modulate_color.r, "Кнопка зелёная, когда действий нет")

	p.current_mana = 10
	DeckSystem.add_to_hand(p, CardDB.make_instance(&"n_shkolnik", p.player_id))
	battle._refresh_all_ui()
	box = button.get_theme_stylebox("normal") as StyleBoxTexture
	_check(absf(box.modulate_color.g - box.modulate_color.r) < .08, "Кнопка обычная, когда есть чем ходить")

	battle.state.switch_active_player()
	battle._refresh_all_ui()
	_check(button.disabled and button.text == "Ход противника", "Ход врага: кнопка серая и недоступна")
