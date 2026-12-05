class_name WeaponData
extends Resource

enum Pattern { STRAIGHT, ARC, RING }

@export var id: StringName = &""
@export var display_name: String = ""
@export var tier: int = 1
@export var pattern: int = Pattern.STRAIGHT
@export var base_damage: float = 3.0
@export var cooldown: float = 0.5
@export var projectile_count: int = 1
@export var spread_degrees: float = 60.0
@export var projectile_speed: float = 700.0
@export var pierce: int = 0
@export var price: int = 25
@export var color: Color = Color(0.45, 0.9, 1.0)


func pattern_name() -> String:
	match pattern:
		Pattern.STRAIGHT:
			return "Gerade"
		Pattern.ARC:
			return "Bogen"
		_:
			return "Kreis"
