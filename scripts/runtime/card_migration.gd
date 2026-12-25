# =============================================================================
# card_migration.gd — Конвертация словарей карт в ресурсы
# =============================================================================
class_name CardMigration
extends RefCounted

static func dict_to_card_data(raw: Dictionary) -> CardData:
	var d := raw.duplicate()
	d.merge(CardRules.RULES.get(String(d.get("id", "")), {}))
	match String(d.get("type", "minion")):
		"minion": return _to_minion(d)
		"spell": return _to_spell(d)
		"weapon": return _to_weapon(d)
		"hero_card": return _to_hero_card(d)
		_: return _to_minion(d)

static func _fill_base(c: CardData, d: Dictionary) -> void:
	c.id = StringName(d.get("id", ""))
	c.card_name = String(d.get("name", "???"))
	c.description = String(d.get("description", ""))
	c.cost = int(d.get("cost", 0))
	c.portrait_path = String(d.get("portrait_path", ""))
	c.traits = d.get("traits", [])
	c.requirement = StringName(d.get("requirement", ""))
	c.rarity = _parse_rarity(String(d.get("rarity", "common")))
	c.legendary = bool(d.get("legendary", false)) or c.rarity == CardData.Rarity.LEGENDARY

static func _parse_rarity(s: String) -> CardData.Rarity:
	match s.to_lower():
		"rare": return CardData.Rarity.RARE
		"epic": return CardData.Rarity.EPIC
		"legendary": return CardData.Rarity.LEGENDARY
		_: return CardData.Rarity.COMMON

static func _to_minion(d: Dictionary) -> MinionCardData:
	var m := MinionCardData.new()
	_fill_base(m, d)
	m.base_attack = int(d.get("attack", 1))
	m.base_health = int(d.get("health", 1))
	m.tribe = String(d.get("tribe", "Урод"))
	_apply_keywords(m, d.get("keywords", []))
	m.on_play_effects = _build_effects(d.get("effects", []))
	_apply_targeting(m, d)
	m.deathrattle_effects = _build_effects(d.get("deathrattle", []))
	m.triggers = _build_triggers(d.get("triggers", []))
	return m

static func _apply_keywords(m: MinionCardData, keywords: Array) -> void:
	m.has_taunt = "провокация" in keywords
	m.has_charge = "рывок" in keywords
	m.has_rush = "натиск" in keywords
	m.has_divine_shield = "божественный_щит" in keywords
	m.has_windfury = "неистовство_ветра" in keywords
	m.has_stealth = "маскировка" in keywords
	m.has_poisonous = "яд" in keywords
	m.has_lifesteal = "похищение_жизни" in keywords

static func _to_spell(d: Dictionary) -> SpellCardData:
	var s := SpellCardData.new()
	_fill_base(s, d)
	s.spell_school = String(d.get("spell_school", "Наезд"))
	s.is_secret = "секрет" in d.get("keywords", [])
	s.secret_trigger = String(d.get("secret_trigger", ""))
	s.on_play_effects = _build_effects(d.get("effects", []))
	_apply_targeting(s, d)
	return s

static func _to_weapon(d: Dictionary) -> WeaponCardData:
	var w := WeaponCardData.new()
	_fill_base(w, d)
	w.weapon_attack = int(d.get("attack", d.get("weapon_attack", 1)))
	w.durability = int(d.get("durability", 1))
	w.on_play_effects = _build_effects(d.get("effects", []))
	_apply_targeting(w, d)
	return w

static func _to_hero_card(d: Dictionary) -> HeroCardData:
	var h := HeroCardData.new()
	_fill_base(h, d)
	h.replacement_name = String(d.get("replacement_name", d.get("name", "Новый герой")))
	h.replacement_health = int(d.get("health", 0))
	h.armor_gain = int(d.get("armor", 0))
	h.max_health_bonus = int(d.get("max_health_bonus", 0))
	h.heal_amount = int(d.get("heal_amount", 0))
	h.hero_attack_bonus = int(d.get("hero_attack_bonus", 0))
	h.upkeep_damage = int(d.get("upkeep_damage", 0))
	var power_dict: Dictionary = d.get("new_hero_power", {})
	if not power_dict.is_empty():
		h.replacement_power = HeroPowerFactory.build({"id": String(d.get("id", "hero_card")), "color": Color("#d4af37"), "hero_power": power_dict})
	h.on_play_effects = _build_effects(d.get("effects", []))
	_apply_targeting(h, d)
	return h

