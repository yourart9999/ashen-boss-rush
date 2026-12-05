class_name BossData
extends Resource
## Data-driven boss definition supporting 64x64 mini-bosses and 128x128 superbosses.

@export var id: StringName = &""
@export var display_name: String = ""
@export var subtitle: String = ""
@export var tier: int = 1
@export var sprite_size: int = 64
@export var sprite_path: String = "res://assets/sprites/bosses_64/iron_warden.png"
@export var max_hp: int = 260
@export var max_posture: float = 100.0
@export var base_exp: int = 1000
@export var attack_damage: int = 24
@export var move_speed: float = 68.0
@export var attack_range: float = 48.0
@export var has_phase_2: bool = false
@export var signature_move: StringName = &"double_slash"
@export var arena_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var phase2_arena_tint: Color = Color(1.18, 0.62, 0.68, 1.0)
@export var hardcore_condition_id: StringName = &"parry_2"
@export var hardcore_condition_desc: String = "แพร์รี่สำเร็จอย่างน้อย 2 ครั้งในศึกเดียว"
@export var weakness_note: String = "แพ้จังหวะแพร์รี่ต่อเนื่อง"
@export var lore_text: String = ""
@export var crown_shard_id: StringName = &""
@export var is_optional_miniboss: bool = false
@export var guaranteed_first_weapon: StringName = &""
## Array of Dictionaries: [{"weapon_id": &"id", "weight": 40.0}, ...]
@export var drop_table: Array[Dictionary] = []
