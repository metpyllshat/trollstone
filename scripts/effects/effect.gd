# =============================================================================
# effect.gd — Абстрактный эффект (Resource)
# Каждый конкретный эффект — наследник, реализующий execute().
# =============================================================================
class_name Effect
extends Resource

## Описание для лога/отладки
@export var debug_name: String = ""
## Неизменяемые параметры фабрики. Данные конкретного розыгрыша передаются в ctx.
var spec: Dictionary = {}

## Описание цели эффекта (если null — берём цель розыгрыша карты из ctx.target)
@export var target_descriptor: TargetDescriptor = null

# ============================================================================
# КОНТЕКСТ
# ============================================================================
# Эффекты получают контекст-словарь:
# {
#   "source":    CardInstance | MinionInstance | HeroInstance — кто инициатор
#   "target":    CardInstance | MinionInstance | HeroInstance | null — цель
#   "player_id": String — кто разыгрывает
#   "state":     GameState
# }

# ============================================================================
# ПЕРЕОПРЕДЕЛЯЕМЫЕ МЕТОДЫ
# ============================================================================
func can_execute(ctx: Dictionary) -> bool:
	return true

func execute(ctx: Dictionary) -> void:
	push_warning("Effect.execute() не реализован: %s" % debug_name)

# ============================================================================
# ХЕЛПЕРЫ ДЛЯ НАСЛЕДНИКОВ
# ============================================================================
func _get_state(ctx: Dictionary) -> GameState:
	return ctx.get("state", null)

func _get_player(ctx: Dictionary) -> PlayerState:
	var s: GameState = _get_state(ctx)
	if s == null: return null
	return s.get_player(ctx.get("player_id", ""))

func _get_opponent(ctx: Dictionary) -> PlayerState:
	var s: GameState = _get_state(ctx)
	if s == null: return null
	return s.get_opponent_of(ctx.get("player_id", ""))

func _get_target(ctx: Dictionary):
	return ctx.get("target", null)

func _get_source(ctx: Dictionary):
	return ctx.get("source", null)
