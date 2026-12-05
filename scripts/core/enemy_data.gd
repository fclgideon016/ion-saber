class_name EnemyData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var sprite: String = "drone"
@export var max_hp: float = 5.0
@export var speed: float = 100.0
@export var contact_damage: float = 3.0
@export var credits_min: int = 1
@export var credits_max: int = 2
@export var size: float = 15.0
@export var color: Color = Color(0.5, 0.8, 0.5)
@export var sway_amplitude: float = 20.0
@export var sway_frequency: float = 1.5
@export var shoot_cooldown: float = 0.0
@export var shoot_pattern: int = WeaponData.Pattern.STRAIGHT
@export var bullet_count: int = 1
@export var arc_spread_degrees: float = 55.0
@export var bullet_damage: float = 4.0
@export var bullet_speed: float = 240.0
