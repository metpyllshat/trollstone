# Контракты карт. Русский текст можно изменять независимо от механики.
# Поля effects, triggers и deathrattle из GameData имеют приоритет над этой таблицей.
class_name CardRules
extends RefCounted

const MINION := {"target_type": TargetDescriptor.TYPE_MINION}
const ENEMY_MINION := {"target_type": TargetDescriptor.TYPE_MINION, "side": TargetDescriptor.SIDE_ENEMY}
const ALLY_MINION := {"target_type": TargetDescriptor.TYPE_MINION, "side": TargetDescriptor.SIDE_FRIENDLY}
const ENEMY := {"side": TargetDescriptor.SIDE_ENEMY}
const ENEMY_HERO := {"target_type": TargetDescriptor.TYPE_HERO, "side": TargetDescriptor.SIDE_ENEMY}
const CHARACTER := {"target_type": TargetDescriptor.TYPE_CHARACTER}
const HEAL_SIX := {"op": "heal", "amount": 6, "friendly_hero": true}
const DRAW_TWO := {"op": "draw", "count": 2}
const PULSE := {"op": "damage", "amount": 1, "target": ENEMY, "all": true}

# Эти карты создаются эффектами. В стартовые колоды и пул случайных классовых карт они не входят.
const TOKENS := [
	{"id": "n_moneta", "type": "spell", "name": "Монета", "cost": 0,
		"description": "Даёт 1 временный кристалл маны в этом ходу.", "effects": [{"op": "temp_mana"}]},
	{"id": "pab_stone", "type": "spell", "name": "Булыжник", "cost": 0,
		"description": "Наносит 1 ед. урона.", "target_filter": CHARACTER, "effects": [{"op": "damage"}]},
	{"id": "bog_palych", "type": "minion", "name": "Палыч", "cost": 4, "attack": 3, "health": 3,
		"description": "Провокация. Все ваши существа получают +1/+1.", "keywords": ["провокация"], "traits": ["team_aura"]},
	{"id": "bog_cat", "type": "minion", "name": "Беля", "cost": 3, "attack": 3, "health": 2, "tribe": "Зверь",
		"description": "Рывок. После атаки возвращается в колоду.", "keywords": ["рывок"], "traits": ["shuffle_after_attack"]},
	{"id": "bog_rooster", "type": "minion", "name": "Петух", "cost": 3, "attack": 4, "health": 2, "tribe": "Зверь",
		"description": "Неистовство ветра.", "keywords": ["неистовство_ветра"]},
	{"id": "bog_cone", "type": "minion", "name": "Шишка", "cost": 4, "attack": 4, "health": 4,
		"description": "Провокация.", "keywords": ["провокация"]},
	{"id": "bog_centaur", "type": "minion", "name": "Кентавр", "cost": 3, "attack": 2, "health": 4,
		"description": "Замораживает того, кого атакует.", "traits": ["freeze_attack"]},
	{"id": "bog_shadow", "type": "minion", "name": "Теневой клон", "cost": 1, "attack": 1, "health": 1},
	{"id": "bog_tank", "type": "minion", "name": "Т-34", "cost": 3, "attack": 3, "health": 2, "tribe": "Механизм",
		"description": "Натиск.", "keywords": ["натиск"]},
	{"id": "tim_book", "type": "minion", "name": "Книга", "cost": 2, "attack": 0, "health": 2,
		"description": "В начале вашего хода наносит 1 ед. урона вашему герою.",
		"triggers": [{"event": "turn_start", "owner_turn_only": true, "effects": [{"op": "self_damage", "amount": 1}]}]},
	{"id": "ole_ak", "type": "weapon", "name": "АК-74", "cost": 4, "attack": 2, "durability": 3,
		"description": "Ваш герой неуязвим во время атаки.", "traits": ["immune_on_attack"]},
	{"id": "ole_junior", "type": "minion", "name": "Младшая сестра", "cost": 2, "attack": 2, "health": 2,
		"description": "Если Средняя сестра погибает, получает +2 к ярости.", "traits": ["sister", "junior"]},
	{"id": "ole_middle", "type": "minion", "name": "Средняя сестра", "cost": 3, "attack": 3, "health": 3,
		"description": "Если Младшая сестра погибает, получает +2 к ярости.", "traits": ["sister", "middle"]},
	{"id": "ole_friend", "type": "minion", "name": "Собутыльник", "cost": 1, "attack": 1, "health": 1}
]

