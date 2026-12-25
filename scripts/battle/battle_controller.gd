class_name BattleController
extends Control

@export var debug_hero_1_id := "matvey"
@export var debug_hero_2_id := ""

@onready var table: BattleTable = $Table
@onready var player_board_view: BoardView = $PlayerBoard
@onready var enemy_board_view: BoardView = $EnemyBoard
@onready var player_hand_view: HandView = $PlayerHand
@onready var enemy_hand_view: HandView = $EnemyHand
@onready var player_hero_node: HeroPortraitNode = $PlayerHero
@onready var enemy_hero_node: HeroPortraitNode = $EnemyHero
@onready var player_power_node: HeroPowerNode = $PlayerHeroPower
@onready var enemy_power_node: HeroPowerNode = $EnemyHeroPower
@onready var end_turn_button: Button = $EndTurnButton

var state: GameState
var turn_manager: TurnManager
var effect_queue: EffectQueue
var animator: BattleAnimator
var hover_preview: CardHoverPreview
var enemy_card_popup: EnemyCardPopup
var targeting_arrow: TargetingArrow
var _choices: BattleChoices
var _turn: Label
var _hint: Label
var _hint_tween: Tween
var _log_panel: Panel
var _history: RichTextLabel
var _turn_glow: TextureRect
var _local: PlayerState
var _enemy: PlayerState
var _network := false
var _pending: CardInstance
var _attacker
var _power := false
var _drag := false
var _aim: Array = []
var _impact_delay := 0.
var _spell_index := 0
var _bot_running := false
var _finished := false
var _power_shown := false
var _shake_tween: Tween

func _ready() -> void:
	AudioManager.set_context("battle")
	_network = GameData.game_mode == "network"
	_setup()
	_build_overlay()
	_connect_input()
	_connect_events()
	_refresh_all_ui()
	if _network:
		turn_manager.start_battle()
		if NetworkManager.server_hosting:
			NetworkManager.action_requested.connect(_host_action)
		else:
			NetworkManager.action_received.connect(_apply)
		NetworkManager.register_battle_controller()
	else:
		_show_mulligan()

func _setup() -> void:
	var first := GameData.selected_hero
	if first.is_empty(): first = _hero(debug_hero_1_id)
	var candidates := GameData.heroes.filter(func(h): return h.id != first.id)
	var second: Dictionary = candidates.pick_random() if debug_hero_2_id.is_empty() else _hero(debug_hero_2_id)
	if _network:
		first = _hero(NetworkManager.host_hero_id)
		second = _hero(NetworkManager.guest_hero_id)
	state = BattleSetup.create_game_state(first, second, 0, NetworkManager.match_seed if _network else -1)
	_local = state.get_player(NetworkManager.local_player_id if _network else "player_1")
	_enemy = state.get_opponent_of(_local.player_id)
	_local.display_name = _nickname(NetworkManager.local_player_id if _network else "player_1",
		_local.hero.hero_name)
	_enemy.display_name = _nickname(NetworkManager.local_player_id if _network else "player_2",
		_enemy.hero.hero_name)
	turn_manager = TurnManager.new(state)
	effect_queue = EffectQueue.new(state)

## В бою показываем ник игрока, а герой остаётся подписью карт.
func _nickname(player_id: String, fallback: String) -> String:
	if _network:
		var nick := NetworkManager.nickname_for(player_id)
		return nick if not nick.is_empty() else fallback
	if player_id == _local.player_id and not Profile.nickname.is_empty():
		return Profile.nickname
	return fallback

func _hero(id: String) -> Dictionary:
	for h in GameData.heroes:
		if h.id == id: return h
	return GameData.heroes[0]

