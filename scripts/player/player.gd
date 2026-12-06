class_name Player
extends Area2D

const BULLET_SCENE := preload("res://scenes/projectiles/player_bullet.tscn")
const START_POSITION := Vector2(640, 600)
const ARENA_MIN := Vector2(176, 16)
const ARENA_MAX := Vector2(1104, 704)
const BASE_SPEED := 320.0
const INVULN_TIME := 0.6

var hull: float = 1.0
var shield: float = 0.0
var _invuln: float = 0.0
var _dead: bool = false


func _ready() -> void:
	add_to_group("player")
	position = START_POSITION
	hull = RunState.get_stat(StatType.Type.HULL)
	shield = RunState.get_stat(StatType.Type.SHIELD)
	Events.stats_changed.connect(_on_stats_changed)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.item_purchased.connect(_sync_weapons)
	area_entered.connect(_on_area_entered)
	_emit_hp()
	_sync_weapons()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	position += input * BASE_SPEED * delta
	position.x = clampf(position.x, ARENA_MIN.x, ARENA_MAX.x)
	position.y = clampf(position.y, ARENA_MIN.y, ARENA_MAX.y)

	var max_shield := RunState.get_stat(StatType.Type.SHIELD)
	var shield_regen := clampf(RunState.get_stat(StatType.Type.SHIELD_REGEN), 0.0, 10.0)
	if shield < max_shield and shield_regen > 0.0:
		shield = minf(shield + shield_regen * delta, max_shield)
		_emit_hp()

	var max_hull := RunState.get_stat(StatType.Type.HULL)
	var hull_regen := RunState.get_stat(StatType.Type.HULL_REGEN)
	if RunState.get_effect_total(&"no_hull_regen") > 0.0:
		hull_regen = 0.0
	if hull < max_hull and hull_regen > 0.0:
		hull = minf(hull + hull_regen * delta, max_hull)
		_emit_hp()

	if _invuln > 0.0:
		_invuln -= delta
		modulate.a = 0.5 if fmod(_invuln, 0.2) < 0.1 else 1.0
		if _invuln <= 0.0:
			modulate.a = 1.0


func set_invuln(duration: float) -> void:
	_invuln = maxf(_invuln, duration)


func take_damage(amount: float, source: Node2D = null) -> void:
	if _dead or _invuln > 0.0:
		return
	var to_shield := minf(shield, amount)
	shield -= to_shield
	var shield_broken := to_shield > 0.0 and shield <= 0.0
	hull -= amount - to_shield
	Events.player_damaged.emit(amount)
	_emit_hp()

	if shield_broken:
		var coolant := RunState.get_effect_total(&"shield_break_invuln")
		if coolant > 0.0:
			_invuln = 2.0 * coolant

	var reflect_pct := RunState.get_stat(StatType.Type.REFLECTOR)
	if reflect_pct > 0.0 and source != null and is_instance_valid(source) and not source.is_queued_for_deletion():
		_reflect(amount * (reflect_pct / 100.0), source)

	if hull <= 0.0:
		_die()
	elif _invuln <= 0.0:
		_invuln = INVULN_TIME


func _reflect(damage: float, source: Node2D) -> void:
	if damage <= 0.0:
		return
	if source is Enemy:
		source.take_damage(damage)
		return
	var direction := source.global_position - global_position
	if direction.length() < 1.0:
		direction = Vector2.UP
	var bullet := BULLET_SCENE.instantiate()
	bullet.setup(direction, 700.0, damage, true, 0, Color(0.95, 1.0, 0.6), 5.0)
	bullet.position = global_position
	get_tree().current_scene.add_child.call_deferred(bullet)


func _on_area_entered(area: Area2D) -> void:
	if area is Enemy:
		take_damage(area.data.contact_damage, area)


func _on_enemy_killed(_position: Vector2, _credits: int) -> void:
	var heal := RunState.get_effect_total(&"heal_on_kill")
	if heal > 0.0 and not _dead:
		hull = minf(hull + heal, RunState.get_stat(StatType.Type.HULL))
		_emit_hp()


func _on_stats_changed() -> void:
	hull = minf(hull, RunState.get_stat(StatType.Type.HULL))
	shield = minf(shield, RunState.get_stat(StatType.Type.SHIELD))
	_emit_hp()


func heal_full() -> void:
	if _dead:
		return
	hull = RunState.get_stat(StatType.Type.HULL)
	shield = RunState.get_stat(StatType.Type.SHIELD)
	_emit_hp()


func _sync_weapons() -> void:
	var old_weapons: Array = []
	for child in get_children():
		if child is Weapon:
			old_weapons.append(child)
	for weapon in old_weapons:
		weapon.free()
	for data in RunState.owned_weapons:
		var weapon := Weapon.new()
		weapon.setup(data)
		add_child(weapon)


func _emit_hp() -> void:
	Events.player_hp_changed.emit(
		hull,
		RunState.get_stat(StatType.Type.HULL),
		shield,
		RunState.get_stat(StatType.Type.SHIELD)
	)


func _die() -> void:
	_dead = true
	hide()
	set_physics_process(false)
	Events.player_died.emit()
