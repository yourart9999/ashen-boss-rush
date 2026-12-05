class_name TalismanData
extends Resource
## Data-driven Talisman / Relic definition for Souls-like build customization (max 2 equipped).

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var unlock_shards: int = 0
@export var parry_window_bonus: float = 0.0
@export var parry_posture_mult: float = 1.0
@export var dodge_stamina_mult: float = 1.0
@export var stamina_regen_mult: float = 1.0
@export var guard_damage_reduction_bonus: float = 0.0
@export var guard_stamina_mult: float = 1.0
@export var bleed_buildup_per_hit: float = 0.0
@export var exp_bonus_mult: float = 1.0
@export var luck_bonus: int = 0
@export var lifesteal_on_parry_riposte: int = 0
@export var lore_text: String = ""