func _build_overlay() -> void:
	animator = BattleAnimator.new()
	add_child(animator)
	animator.flash_requested.connect(func(): table.flash())
	animator.slam.connect(_shake)
	enemy_card_popup = EnemyCardPopup.new()
	add_child(enemy_card_popup)
	hover_preview = CardHoverPreview.new()
	add_child(hover_preview)
	targeting_arrow = TargetingArrow.new()
	add_child(targeting_arrow)
	_turn_glow = BattleArt.glow(self,Rect2(1397,444,274,175),Color("deff6399"))
	move_child(_turn_glow, end_turn_button.get_index())
	BattleArt.button(end_turn_button,22,true)
	_turn = BattleArt.label(self, "", Rect2(491, 64, 206, 39), 23, Color("ffdda2"))
	_hint = BattleArt.label(self, "", Rect2(355,693,1170,40), 25, Color("ffe48e"),7)
	_hint.z_index = 990
	var book := Button.new()
	book.text = "История"
	book.position = Vector2(55,501)
	book.size = Vector2(167,64)
	add_child(book)
	BattleArt.button(book,22)
	book.pressed.connect(func(): _log_panel.visible = not _log_panel.visible)
	_log_panel = Panel.new()
	_log_panel.z_index = 1350
	_log_panel.position = Vector2(32,146)
	_log_panel.size = Vector2(406,350)
	var style := GameData.create_button_stylebox(Color("19131bf8"),Color("936e48"),3)
	style.shadow_size = 20
	style.shadow_color = Color("0d0716ad")
	_log_panel.add_theme_stylebox_override("panel",style)
	add_child(_log_panel)
	_history = RichTextLabel.new()
	_history.position = Vector2(18,16)
	_history.size = Vector2(370,321)
	_history.scroll_following = true
	_history.add_theme_font_size_override("normal_font_size",18)
	_history.add_theme_color_override("default_color",Color("f1dabc"))
	_log_panel.add_child(_history)
	_log_panel.hide()
	_record("%s против %s" % [_local.display_name,_enemy.display_name])

func _show_mulligan() -> void:
	state.current_phase = GameState.Phase.MULLIGAN
	_choices = BattleChoices.new()
	add_child(_choices)
	_choices.present(_local.hand, true)
	_choices.confirmed.connect(_finish_mulligan)

func _finish_mulligan(selected: Array[CardInstance] = []) -> void:
	if state.current_phase != GameState.Phase.MULLIGAN: return
	_choices.queue_free()
	_choices = null
	DeckSystem.mulligan(_local, selected, state.rng)
	var replace := _enemy.hand.filter(func(c): return c.current_cost >= 4)
	DeckSystem.mulligan(_enemy, replace, state.rng)
	turn_manager.start_battle()

func _connect_input() -> void:
	end_turn_button.pressed.connect(_end_turn)
	player_hand_view.card_clicked.connect(_click_card)
	player_hand_view.card_hovered.connect(_preview)
	player_hand_view.card_unhovered.connect(_hide_preview)
	player_hand_view.card_drag_started.connect(_drag_card)
	player_hand_view.card_drag_moved.connect(func(_card,point): _move_arrow(point))
	player_hand_view.card_drag_ended.connect(_drop_card)
	for view in [player_board_view,enemy_board_view]:
		view.minion_clicked.connect(_click_character)
		view.minion_hovered.connect(_preview)
		view.minion_unhovered.connect(_hide_preview)
	player_board_view.minion_attack_drag_started.connect(_start_attack)
	player_board_view.minion_attack_drag_moved.connect(func(_m,point): _move_arrow(point))
	player_board_view.minion_attack_drag_ended.connect(func(_m,point): _drop_target(point))
	for node in [player_hero_node,enemy_hero_node]:
		node.gui_input.connect(_hero_input.bind(node))
	player_power_node.power_clicked.connect(_start_power)
	player_power_node.power_drag_started.connect(_start_power)
	player_power_node.power_drag_moved.connect(func(_h,point): _move_arrow(point))
	player_power_node.power_drag_ended.connect(func(_h,point): _drop_target(point))

func _preview(card: CardInstance, point: Vector2) -> void:
	if targeting_arrow.visible or _drag or _choices: return
	hover_preview.show_card(card, point-global_position)

func _hide_preview(_card) -> void:
	hover_preview.hide_preview()

