# =============================================================================
# battle_events.gd — Глобальный event bus боя
# Все системы и UI слушают эти сигналы. Никто не знает друг о друге напрямую.
# =============================================================================
extends Node

# --- Партия ---
signal battle_started(state)            # GameState
signal battle_ended(winner_id: String)  # "player_1" / "player_2" / "draw"

# --- Ходы ---
signal turn_started(player_id: String, turn_number: int)
signal turn_ended(player_id: String)

# --- Мана ---
signal mana_changed(player_id: String, current: int, max: int)

# --- Колода / рука ---
signal hand_changed(player_id: String)
signal card_drawn(player_id: String, card_instance)
signal card_discarded(player_id: String, card_instance, reason: String)
signal hand_overflow(player_id: String, card_instance)  # рука >10
signal fatigue_damage(player_id: String, amount: int)

# --- Розыгрыш ---
signal card_played(player_id: String, card_instance, target)
signal spell_cast(player_id: String, spell_instance, target)

# --- Миньоны ---
signal minion_summoned(player_id: String, minion_instance, board_index: int)
signal minion_died(player_id: String, minion_instance)
signal minion_attacked(attacker, defender)
signal minion_stats_changed(minion_instance)  # после баффов/дебаффов
signal minion_silenced(minion_instance)

# --- Урон / лечение ---
signal damage_dealt(source, target, amount: int)
signal healing_done(source, target, amount: int)
signal armor_changed(hero_instance, new_armor: int)

# --- Герой ---
signal hero_power_used(player_id: String, target)
signal hero_changed(player_id: String, new_hero_data)
signal secret_triggered(player_id: String, secret_instance)

# --- Эффекты ---
signal effect_resolved(effect)
signal trigger_fired(trigger_name: String, source, context: Dictionary)

# --- UI запросы (логика → UI) ---
signal request_target(filter, callback: Callable)
signal request_choice(options: Array, callback: Callable)
signal animation_requested(anim_data: Dictionary)
