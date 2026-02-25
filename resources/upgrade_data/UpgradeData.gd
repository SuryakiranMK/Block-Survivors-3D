# UpgradeData.gd — Resource definition for upgrade cards
# Defines what each upgrade does when selected at level-up.
class_name UpgradeData
extends Resource

enum Category { WEAPON, ENCHANTMENT, CONSUMABLE }
enum Rarity { COMMON, RARE, EPIC }

## Display
@export var name: String = ""
@export var description: String = ""
@export var icon: Texture2D

## Classification
@export var category: Category = Category.WEAPON
@export var rarity: Rarity = Rarity.COMMON

## Selection weight — higher = more likely to appear
@export var weight: float = 10.0

## Leveling
@export var max_level: int = 5
@export var current_level: int = 0

## Stat modifiers (e.g., {"speed": 20, "max_hp": 10, "damage": 5})
@export var stat_modifiers: Dictionary = {}

## For WEAPON category: path to the ability scene to grant
@export var ability_scene: String = ""
## For WEAPON category: the ability data resource
@export var ability_data: AbilityData

## Unique identifier
@export var id: String = ""

## Returns the rarity color for UI display
func get_rarity_color() -> Color:
	match rarity:
		Rarity.COMMON:
			return Color(0.7, 0.7, 0.7)  # Gray
		Rarity.RARE:
			return Color(0.3, 0.5, 1.0)  # Blue
		Rarity.EPIC:
			return Color(0.7, 0.2, 0.9)  # Purple
	return Color.WHITE

## Check if this upgrade can still be leveled
func can_upgrade() -> bool:
	return current_level < max_level