func _click_card(card: CardInstance) -> void:
	if card == _pending:
		_cancel()
		return
	if not _begin_card(card, false): return
	if not targeting_arrow.visible:
		_submit(BattleCommands.command("play_card", null, card))

func _drag_card(card: CardInstance) -> void:
	if _begin_card(card, true):
		player_hand_view.nodes[card.instance_id].aiming = targeting_arrow.visible

func _begin_card(card: CardInstance, drag: bool) -> bool:
	_cancel()
	var error := PlaySystem.play_error(state,_local,card)
	if not error.is_empty():
		_notify(error)
		return false
	_pending = card
	_drag = drag
	player_hand_view.mark_selected(card.instance_id)
	if PlaySystem.needs_target(state,_local,card):
		var node: HandCardNode = player_hand_view.nodes[card.instance_id]
		_aim_at(state.targets_for(_local,card.data.target_filter), _center(node))
	elif drag:
		_notify("Перетащите карту на поле")
	return true

func _drop_card(card: CardInstance, point: Vector2) -> void:
	if not _drag or _pending != card: return
	if targeting_arrow.visible:
		_drop_target(point)
		return
	if Rect2(342,295,1180,510).has_point(point - global_position):
		_submit(BattleCommands.command("play_card", null, card))
	else: _cancel()

func _start_power(hero: HeroInstance) -> void:
	if _power:
		_cancel()
		return
	_cancel()
	if not state.can_act(_local) or hero != _local.hero: return
	var power := hero.hero_power_data
	if hero.hero_power_used_this_turn:
		_notify("Сила героя уже использована")
		return
	if not _local.can_pay(power.cost):
		_notify("Не хватает маны")
		return
	if power.requires_target and not _local.blind:
		_power = true
		_aim_at(state.targets_for(_local,power.target_filter), _center(player_power_node))
	else: _submit(BattleCommands.command("hero_power"))

func _start_attack(m) -> void:
	_cancel()
	if not state.can_act(_local) or m.owner_id != _local.player_id: return
	_attacker = m
	if _local.blind:
		_submit(BattleCommands.command("attack", null, null, m))
		return
	_aim_at(CombatSystem.legal_targets(state,m), _point(m))

func _hero_input(event: InputEvent, node: HeroPortraitNode) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed: return
	if node.bound_player: _click_character(node.bound_player.hero)

func _click_character(target) -> void:
	if targeting_arrow.visible:
		_commit_target(target)
	elif target.owner_id == _local.player_id and state.can_act(_local):
		_start_attack(target)

func _aim_at(options: Array, origin: Vector2) -> void:
	if options.is_empty():
		_cancel()
		_notify("Нет доступных целей")
		return
	_aim = options
	targeting_arrow.start(origin)
	_notify("Выберите цель   ·   ПКМ для отмены")
	_mark_targets()

func _mark_targets() -> void:
	for view in [player_board_view,enemy_board_view]:
		view.mark_valid_targets(func(m): return m in _aim)
	player_hero_node.mark_valid_target(_local.hero in _aim)
	enemy_hero_node.mark_valid_target(_enemy.hero in _aim)

func _target_at(point: Vector2):
	for view in [player_board_view,enemy_board_view]:
		for node in view.nodes.values():
			if node.get_global_rect().has_point(point): return node.minion
	for node in [player_hero_node,enemy_hero_node]:
		if node.get_global_rect().has_point(point): return node.bound_player.hero
	return null

func _move_arrow(point: Vector2) -> void:
	if not targeting_arrow.visible: return
	var target = _target_at(point)
	targeting_arrow.update_target(point-global_position, 1 if target in _aim else (-1 if target else 0))

func _drop_target(point: Vector2) -> void:
	if not targeting_arrow.visible: return
	_commit_target(_target_at(point))

func _commit_target(target) -> void:
	if target == null or target not in _aim:
		_cancel()
		if target != null: _notify("Неподходящая цель")
		return
	if _attacker:
		_submit(BattleCommands.command("attack", target, null, _attacker))
	elif _pending:
		_submit(BattleCommands.command("play_card", target, _pending))
	elif _power:
		_submit(BattleCommands.command("hero_power", target))

