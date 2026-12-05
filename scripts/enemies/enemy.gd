class_name Enemy
extends Area2D

const ENEMY_BULLET_SCENE := preload("res://scenes/projectiles/enemy_bullet.tscn")

var data: EnemyData
var hp: float = 1.0
var _dead: bool = false
var _shoot_timer: float = 0.0
var _time: float = 0.0
var _phase: float = 0.0
var _hurt_flash: float = 0.0


func setup(enemy_data: EnemyData, hp_scale: float) -> void:
	data = enemy_data
	hp = enemy_data.max_hp * hp_scale


func _ready() -> void:
	add_to_group("enemies")
	if data == null:
		data = EnemiesDB.get_by_id(&"drone")
		hp = data.max_hp
	_phase = randf() * TAU
	_shoot_timer = data.shoot_cooldown * randf_range(0.5, 1.0)

	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/enemies/%s.svg" % data.sprite)
	sprite.scale = Vector2.ONE * (data.size * 2.0 / 64.0)
	add_child(sprite)

	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = data.size
	collision.shape = circle
	add_child(collision)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		modulate = Color(6, 6, 6) if fmod(_hurt_flash, 0.12) < 0.06 else Color.WHITE

	position.y += data.speed * delta
	position.x += sin(_time * data.sway_frequency + _phase) * data.sway_amplitude * delta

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
	if hp <= 0.0:
		_die()


func _shoot() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player: Node2D = players[0]
	var bullet := ENEMY_BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position
	bullet.setup(player.global_position - global_position, data.bullet_speed, data.bullet_damage, false)


func _die() -> void:
	_dead = true
	var gold := randi_range(data.gold_min, data.gold_max)
	Events.enemy_killed.emit(global_position, gold)
	queue_free()