const RULES := {
	"n_raigebaiter": {"triggers": [{"event": "turn_start", "effects": [
		{"op": "damage", "amount": 1, "all": true, "target": ENEMY_MINION}]}]},
	"n_shablony": {"effects": [DRAW_TWO]},
	"n_harchok": {"target_filter": MINION, "effects": [{"op": "damage", "amount": 3}]},
	"n_pampers": {"effects": [{"op": "armor", "amount": 3}, {"op": "draw"}]},
	"n_pizza": {"target_filter": MINION, "effects": [{"op": "buff", "attack": 2, "health": 2}]},
	"n_shkolnik": {"target_filter": ENEMY_MINION, "effects": [{"op": "damage"}]},
	"n_hueta": {"deathrattle": [{"op": "draw"}]},

	"mat_vilka": {"target_filter": MINION, "effects": [{"op": "damage", "amount": 2},
		{"op": "draw", "count": 2, "if_friendly": true}]},
	"mat_kinut": {"target_filter": MINION, "effects": [{"op": "redirect"}]},
	"mat_kadyk": {"target_filter": {"exclude_friendly_hero": true},
		"effects": [{"op": "damage"}, {"op": "silence", "block_hero": true}]},
	"mat_nerd": {"triggers": [{"event": "turn_end", "owner_turn_only": true, "effects": [{"op": "increase_cost"}]}]},
	"mat_micro": {"effects": [PULSE, PULSE, PULSE]},
	"mat_neuroset": {"effects": [{"op": "copy_hand", "count": 2, "steal_below": 15}]},
	"mat_socio": {"effects": [{"op": "damage_limit", "amount": 1}, {"op": "draw"}]},
	"mat_travma": {"effects": [{"op": "damage", "amount": 3, "random": true, "target_count": 3, "target": ENEMY}]},
	"mat_saper": {"secret_trigger": "character_attacked"},
	"mat_ulybka": {"requirement": "steal", "effects": [{"op": "steal_random"}]},
	"mat_kampus": {"target_filter": MINION, "effects": [{"op": "periodic", "amount": 2}]},
	"mat_gorshok": {"secret_trigger": "hero_damaged"},
	"mat_kasha": {"effects": [HEAL_SIX, {"op": "damage", "amount": 1, "all": true, "target": ALLY_MINION}]},
	"mat_babka": {"effects": [{"op": "crystals", "amount": 2, "empty": true}]},
	"mat_svat": {"requirement": "enemy_minion", "effects": [{"op": "destroy", "random_enemy": true}]},
	"mat_dasha": {"traits": ["discard_when_damaged"]},
	"mat_passiv": {"secret_trigger": "enemy_spell_copy"},
	"mat_matanaliz": {"requirement": "spell_in_deck", "effects": [{"op": "discover", "count": 3}]},

	"pab_rostok": {"triggers": [{"event": "turn_end", "owner_turn_only": true,
		"effects": [{"op": "heal", "amount": 1, "all_friendly": true}]}]},
	"pab_nipooon": {"secret_trigger": "enemy_minion_damage"},
	"pab_chivooo": {"secret_trigger": "enemy_spell_counter"},
	"pab_taksa": {"traits": ["spell_tax"]},
	"pab_kaktus": {"effects": [{"op": "thorns", "amount": 5}]},
	"pab_kubok": {"target_filter": CHARACTER, "traits": ["echo"], "effects": [{"op": "damage", "amount": 3}]},
	"pab_arifmetika": {"effects": [{"op": "unused_mana"}]},
	"pab_vikl_micro": {"effects": [HEAL_SIX, {"op": "block_self"}]},
	"pab_matadora": {"effects": [{"op": "damage", "amount": 5, "all": true, "target": ENEMY}, {"op": "freeze_all"}]},
	"pab_dobrota": {"effects": [{"op": "discard"}]},
	"pab_vsmysle": {"effects": [{"op": "discount", "amount": 1}]},
	"pab_murino": {"effects": [{"op": "crystals", "amount": 2}]},
	"pab_zeleniy": {"effects": [{"op": "clear"}, {"op": "heal", "amount": 15, "friendly_hero": true}]},
	"pab_minecrafter": {"triggers": [{"event": "turn_end", "owner_turn_only": true,
		"effects": [{"op": "generate", "id": "pab_stone"}]}]},

	"bog_smert_otca": {"effects": [DRAW_TWO, {"op": "self_damage", "amount": 3}]},
	"bog_chipsy": {"requirement": "space", "effects": [{"op": "summon", "minion_id": "bog_palych"}]},
	"bog_belya": {"requirement": "space", "effects": [{"op": "summon", "minion_id": "bog_cat"}]},
	"bog_0days": {"effects": [{"op": "stealth"}]},
	"bog_punk": {"target_filter": MINION, "effects": [{"op": "buff", "attack": -2}]},
	"bog_antimag": {"effects": [{"op": "damage", "scale": "enemy_spells", "all": true, "target": ENEMY_HERO}]},
	"bog_nisheta": {"effects": [{"op": "lock_mana", "amount": 1}]},
	"bog_lesok": {"requirement": "space", "effects": [
		{"op": "summon", "minion_id": "bog_rooster"}, {"op": "summon", "minion_id": "bog_cone"},
		{"op": "summon", "minion_id": "bog_centaur"}]},
	"bog_fenomen": {"secret_trigger": "enemy_spell_return"},
	"bog_dattebayo": {"requirement": "space", "effects": [
		{"op": "summon", "minion_id": "bog_shadow", "count": 6, "buff_overflow": true}]},
	"bog_borovichi": {"effects": [{"op": "change_board", "theme": "borovichi"}, {"op": "silence_all"},
		{"op": "team_buff", "attack": 1, "health": 1}]},
	"bog_vertolet": {"traits": ["ignore_taunt"], "deathrattle": [{"op": "damage", "amount": 2, "all": true, "target": ENEMY}]},
	"bog_garbes": {"effects": [{"op": "drain", "amount": 1}]},
	"bog_pacany": {"effects": [PULSE, {"op": "team_buff", "health": 1, "include_hero": true}]},
	"bog_cumback": {"secret_trigger": "revive_copy"},
	"bog_edem": {"requirement": "space", "effects": [{"op": "summon", "minion_id": "bog_tank", "count": 2}]},

	"tim_bloknot": {"effects": [{"op": "class_cards", "count": 2, "discount": 1}]},
	"tim_pricel": {"effects": [{"op": "damage", "amount": 6, "random": true, "target": ENEMY}]},
	"tim_anime": {"effects": [{"op": "random_spell", "count": 10}]},
	"tim_spizdil": {"effects": [{"op": "steal_mana", "amount": 2}]},
	"tim_shablonchiki": {"requirement": "previous_spell", "effects": [{"op": "replay_spell"}]},
	"tim_bonya": {"triggers": [{"event": "turn_start", "effects": [{"op": "heal", "amount": 1, "friendly_hero": true}]}],
		"deathrattle": [{"op": "retaliate", "amount": 2}]},
	"tim_ochkarik": {"effects": [{"op": "spell_damage", "amount": 2}]},
	"tim_baran": {"max_health_bonus": 10, "hero_attack_bonus": 6, "upkeep_damage": 2},
	"tim_ozaboch": {"target_filter": ENEMY_MINION, "requirement": "space", "effects": [{"op": "charm", "chance": 0.5}]},
	"tim_babka": {"triggers": [{"event": "turn_start", "owner_turn_only": true, "effects": [{"op": "random_spell"}]}]},
	"tim_dilemma": {"requirement": "enemy_space", "effects": [{"op": "summon", "minion_id": "tim_book", "for_opponent": true}]},
	"tim_perekur": {"effects": [{"op": "draw", "count": 2, "discount": 1, "temporary": true}]},
	"tim_dakimakura": {"triggers": [{"event": "turn_end", "owner_turn_only": true,
		"effects": [{"op": "buff", "attack": 1, "health": 1, "random_friendly_minion": true}]}]},
	"tim_zerkalo": {"secret_trigger": "enemy_minion_summoned"},
	"tim_oblako": {"secret_trigger": "enemy_minion_attacks_hero"},

	"ole_sborka": {"effects": [{"op": "shots", "count": 3, "min": 1, "max": 3}, {"op": "shuffle", "id": "ole_ak"}]},
	"ole_butylka": {"effects": [{"op": "self_damage", "amount": 3}, {"op": "weapon_buff", "amount": 3}]},
	"ole_katana": {"traits": ["repair_on_kill"]},
	"ole_jpstyle": {"effects": [{"op": "damage", "scale": "hero_attack", "all": true, "target": ENEMY},
		{"op": "extra_damage", "amount": 1}]},
	"ole_sestra_s": {"traits": ["max_two_damage", "sister"]},
	"ole_sdacha": {"effects": [{"op": "duel"}]},
	"ole_hardcore": {"target_filter": {"target_type": TargetDescriptor.TYPE_MINION, "min_attack": 5}, "effects": [{"op": "destroy"}]},
	"ole_brat_lev": {"deathrattle": [{"op": "hero_attack", "amount": 3}]},
	"ole_pryshi": {"effects": [{"op": "blind"}]},
	"ole_klizma": {"effects": [HEAL_SIX]},
	"ole_slezy": {"target_filter": MINION, "effects": [{"op": "freeze"}]},
	"ole_samurai": {"requirement": "samurai", "effects": [{"op": "permanent_weapon"}]},
	"ole_sestry": {"requirement": "space", "effects": [
		{"op": "summon", "minion_id": "ole_junior"}, {"op": "summon", "minion_id": "ole_middle"}]},
	"ole_mest": {"secret_trigger": "avenge"},
	"ole_nastoika": {"requirement": "weapon", "effects": [{"op": "lethal_strike"}]},
	"ole_figurka": {"effects": [{"op": "draw_weapon"}]},
	"ole_vpiska": {"triggers": [{"event": "turn_end", "owner_turn_only": true,
		"effects": [{"op": "summon", "minion_id": "ole_friend", "count": 2}]}]},
	"ole_uklon": {"secret_trigger": "hero_attacked"}
}