func _input(event: InputEvent) -> void:
	if not state or _finished: return
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed):
		_cancel()
		_log_panel.hide()
		return
	if not targeting_arrow.visible: return
	if event is InputEventMouseMotion: _move_arrow(event.position)
	if _attacker is HeroInstance and event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _target_at(event.position) != _attacker: _drop_target(event.position)

func _cancel() -> void:
	_pending = null
	_power = false
	_drag = false
	_attacker = null
	_aim.clear()
	targeting_arrow.hide()
	hover_preview.hide_preview()
	player_hand_view.clear_selection()
	_mark_targets()
	_hint.text = ""

func _end_turn() -> void:
	if state.can_act(_local): _submit(BattleCommands.command("end_turn"))

func _submit(action: Dictionary) -> void:
	_cancel()
	if _network:
		NetworkManager.dispatch_action(action)
	else:
		_apply(_local.player_id, action)

func _host_action(actor: String, action: Dictionary) -> void:
	if _apply(actor, action): NetworkManager.commit_action(actor, action)

func _apply(actor: String, action: Dictionary) -> bool:
	animator.begin_action()
	_impact_delay = 0.
	_spell_index = 0
	_power_shown = false
	var error := BattleCommands.apply(state, effect_queue, turn_manager, actor, action)
	if not error.is_empty():
		if actor == _local.player_id: _notify(error)
		return false
	_refresh_all_ui()
	return true

func _run_bot_turn() -> void:
	if _bot_running: return
	_bot_running = true
	await get_tree().create_timer(.76).timeout
	while not state.is_game_over() and state.get_active_player() == _enemy:
		var action := BotAI.next_command(state, _enemy)
		if not _apply(_enemy.player_id,action):
			push_warning("Не удалось выполнить команду бота %s" % action)
			break
		if state.get_active_player() != _enemy or state.is_game_over(): break
		await get_tree().create_timer(maxf(.68, maxf(_impact_delay, animator.last_impact) + .41)).timeout
	_bot_running = false

func _refresh_all_ui() -> void:
	var my_turn := state.can_act(_local)
	player_hand_view.bind(_local)
	enemy_hand_view.bind(_enemy)
	player_hand_view.update_playable_states(func(card): return PlaySystem.play_error(state,_local,card).is_empty())
	player_board_view.bind(_local)
	enemy_board_view.bind(_enemy)
	for node in player_board_view.nodes.values():
		node.mark_can_attack(my_turn and not CombatSystem.legal_targets(state,node.minion).is_empty())
	player_hero_node.bind(_local, true, my_turn)
	enemy_hero_node.bind(_enemy, false, false)
	player_power_node.bind(_local, my_turn, true)
	enemy_power_node.bind(_enemy, state.can_act(_enemy), false)
	$PlayerDeck.update_count(_local.deck.size())
	$EnemyDeck.update_count(_enemy.deck.size())
	$PlayerManaTray.update_mana(_local)
	$EnemyManaTray.update_mana(_enemy)
	_turn.text = "Ход   %d" % state.turn_number if state.turn_number > 0 else "Раздача"
	_update_end_turn()
	table.set_terrain(state.board_theme)
	if state.current_phase == GameState.Phase.MAIN:
		if not state.discover_options.is_empty() and state.get_active_player() == _local:
			if not _choices:
				_choices = BattleChoices.new()
				add_child(_choices)
				_choices.present(state.discover_options,false)
				_choices.discovered.connect(func(card): _submit(BattleCommands.command("discover",null,card)))
		elif _choices:
			_choices.queue_free()
			_choices = null

