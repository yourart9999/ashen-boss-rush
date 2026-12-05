class_name WeaponData
extends Resource
## Data-driven weapon definition with rarity, stat scaling, and combat tuning.

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var rarity: Rarity = Rarity.COMMON
@export var base_damage: int = 18
@export var heavy_multiplier: float = 1.75
@export var posture_damage: float = 16.0
@export var stamina_cost: float = 14.0
@export var str_scaling: float = 1.0
@export var dex_scaling: float = 0.6
@export var reach_px: float = 34.0
@export var swing_duration: float = 0.24
@export var slash_color: Color = Color(0.92, 0.94, 1.0, 0.9)
@export var skill_name: String = "Guard Break"
@export var skill_multiplier: float = 2.1
@export var skill_posture_mult: float = 2.2
@export var skill_cooldown: float = 4.5
@export var bleed_buildup: float = 0.0
@export var lore_text: String = ""


func rarity_label() -> String:
	match rarity:
		Rarity.COMMON:
			return "Common"
		Rarity.UNCOMMON:
			return "Uncommon"
		Rarity.RARE:
			return "Rare"
		Rarity.EPIC:
			return "Epic"
		Rarity.LEGENDARY:
			return "Legendary"
	return "Common"


func rarity_color() -> Color:
	match rarity:
		Rarity.COMMON:
			return Color(0.82, 0.84, 0.88)
		Rarity.UNCOMMON:
			return Color(0.42, 0.88, 0.54)
		Rarity.RARE:
			return Color(0.42, 0.68, 1.0)
		Rarity.EPIC:
			return Color(0.76, 0.46, 0.98)
		Rarity.LEGENDARY:
			return Color(1.0, 0.78, 0.28)
	return Color.WHITE
