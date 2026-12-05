class_name Projectile
extends Area2D

var direction: Vector2 = Vector2.UP
var speed: float = 600.0
var damage: float = 1.0
var from_player: bool = true
var pierce_left: int = 0
var lifetime: float = 4.0
var bullet_color: Color = Color(0.45, 0.9, 1.0)
var bullet_radius: float = 5.0
var _recently_hit: Array = []


func setup(p_direction: Vector2, p_speed: float, p_damage: float, p_from_player: bool, p_pierce: int = 0, p_color: Color = Color(0.45, 0.9, 1.0), p_radius: float = 5.0, p_crit: bool = false) -> void:
	direction = p_direction.normalized()
	speed = p_speed
	damage = p_damage
	from_player = p_from_player
	pierce_left = p_pierce
	bullet_color = p_color
	bullet_radius = p_radius * (1.4 if p_crit else 1.0)
	queue_redraw()


func _ready() -> void:
	add_to_group("projectiles")
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if position.x < -40.0 or position.x > 1320.0 or position.y < -40.0 or position.y > 760.0:
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, bullet_radius + 2.5, Color(bullet_color, 0.25))
	draw_circle(Vector2.ZERO, bullet_radius, bullet_color)


func _on_area_entered(area: Area2D) -> void:
	if from_player and area.is_in_group("enemies"):
		_hit_enemy(area)
	elif not from_player and area.is_in_group("player"):
		area.take_damage(damage, self)
		queue_free()


func _hit_enemy(area: Area2D) -> void:
	if area in _recently_hit:
		return
	_recently_hit.append(area)
	area.take_damage(damage, self)
	if pierce_left > 0:
		pierce_left -= 1
	else:
		queue_free()