## Три состояния кнопки хода:
## 1) твой ход — обычная; 2) твой ход и делать нечего — зелёная подсказка;
## 3) ход соперника — серая и некликабельная.
func _update_end_turn() -> void:
	if state.is_game_over():
		end_turn_button.disabled = true
		end_turn_button.text = "Финал"
		BattleArt.set_button_tint(end_turn_button, Color(.92,.88,.86))
		_turn_glow.visible = false
		return
	if state.current_phase == GameState.Phase.MULLIGAN:
		end_turn_button.disabled = true
		end_turn_button.text = "Раздача"
		BattleArt.set_button_tint(end_turn_button, Color(.92,.88,.86))
		_turn_glow.visible = false
		return
	if not state.can_act(_local):
		end_turn_button.disabled = true
		end_turn_button.text = "Ход противника"
		BattleArt.set_button_tint(end_turn_button, Color(.80,.76,.74))
		_turn_glow.visible = false
		return
	end_turn_button.disabled = false
	end_turn_button.text = "Закончить ход"
	var idle := not _has_available_action()
	BattleArt.set_button_tint(end_turn_button, Color("7ce85a") if idle else Color.WHITE)
	_turn_glow.visible = true
	_turn_glow.modulate = Color("9dff6b99") if idle else Color("deff6399")

## Короткая тряска экрана в момент удара легендарной карты о стол.
func _shake(strength := 10., time := .30) -> void:
	if _shake_tween and _shake_tween.is_valid(): _shake_tween.kill()
	var home := position
	var steps := 7
	_shake_tween = create_tween()
	for i in range(steps):
		var falloff := 1. - float(i) / float(steps)
		var offset := Vector2(randf_range(-1., 1.), randf_range(-1., 1.)) * strength * falloff
		_shake_tween.tween_property(self, "position", home + offset, time / float(steps + 1))
	_shake_tween.tween_property(self, "position", home, time / float(steps + 1))

## Есть ли хоть одно доступное действие: карта, которую можно разыграть,
## или существо, которое может атаковать.
func _has_available_action() -> bool:
	if state.current_phase != GameState.Phase.MAIN: return false
	for card in _local.hand:
		if PlaySystem.play_error(state, _local, card).is_empty(): return true
	for m in _local.board:
		if not CombatSystem.legal_targets(state, m).is_empty(): return true
	return false

func _record(line: String) -> void:
	_history.append_text(line + "\n")

func _notify(message: String, duration := 2.25) -> void:
	if _hint_tween: _hint_tween.kill()
	_hint.modulate.a = 1.
	_hint.text = message
	_hint_tween = create_tween()
	_hint_tween.tween_interval(duration)
	_hint_tween.tween_property(_hint, "modulate:a", 0., .28)

func _node(target) -> Control:
	if target is HeroInstance: return player_hero_node if target == _local.hero else enemy_hero_node
	if target is MinionInstance:
		for view in [player_board_view,enemy_board_view]:
			if target.instance_id in view.nodes: return view.nodes[target.instance_id]
	return null

func _center(node: Control) -> Vector2:
	return node.get_global_transform() * (node.size*.5) - global_position

func _point(target) -> Vector2:
	var node := _node(target)
	if node: return _center(node)
	if target is MinionInstance:
		var view := player_board_view if target.owner_id == _local.player_id else enemy_board_view
		var board := state.get_player(target.owner_id).board
		return view.position + view.slot(board.size(),maxi(0,board.find(target)))
	if target is CardInstance: return _point(state.get_player(target.owner_id).hero)
	return Vector2(944,540)

func _name_of(character) -> String:
	if character is HeroInstance: return character.hero_name
	return character.data.card_name if character is CardInstance else ""

func _owner(pid: String) -> String:
	return "Вы" if pid == _local.player_id else "Соперник"

