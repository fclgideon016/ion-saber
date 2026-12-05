class_name EnemiesDB

static var _enemies: Dictionary = {}


static func get_by_id(id: StringName) -> EnemyData:
	if _enemies.is_empty():
		_build()
	return _enemies[id]


static func _build() -> void:
	var drone := _base(&"drone", "Drohne", "drone")
	drone.max_hp = 5.0
	drone.speed = 105.0
	drone.contact_damage = 3.0
	drone.credits_min = 2
	drone.credits_max = 3
	drone.size = 15.0
	drone.color = Color(0.35, 0.87, 0.5)
	drone.sway_amplitude = 40.0
	_enemies[&"drone"] = drone

	var shooter := _base(&"shooter", "Schütze", "shooter")
	shooter.max_hp = 11.0
	shooter.speed = 62.0
	shooter.contact_damage = 4.0
	shooter.credits_min = 3
	shooter.credits_max = 5
	shooter.size = 17.0
	shooter.color = Color(0.69, 0.42, 1.0)
	shooter.sway_amplitude = 15.0
	shooter.shoot_cooldown = 3.6
	shooter.shoot_pattern = WeaponData.Pattern.ARC
	shooter.bullet_count = 2
	shooter.arc_spread_degrees = 40.0
	shooter.bullet_damage = 4.0
	shooter.bullet_speed = 200.0
	_enemies[&"shooter"] = shooter

	var cruiser := _base(&"cruiser", "Kreuzer", "cruiser")
	cruiser.max_hp = 36.0
	cruiser.speed = 42.0
	cruiser.contact_damage = 8.0
	cruiser.credits_min = 7
	cruiser.credits_max = 12
	cruiser.size = 26.0
	cruiser.color = Color(1.0, 0.42, 0.37)
	cruiser.sway_amplitude = 10.0
	cruiser.shoot_cooldown = 4.5
	cruiser.shoot_pattern = WeaponData.Pattern.RING
	cruiser.bullet_count = 5
	cruiser.bullet_damage = 5.0
	cruiser.bullet_speed = 150.0
	_enemies[&"cruiser"] = cruiser


static func _base(id: StringName, display_name: String, sprite: String) -> EnemyData:
	var enemy := EnemyData.new()
	enemy.id = id
	enemy.display_name = display_name
	enemy.sprite = sprite
	return enemy
