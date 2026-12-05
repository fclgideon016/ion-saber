class_name Weapon
extends Node2D

const BULLET_SCENE := preload("res://scenes/projectiles/player_bullet.tscn")

var data: WeaponData
var _cooldown_left: float = 0.0


func setup(weapon_data: WeaponData) -> void:
	data = weapon_data
	_cooldown_left = 0.0


func _physics_process(delta: float) -> void:
	if data == null or not RunState.run_active:
		return
	_cooldown_left -= delta
	if _cooldown_left <= 0.0:
		_cooldown_left = _current_cooldown()
		_fire()


func _current_cooldown() -> float:
	var bonus := RunState.get_stat(StatType.Type.ATTACK_SPEED)
	if RunState.crit_buff_time > 0.0:
		bonus += 10.0 * RunState.get_effect_total(&"crit_speed")
	bonus += _credit_bonus(&"credits_speed", 30)
	return data.cooldown / maxf(1.0 + bonus / 100.0, 0.2)


func _fire() -> void:
	var damage := data.base_damage * (1.0 + RunState.get_stat(StatType.Type.DAMAGE) / 100.0)
	damage *= 1.0 + _credit_bonus(&"credits_damage", 20) / 100.0
	var player: Node = get_tree().get_first_node_in_group("player")
	var rage := RunState.get_effect_total(&"rage_on_low_hull")
	if rage > 0.0 and player is Player:
		var max_hull := maxf(RunState.get_stat(StatType.Type.HULL), 1.0)
		if player.hull < max_hull * 0.5:
			damage *= 1.0 + 0.3 * rage
	var shield_blade := RunState.get_effect_total(&"shield_damage")
	if shield_blade > 0.0 and player is Player and player.shield > 0.0:
		damage *= 1.0 + 0.15 * shield_blade
	match data.pattern:
		WeaponData.Pattern.STRAIGHT:
			_spawn(Vector2.UP, damage)
		WeaponData.Pattern.ARC:
			_fire_arc(damage)
		WeaponData.Pattern.RING:
			_fire_ring(damage)


func _fire_arc(damage: float) -> void:
	var count := maxi(data.projectile_count + int(RunState.get_effect_total(&"bonus_projectiles")), 1)
	for i in count:
		var t := 0.5 if count == 1 else float(i) / float(count - 1)
		var angle_deg := -90.0 + lerpf(-data.spread_degrees / 2.0, data.spread_degrees / 2.0, t)
		_spawn(Vector2.from_angle(deg_to_rad(angle_deg)), damage)


func _fire_ring(damage: float) -> void:
	var count := maxi(data.projectile_count + int(RunState.get_effect_total(&"bonus_projectiles")), 1)
	for i in count:
		_spawn(Vector2.from_angle(TAU * float(i) / float(count)), damage)


func _spawn(direction: Vector2, base_damage: float) -> void:
	var crit_chance := minf(RunState.get_stat(StatType.Type.CRIT_CHANCE), 99.0)
	var crit := randf() * 100.0 < crit_chance
	var damage := base_damage
	if crit:
		damage *= 1.0 + RunState.get_stat(StatType.Type.CRIT_DAMAGE) / 100.0
		RunState.crit_buff_time = 2.0 + 0.5 * RunState.get_effect_total(&"crit_speed")
	var pierce := data.pierce
	var pierce_stacks := RunState.item_stacks(&"bonus_pierce")
	if pierce_stacks > 0:
		pierce += 1 + pierce_stacks
	var bullet := BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position
	bullet.setup(direction, data.projectile_speed, damage, true, pierce, data.color, 5.0, crit)


func _credit_bonus(effect_id: StringName, credits_per_step: int) -> float:
	if RunState.credits <= 0:
		return 0.0
	var steps := floorf(float(RunState.credits) / float(credits_per_step))
	return RunState.get_effect_total(effect_id) * minf(steps, 8.0)