func _connect_events() -> void:
	BattleEvents.turn_started.connect(_on_turn_started)
	BattleEvents.card_played.connect(_on_played)
	BattleEvents.spell_cast.connect(_on_spell)
	BattleEvents.hero_power_used.connect(_on_power)
	BattleEvents.minion_attacked.connect(_on_attack)
	BattleEvents.damage_dealt.connect(_on_damage)
	BattleEvents.healing_done.connect(_on_heal)
	BattleEvents.minion_died.connect(_on_death)
	BattleEvents.minion_summoned.connect(_on_summon)
	BattleEvents.secret_triggered.connect(_on_secret)
	BattleEvents.hero_changed.connect(_on_transform)
	BattleEvents.animation_requested.connect(_on_animation)
	BattleEvents.minion_stats_changed.connect(_on_stats)
	BattleEvents.minion_silenced.connect(func(m): animator.burst(_point(m),Color("b3adc2"),90.,13,_impact_delay))
	BattleEvents.armor_changed.connect(func(hero,_value): animator.burst(_point(hero),BattleAnimator.FROST,96.,10,_impact_delay))
	BattleEvents.card_discarded.connect(_on_discard)
	BattleEvents.card_drawn.connect(_on_draw)
	BattleEvents.fatigue_damage.connect(func(id,amount): _record("%s · усталость −%d" % [_owner(id),amount]))
	BattleEvents.battle_ended.connect(_on_ended)

func _on_turn_started(pid: String, turn: int) -> void:
	var mine := pid == _local.player_id
	_record("────  Ход %d  ·  %s  ────" % [turn, _owner(pid)])
	_refresh_all_ui()
	_notify("Ваш ход" if mine else "Ход соперника",1.25)
	if turn > 1: AudioManager.play_sfx("end_turn", -5.)
	if not mine and not _network: _run_bot_turn.call_deferred()

func _on_draw(pid: String, card: CardInstance) -> void:
	if state.current_phase == GameState.Phase.MULLIGAN: return
	_record("Вы взяли «%s»" % card.data.card_name if pid == _local.player_id else "Соперник взял карту")
	var local := pid == _local.player_id
	var deck: Control = $PlayerDeck if local else $EnemyDeck
	var hand := player_hand_view if local else enemy_hand_view
	var count := state.get_player(pid).hand.size()
	var dest := hand.position + hand.card_center(count, count-1)
	var back := BattleArt.picture(animator, BattleArt.ui("card_back"), Rect2(_center(deck)-Vector2(51,73), Vector2(102,146)))
	back.pivot_offset = back.size*.5
	var tw := back.create_tween().set_parallel(true)
	tw.tween_property(back,"position",dest-back.pivot_offset,.37).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(back,"rotation",-.48 if local else .44,.34)
	tw.tween_property(back,"modulate:a",0.,.15).set_delay(.22)
	tw.chain().tween_callback(back.queue_free)

func _on_discard(pid: String, card: CardInstance, reason: String) -> void:
	var what := "Сгорела" if reason in ["expired","hand_full"] else "Сброшена"
	_record("%s · %s" % [_owner(pid),what + " «" + card.data.card_name + "»" if pid == _local.player_id else "потеря карты"])
	var hand := player_hand_view if pid == _local.player_id else enemy_hand_view
	var node: Control = hand.nodes.get(card.instance_id)
	if reason in ["expired","hand_full"] and pid == _local.player_id:
		# Перебор руки: карта вспыхивает справа внизу, пепел улетает вверх.
		animator.burn(card, _impact_delay + .10)
		AudioManager.play_sfx("burn", -3.)
	else:
		animator.burst(_center(node) if node else _center(hand), Color("ff7937"), 78., 15, _impact_delay)

func _on_played(pid: String, card: CardInstance, target) -> void:
	var hidden: bool = pid != _local.player_id and card.data is SpellCardData and card.data.is_secret
	var title := "Секрет" if hidden else "«%s»" % card.data.card_name
	_record("%s · %s" % [_owner(pid),title])
	var view := player_hand_view if pid == _local.player_id else enemy_hand_view
	var hand: Control = view.nodes.get(card.instance_id)
	var dest := _point(target)
	if target == null and card is MinionInstance:
		var board := player_board_view if pid == _local.player_id else enemy_board_view
		var n := state.get_player(pid).board.size()
		dest = board.position + board.slot(n+1,n)
	if card is WeaponInstance or card is HeroCardInstance: dest = _point(state.get_player(pid).hero)
	animator.play(card, _center(hand) if hand else _center(view),dest,hidden)
	_impact_delay = .23
	if pid == _enemy.player_id:
		_notify("Соперник разыграл " + title, 1.1)
		# Крупная копия карты у правого края. Не модалка, показ идёт очередью.
		enemy_card_popup.enqueue(card, hidden)
	AudioManager.play_card(card.data.id)

