# =============================================================================
# hero_power_factory.gd — Создаёт HeroPowerData из Dictionary
# Здесь же — захардкоденные эффекты для каждой силы (на этом этапе).
# Позже мигрируем в .tres-ресурсы.
# =============================================================================
class_name HeroPowerFactory
extends RefCounted

static func build(hero_dict: Dictionary) -> HeroPowerData:
	var hp_dict: Dictionary = hero_dict.get("hero_power", {})
	if hp_dict.is_empty():
		return null

	var data := HeroPowerData.new()
	data.id          = hero_dict.get("id", "") + "_power"
	data.power_name  = hp_dict.get("name", "Сила героя")
	data.description = hp_dict.get("description", "")
	data.cost        = hp_dict.get("cost", 2)
	data.color       = hero_dict.get("color", Color("#d4af37"))

	_attach_effects(data, hero_dict.get("id", ""))
	return data

# ============================================================================
# ЭФФЕКТЫ КОНКРЕТНЫХ ГЕРОЕВ
# ============================================================================
static func _attach_effects(power: HeroPowerData, hero_id: String) -> void:
	match hero_id:
		"matvey":  _build_matvey_power(power)
		"pablo":   _build_pablo_power(power)
		"bogdan":  _build_bogdan_power(power)
		"timoha":  _build_timoha_power(power)
		"oleg":    _build_oleg_power(power)
		"pab_zeleniy": _build_green_power(power)
		"tim_baran": _build_baran_power(power)
		_:
			push_warning("HeroPowerFactory: нет реализации для героя '%s'" % hero_id)

# ===== МАТВЕЙ — «Душним» =====
# Увеличивает стоимость случайной карты в руке противника на 1 (макс 10)
static func _build_matvey_power(power: HeroPowerData) -> void:
	var eff := EffectIncreaseEnemyCardCost.new()
	eff.amount = 1
	eff.debug_name = "Душним: +1 мана"
	var arr: Array[Effect] = [eff]
	power.effects = arr
	power.requires_target = false

# ===== ПАБЛО — «Фотосинтез» =====
# Восстанавливает 2 ед. психики выбранному персонажу
static func _build_pablo_power(power: HeroPowerData) -> void:
	var heal := EffectHeal.new()
	heal.amount = 2
	heal.debug_name = "Фотосинтез: +2 психики"
	var arr: Array[Effect] = [heal]
	power.effects = arr
	power.requires_target = true
	var td := TargetDescriptor.new()
	td.target_type = TargetDescriptor.TYPE_CHARACTER
	power.target_filter = td

# ===== БОГДАН — «Гений фида» =====
# 1 урон существу + оно получает +2 ярости
static func _build_bogdan_power(power: HeroPowerData) -> void:
	var dmg := EffectDealDamage.new()
	dmg.amount = 1
	dmg.debug_name = "Гений фида: 1 урон"

	var buff := EffectBuff.new()
	buff.attack_bonus = 2
	buff.debug_name = "Гений фида: +2 ярости"

	var arr: Array[Effect] = [dmg, buff]
	power.effects = arr
	power.requires_target = true
	var td := TargetDescriptor.new()
	td.target_type = TargetDescriptor.TYPE_MINION   # только миньонам
	power.target_filter = td

# ===== ТИМОХА — «Заикание» =====
# 1 урон случайному противнику. С шансом 50% повторяется.
static func _build_timoha_power(power: HeroPowerData) -> void:
	var eff := EffectStuttering.new()
	eff.debug_name = "Заикание"
	var arr: Array[Effect] = [eff]
	power.effects = arr
	power.requires_target = false

# ===== ОЛЕГ — «Волосы» =====
# +2 брони герою
static func _build_oleg_power(power: HeroPowerData) -> void:
	var eff := EffectGainArmor.new()
	eff.amount = 2
	eff.debug_name = "Волосы: +2 брони"
	var arr: Array[Effect] = [eff]
	power.effects = arr
	power.requires_target = false

static func _build_green_power(power: HeroPowerData) -> void:
	var damage := EffectHandCountDamage.new()
	damage.debug_name = "Пересчёт"
	power.effects = [damage]
	power.requires_target = false

static func _build_baran_power(power: HeroPowerData) -> void:
	var damage := EffectDealDamage.new()
	damage.amount = 3
	damage.debug_name = "Бодаться: 3 урона"
	power.effects = [damage]
	power.requires_target = true
	var descriptor := TargetDescriptor.new()
	descriptor.side = TargetDescriptor.SIDE_ENEMY
	descriptor.target_type = TargetDescriptor.TYPE_CHARACTER
	power.target_filter = descriptor