static func _descriptor_from_dict(raw: Dictionary) -> TargetDescriptor:
	var td := TargetDescriptor.new()
	td.side = int(raw.get("side", TargetDescriptor.SIDE_ANY))
	td.target_type = int(raw.get("target_type", TargetDescriptor.TYPE_CHARACTER))
	td.exclude_friendly_hero = bool(raw.get("exclude_friendly_hero", false))
	td.requires_taunt = bool(raw.get("requires_taunt", false))
	td.min_attack = int(raw.get("min_attack", -1))
	td.max_attack = int(raw.get("max_attack", -1))
	return td

static func _apply_targeting(card: CardData, raw: Dictionary) -> void:
	card.requires_target = bool(raw.get("requires_target", raw.has("target_filter")))
	var target_data: Dictionary = raw.get("target_filter", {})
	if not target_data.is_empty():
		card.target_filter = _descriptor_from_dict(target_data)

static func _build_triggers(raw_triggers: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for raw in raw_triggers:
		if not (raw is Dictionary): continue
		var trigger: Dictionary = raw.duplicate(true)
		trigger["effects"] = _build_effects(raw.get("effects", []))
		result.append(trigger)
	return result

static func _build_effects(raw_effects: Array) -> Array[Effect]:
	var result: Array[Effect] = []
	for raw in raw_effects:
		if not (raw is Dictionary): continue
		var e: Effect = null
		match String(raw.get("op", "")):
			"damage":
				e = EffectDealDamage.new()
				e.amount = int(raw.get("amount", 1))
				e.random_target = bool(raw.get("random", false))
				e.hit_all = bool(raw.get("all", false))
				e.target_count = int(raw.get("target_count", 1))
			"heal":
				e = EffectHeal.new()
				e.amount = int(raw.get("amount", 1))
				e.heal_all_friendly = bool(raw.get("all_friendly", false))
				e.heal_friendly_hero = bool(raw.get("friendly_hero", false))
			"buff":
				e = EffectBuff.new()
				e.attack_bonus = int(raw.get("attack", 0))
				e.health_bonus = int(raw.get("health", 0))
				e.grant_taunt = bool(raw.get("taunt", false))
				e.grant_divine_shield = bool(raw.get("divine_shield", false))
				e.grant_windfury = bool(raw.get("windfury", false))
				e.random_friendly_minion = bool(raw.get("random_friendly_minion", false))
			"draw":
				e = EffectDraw.new()
				e.count = int(raw.get("count", 1))
				e.for_opponent = bool(raw.get("for_opponent", false))
			"armor":
				e = EffectGainArmor.new()
				e.amount = int(raw.get("amount", 1))
			"temp_mana":
				e = EffectGainTempMana.new()
				e.amount = int(raw.get("amount", 1))
			"hand_count_damage": e = EffectHandCountDamage.new()
			"destroy": e = EffectDestroy.new()
			"silence": e = EffectSilence.new()
			"summon":
				e = EffectSummon.new()
				e.minion_id = StringName(raw.get("minion_id", ""))
				e.count = int(raw.get("count", 1))
				e.for_opponent = bool(raw.get("for_opponent", false))
			"stutter":
				e = EffectStuttering.new()
				e.damage = int(raw.get("damage", 1))
				e.repeat_chance = float(raw.get("repeat_chance", 0.5))
			"clear": e = EffectClearBoard.new()
			"increase_cost": e = EffectIncreaseEnemyCardCost.new()
			"copy_hand", "discover", "discard", "discount", "generate", "class_cards", "shuffle", "draw_weapon":
				e = EffectCards.new()
			"redirect", "damage_limit", "periodic", "crystals", "block_self", "thorns", "unused_mana", "lock_mana", "steal_mana", "spell_damage", "extra_damage", "blind", "hero_attack":
				e = EffectStatus.new()
			"steal_random", "charm", "stealth", "freeze", "freeze_all", "silence_all", "change_board", "team_buff":
				e = EffectBoard.new()
			"self_damage", "drain", "retaliate", "shots", "duel", "weapon_buff", "permanent_weapon", "lethal_strike":
				e = EffectStrike.new()
			"random_spell", "replay_spell":
				e = EffectCast.new()
			_:
				push_error("Неизвестный эффект: %s" % raw)
				continue
		e.spec = raw
		e.debug_name = String(raw.get("debug_name", ""))
		if raw.has("target") and raw.target is Dictionary:
			e.target_descriptor = _descriptor_from_dict(raw.target)
		result.append(e)
	return result