func _on_spell(pid: String, card: CardInstance, target) -> void:
	var secret: bool = card.data.is_secret
	var color: Color = BattleAnimator.LILAC if secret else BattleAnimator.SCHOOL.get(card.data.spell_school,BattleAnimator.GOLD)
	_impact_delay = .21 + _spell_index*.15
	_spell_index += 1
	var source := _point(state.get_player(pid).hero)
	var dest := _point(target) if target else (source if secret else Vector2(944,540))
	if _spell_index > 1:
		var title := "Секрет" if secret and pid == _enemy.player_id else card.data.card_name
		_record("  ↳ " + title)
		animator.after(_impact_delay, _notify.bind(title, .58))
	if target:
		# Снаряд от источника к цели; число урона появится в момент прилёта.
		_impact_delay += animator.shoot(source, dest, color, 0., {"size": 54.})
		animator.burst(dest, color, 94., 23, _impact_delay)
	else:
		# Массовое заклинание: снаряды к каждой цели запускает _on_damage.
		animator.burst(dest, color, 196. if not secret else 94., 23, _impact_delay)

func _on_power(pid: String, target) -> void:
	var hero := state.get_player(pid).hero
	var power := hero.hero_power_data
	var origin := _center(player_power_node if pid == _local.player_id else enemy_power_node)
	var tint := power.color.lightened(.35)
	var dest := _point(target) if target else _point(state.get_player(pid).hero)
	_record("%s · %s" % [_owner(pid), power.power_name])
	match String(power.id):
		"pablo_power":
			# «Фотосинтез»: зелёное лечение, частицы-листья и мягкое свечение цели.
			_power_shown = true
			animator.ring(origin, Color("7cf05a"), 170., .6)
			_impact_delay = animator.photosynthesis(dest)
		"timoha_power":
			# «Заикание»: слоги оскорбления летят во врага по очереди,
			# каждый — отдельным снарядом с небольшой задержкой.
			_power_shown = true
			var aimed := dest if target else _point(_enemy.hero)
			animator.burst(origin, tint, 72., 10)
			_impact_delay = animator.stutter(origin, aimed)
		_:
			animator.burst(origin, tint, 80., 12)
			_impact_delay = animator.shoot(origin, dest, tint, 0., {"size": 50.}) if target else .19

func _on_attack(attacker, defender) -> void:
	_record("%s → %s" % [_name_of(attacker), _name_of(defender)])
	_impact_delay = animator.attack_lunge(_node(attacker), _point(defender))
	AudioManager.play_sfx("attack", -4.)

func _on_damage(source, target, amount: int) -> void:
	_record("  −%d  %s" % [amount,_name_of(target)])
	var pos := _point(target)
	var hit := animator.impact(pos, amount, false, _impact_delay, _shot_origin(source, pos))
	AudioManager.play_sfx("damage", -4.)
	if amount >= 6: animator.after(hit,table.flash)

## Откуда летит снаряд. У заклинаний с целью он уже запущен в _on_spell,
## у массовых — стартует из центра стола, у существ и героев — от них самих.
func _shot_origin(source, target_point: Vector2) -> Vector2:
	if _power_shown: return Vector2.INF
	if source is CardInstance:
		if source.data is SpellCardData:
			return Vector2(944,540) if not source.data.requires_target else Vector2.INF
	if source == null: return Vector2.INF
	var point := _point(source)
	return point if point.distance_to(target_point) > 90. else Vector2.INF

func _on_heal(source, target, amount: int) -> void:
	if amount <= 0: return
	_record("  +%d  %s" % [amount,_name_of(target)])
	var pos := _point(target)
	var origin := Vector2.INF if source == null or source == target else _shot_origin(source, pos)
	animator.impact(pos,amount,true,_impact_delay,origin)
	AudioManager.play_sfx("heal", -5.)

