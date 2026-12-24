# =============================================================================
# hero_power_data.gd — Сила героя (Resource)
# =============================================================================
class_name HeroPowerData
extends Resource

@export var id: StringName = ""
@export var power_name: String = ""
@export_multiline var description: String = ""
@export var cost: int = 2

@export_group("Targeting")
@export var requires_target: bool = false
@export var target_filter: TargetDescriptor = null

@export_group("Effects")
@export var effects: Array[Effect] = []

@export_group("Visuals")
@export var icon_path: String = ""
@export var color: Color = Color("#d4af37")
