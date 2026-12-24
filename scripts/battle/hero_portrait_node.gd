class_name HeroPortraitNode
extends Control

var bound_player: PlayerState
var _art: TextureRect
var _mat: ShaderMaterial
var _name: Label
var _hp: Label
var _armor: Label
var _attack: Label
var _weapon: TextureRect
var _durability: Label
var _weapon_atk: Label
var _statuses: Label
var _secrets: Array[Label] = []
var _aura: TextureRect
var _ready_attack := false

func _ready() -> void:
	pivot_offset = size*.5
	mouse_filter = MOUSE_FILTER_STOP
	mouse_exited.connect(func():
		if _mat: _mat.set_shader_parameter("tilt", Vector2.ZERO)
	)
	_aura = BattleArt.glow(self, Rect2(-85,-72,320,320), Color.TRANSPARENT)
	_art = BattleArt.picture(self, null, Rect2(Vector2.ZERO, size))
	_hp = BattleArt.badge(self, "health", Rect2(112,115,70,84), 34)
	_armor = BattleArt.badge(self, "armor", Rect2(127,78,56,61), 26)
	_attack = BattleArt.badge(self, "attack", Rect2(-33,129,71,71), 33)
	_name = BattleArt.label(self, "", Rect2(-12,130,172,41), 22)
	var offset := Vector2(-153,59) if name == &"EnemyHero" else Vector2(-154,36)
	_weapon = BattleArt.picture(self, null, Rect2(offset, Vector2(88,88)))
	_weapon.mouse_filter = MOUSE_FILTER_STOP
	_weapon_atk = BattleArt.badge(_weapon, "attack", Rect2(-9,51,50,50), 23)
	_durability = BattleArt.badge(_weapon, "durability", Rect2(50,53,46,49), 23)
	var upper := name == &"EnemyHero"
	_statuses = BattleArt.label(self, "", Rect2(-180,209 if upper else -67,510,30), 19, Color("ffdc83"))
	for i in range(5):
		var node := BattleArt.badge(self, "secret", Rect2(-25,0,41,45), 24)
		node.text = "?"
		node.get_parent().mouse_filter = MOUSE_FILTER_STOP
		_secrets.append(node)

func bind(p: PlayerState, local: bool, active: bool) -> void:
	bound_player = p
	var h := p.hero
	var id := String(h.form_id if h.form_id != &"" else h.hero_id)
	var portrait := ""
	for entry in GameData.heroes:
		if entry.id == id: portrait = entry.get("portrait_path", "")
	_mat = BattleArt.paint(_art, BattleArt.art(id, portrait, h.form_id == &""), 2)
	_mat.set_shader_parameter("frost", float(h.is_frozen))
	_mat.set_shader_parameter("shine", .4 if active else 0.)
	_ready_attack = active and h.attack > 0 and h.attacks_this_turn == 0 and not h.is_frozen
	mark_valid_target(false)
	_name.text = h.hero_name.get_slice(" ", 0) if h.hero_id != &"pablo" else "Пабло"
	if h.form_id != &"": _name.text = "Баран" if h.form_id == &"tim_baran" else "Зелёный"
	_hp.text = str(h.current_health)
	_hp.add_theme_color_override("font_color", Color("ffad9b") if h.current_health < 10 else Color.WHITE)
	_armor.get_parent().visible = h.armor + h.thorn_shield > 0
	_armor.text = str(h.armor + h.thorn_shield)
	_attack.get_parent().visible = h.attack > 0
	_attack.text = str(h.attack)
	_weapon.visible = h.weapon != null
	if h.weapon:
		BattleArt.paint(_weapon, BattleArt.art(h.weapon.data.id, h.weapon.data.portrait_path), 1)
		_durability.text = "∞" if h.weapon.permanent else str(h.weapon.durability)
		_weapon_atk.text = str(h.weapon.attack)
		_weapon.tooltip_text = h.weapon.data.card_name + "\n" + h.weapon.data.description
		if h.weapon.lethal_strike: _weapon.tooltip_text += "\nСледующий удар убьёт существо."
	var flags: PackedStringArray = []
	if h.is_frozen: flags.append("Заморозка")
	if h.thorn_shield: flags.append("Шипы %d" % h.thorn_shield)
	if h.damage_limit: flags.append("Защита")
	if h.redirect_id >= 0: flags.append("Отвод урона")
	if p.spells_blocked: flags.append("Без заклинаний")
	if p.blind: flags.append("Слепота")
	if p.spell_damage: flags.append("Заклинания +%d" % p.spell_damage)
	if h.weapon and h.weapon.lethal_strike: flags.append("Настойка")
	if h.upkeep_damage: flags.append("−%d за ход" % h.upkeep_damage)
	_statuses.text = "   ·   ".join(flags)
	tooltip_text = "%s\nПсихика %d/%d   Броня %d" % [h.hero_name,h.current_health,h.max_health,h.armor]
	for i in range(_secrets.size()):
		var icon: Control = _secrets[i].get_parent()
		icon.visible = i < p.secrets.size()
		if not icon.visible: continue
		var angle := (i - (p.secrets.size()-1)*.5) * .53
		icon.position = Vector2(54+sin(angle)*87,52-cos(angle)*78)
		var secret := p.secrets[i].data
		icon.tooltip_text = secret.card_name + "\n" + secret.description if local else "Секрет соперника"

func mark_valid_target(marked: bool) -> void:
	var color := Color("ff7735") if marked else (Color("adff40") if _ready_attack else Color.TRANSPARENT)
	_aura.modulate = color
	if _mat: _mat.set_shader_parameter("rim", color)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mat:
		_mat.set_shader_parameter("tilt", (event.position / size - Vector2(.5,.5))*2.)