func _on_summon(pid: String, m: MinionInstance, _idx: int) -> void:
	_record("%s · призыв «%s»" % [_owner(pid),m.data.card_name])
	# Ряд обновится в конце команды. Секрет с призывом может сработать
	# раньше, чем придут все сигналы об остальных одновременных смертях.
	# Карта выезжает снизу по центру со свечением по редкости; легендарные
	# получают отдельную анимацию с золотой вспышкой и лучами.
	animator.summon(m, _point(m), _impact_delay)
	AudioManager.play_sfx("legendary" if m.data.is_legendary() else "summon", -3.)

func _on_death(pid: String, m: MinionInstance) -> void:
	_record("  Погибает «%s»" % m.data.card_name)
	hover_preview.hide_preview()
	var view := player_board_view if pid == _local.player_id else enemy_board_view
	var pos := _point(m)
	var node := view.detach(m.instance_id)
	# Выпад продолжается в координатах ряда, пока фигурка исчезает.
	if node: node.z_index = 400
	animator.death(node,pos,_impact_delay+.06)
	AudioManager.play_sfx("death", -2.)

func _on_secret(pid: String, card: CardInstance) -> void:
	var message := "Секрет  ·  " + card.data.card_name
	_record(message)
	_notify(message)
	animator.burst(_point(state.get_player(pid).hero),BattleAnimator.LILAC,174.,38)

func _on_transform(pid: String, data: HeroCardData) -> void:
	table.flash()
	var origin := _point(state.get_player(pid).hero)
	animator.burst(origin,BattleAnimator.GOLD,235.,52,.12)
	for m in state.get_all_minions():
		animator.bolt(origin,_point(m),BattleAnimator.TEAL,.10,true)
	_notify(data.replacement_name)

func _on_stats(m: MinionInstance) -> void:
	animator.burst(_point(m),BattleAnimator.GOLD,70.,9,_impact_delay)

func _on_animation(event: Dictionary) -> void:
	var dest := _point(event.target)
	match event.kind:
		"freeze":
			animator.burst(dest,BattleAnimator.FROST,125.,21,_impact_delay)
		"terrain": table.flash()
		"control", "periodic", "blind", "block_self", "lock_mana", "increase_cost":
			animator.burst(dest,BattleAnimator.LILAC,132.,24,_impact_delay)
		"redirect": animator.bolt(_point(event.source),dest,BattleAnimator.GOLD)
		"shuffle": animator.bolt(dest,_center($PlayerDeck if event.target.owner_id == _local.player_id else $EnemyDeck),BattleAnimator.TEAL,.22)
		_: animator.burst(dest,BattleAnimator.GOLD,112.,18,_impact_delay)

func _on_ended(winner: String) -> void:
	if _finished: return
	_finished = true
	_cancel()
	_refresh_all_ui()
	var result := "draw" if state.is_draw else ("win" if winner == _local.player_id else "loss")
	Profile.record_match(String(_local.hero.hero_id), result)
	var title: String = {"draw": "Ничья", "win": "Победа"}.get(result, "Поражение")
	_record(title)
	await get_tree().create_timer(maxf(.87, maxf(_impact_delay, animator.last_impact) + .55)).timeout
	var overlay := ColorRect.new()
	overlay.color = Color("0c0813bc")
	overlay.size = size
	overlay.z_index = 2250
	add_child(overlay)
	BattleArt.label(overlay,title,Rect2(400,374,1120,129),92,Color("ffdc96"),10)
	BattleArt.label(overlay,"Ходов сыграно   %d" % state.turn_number,Rect2(480,504,960,51),29)
	var menu := Button.new()
	menu.text = "В меню"
	menu.position = Vector2(811,603)
	menu.size = Vector2(298,89)
	BattleArt.button(menu,31,true)
	overlay.add_child(menu)
	menu.pressed.connect(func():
		if _network: NetworkManager.close_room()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	overlay.create_tween().tween_property(overlay, "modulate:a", 1., .42).from(0.)
