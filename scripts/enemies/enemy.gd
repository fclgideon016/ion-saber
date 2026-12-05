class_name Enemy
extends Area2D

const ENEMY_BULLET_SCENE := preload("res://scenes/projectiles/enemy_bullet.tscn")

var data: EnemyData
var hp: float = 1.0
var elite := false
var _dead: bool = false
var _shoot_timer: float = 0.0
var _time: float = 0.0
var _phase: float = 0.0
var _hurt_flash: float = 0.0
var _slow_timer: float = 0.0
var _speed_scale: float = 1.0
var _hover_center_x: float = -1.0
var _hover_time: float = 0.0


func setup(enemy_data: EnemyData, hp_scale: float, speed_scale: float = 1.0, is_elite: bool = false) -> void:
	data = enemy_data
	hp = enemy_data.max_hp * hp_scale * (3.0 if is_elite else 1.0)
	_speed_scale = speed_scale
	elite = is_elite


func _ready() -> void:
	add_to_group("enemies")
	if data == null:
		data = EnemiesDB.get_by_id(&"drone")
		hp = data.max_hp
	_phase = randf() * TAU
	_shoot_timer = data.shoot_cooldown * randf_range(0.5, 1.0)

	var visual_scale := 1.25 if elite else 1.0
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/enemies/%s.svg" % data.sprite)
	sprite.scale = Vector2.ONE * (data.size * 2.0 / 64.0) * visual_scale
	add_child(sprite)

	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = data.size * visual_scale
	collision.shape = circle
	add_child(collision)

	var accent := Accent.new()
	accent.kind = data.id
	accent.color = data.color
	accent.radius = data.size
	accent.elite = elite
	accent.show_behind_parent = true
	add_child(accent)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		if _hurt_flash <= 0.0:
			modulate = Color.WHITE
		else:
			modulate = Color(2.5, 2.5, 2.5) if fmod(_hurt_flash, 0.12) < 0.06 else Color.WHITE

	var speed := data.speed * _speed_scale
	if _slow_timer > 0.0:
		speed *= 0.6 - 0.25 * minf(RunState.get_effect_total(&"slow_power"), 1.0)
		_slow_timer -= delta
	position.y += speed * delta
	position.x += sin(_time * data.sway_frequency + _phase) * data.sway_amplitude * delta
	if data.id == &"boss":
		if _hover_center_x < 0.0 and position.y >= 240.0:
			_hover_center_x = clampf(position.x, 460.0, 820.0)
		if _hover_center_x > 0.0:
			_hover_time += delta
			position.y = 240.0
			var target_x := _hover_center_x + sin(_hover_time * 0.5) * 300.0
			position.x = lerpf(position.x, target_x, 1.0 - exp(-2.0 * delta))

	if data.shoot_cooldown > 0.0:
		_shoot_timer -= delta
		if _shoot_timer <= 0.0:
			_shoot_timer = data.shoot_cooldown
			_shoot()

	if position.y > 780.0:
		queue_free()


func take_damage(amount: float, _source: Node2D = null) -> void:
	if _dead:
		return
	hp -= amount
	_hurt_flash = 0.2
	if RunState.get_effect_total(&"slow_on_hit") > 0.0:
		_slow_timer = 1.5 + 0.5 * RunState.get_effect_total(&"slow_on_hit")
	if hp <= 0.0:
		_die()


func _shoot() -> void:
	match data.shoot_pattern:
		WeaponData.Pattern.STRAIGHT:
			_fire(Vector2.DOWN)
		WeaponData.Pattern.ARC:
			_fire_arc()
		WeaponData.Pattern.RING:
			_fire_ring()


func _fire_arc() -> void:
	var count := maxi(data.bullet_count, 1)
	for i in count:
		var t := 0.5 if count == 1 else float(i) / float(count - 1)
		var angle_deg := 90.0 + lerpf(-data.arc_spread_degrees / 2.0, data.arc_spread_degrees / 2.0, t)
		_fire(Vector2.from_angle(deg_to_rad(angle_deg)))


func _fire_ring() -> void:
	var count := maxi(data.bullet_count, 1)
	for i in count:
		_fire(Vector2.from_angle(TAU * float(i) / float(count)))


func _fire(direction: Vector2) -> void:
	var bullet := ENEMY_BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position
	bullet.setup(direction, data.bullet_speed, data.bullet_damage, false)


class Accent extends Node2D:
	var kind: StringName
	var color: Color
	var radius: float = 10.0
	var elite := false


	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius * 1.15, Color(color.r, color.g, color.b, 0.25))
		if elite:
			draw_arc(Vector2.ZERO, radius * 1.55, 0.0, TAU, 32, Color(1.0, 0.85, 0.3, 0.9), 3.0)
			draw_arc(Vector2.ZERO, radius * 1.85, 0.0, TAU, 32, Color(1.0, 0.85, 0.3, 0.35), 1.5)
		match kind:
			&"drone":
				draw_line(Vector2(-radius * 0.9, -radius * 0.3), Vector2(-radius * 1.35, radius * 0.6), color, 2.0)
				draw_line(Vector2(radius * 0.9, -radius * 0.3), Vector2(radius * 1.35, radius * 0.6), color, 2.0)
				draw_circle(Vector2(0, -radius * 0.95), 2.5, color)
			&"shooter":
				draw_line(Vector2(-radius * 0.4, radius * 0.4), Vector2(-radius * 0.4, radius * 1.2), color, 2.5)
				draw_line(Vector2(radius * 0.4, radius * 0.4), Vector2(radius * 0.4, radius * 1.2), color, 2.5)
				draw_circle(Vector2(0, -radius * 0.8), 3.0, color)
			&"cruiser":
				var points: Array[Vector2] = []
				for i in 6:
					points.append(Vector2.from_angle(TAU * float(i) / 6.0 + PI / 6.0) * (radius * 1.3))
				for i in 6:
					draw_line(points[i], points[(i + 1) % 6], color, 2.0)
				draw_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 24, Color(color, 0.6), 1.5)


func _die() -> void:
	_dead = true
	var credits := randi_range(data.credits_min, data.credits_max)
	if elite:
		credits = roundi(float(credits) * 1.5)
	Events.enemy_killed.emit(global_position, credits)
	queue_free()
