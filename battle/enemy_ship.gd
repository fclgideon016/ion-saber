class_name EnemyShip
extends Sprite2D
## Statischer Gegner (Spec §1.1: keine Bewegung, kein Einfliegen): greift in festen
## Mustern an, leidet Schild-vor-Hülle-Schaden, stirbt einmalig.

signal died(enemy: EnemyShip)

var data: EnemyData
var battlefield: Battlefield
var hull: float
var max_hull: float
var shield: float
var max_shield: float
var dead := false
## Ketten-Überladung (Bogen-Emitter): +15 % Schaden beim nächsten Treffer.
var overload_mult: float = 1.0
## Splitter-Fokus: Trefferzähler pro Volley-ID.
var volley_counts: Dictionary = {}
var attack_timer: float = 1.0
var grid_scale: float = 1.0
var _flash_time: float = 0.0
var _stutter: Vector2 = Vector2.ZERO
var _salvo_counter: int = 0
var _shield_rim: ShieldRim


func setup(p_data: EnemyData, p_battlefield: Battlefield, pos: Vector2, scale_factor: float) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	data = p_data
	battlefield = p_battlefield
	max_hull = data.hull
	hull = max_hull
	max_shield = data.shield
	shield = max_shield
	grid_scale = scale_factor
	position = pos.round()
	scale = Vector2(scale_factor, scale_factor)
	texture = PixelArt.enemy_ship(data.id)
	attack_timer = data.attack_interval * randf_range(0.4, 1.0)
	if data.shield > 0.0:
		_shield_rim = ShieldRim.new()
		_shield_rim.position = Vector2(8.0, 7.0) * scale_factor
		_shield_rim.radius = 14.0 * scale_factor
		add_child(_shield_rim)


func _process(delta: float) -> void:
	if dead:
		return
	if _flash_time > 0.0:
		_flash_time -= delta
		if _flash_time <= 0.0:
			modulate = Color(1.0, 1.0, 1.0)
			offset = Vector2.ZERO
		else:
			modulate = Color(1.7, 1.7, 1.4)
			offset = _stutter
	if not battlefield.battle_active:
		return
	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = data.attack_interval
		_fire()


func _fire() -> void:
	## Zonen-Rampe (M4b): Basisprofile gelten am Zonenende, früh wird es sanft
	## angefahren; Notfall-Multiplikator kommt oben drauf.
	var dmg := data.damage * battlefield.enemy_damage_scale() * battlefield.emergency_mult
	battlefield.vfx.muzzle(global_position + Vector2(-9.0, 4.0) * grid_scale, false)
	match data.pattern:
		&"single":
			battlefield.spawn_enemy_shot(self, dmg, 0.0)
		&"fan":
			for off in [-16.0, 0.0, 16.0]:
				battlefield.spawn_enemy_shot(self, dmg, off)
		&"ring":
			for i in data.projectiles:
				var ang := TAU * float(i) / float(data.projectiles)
				battlefield.spawn_enemy_ring_shot(self, dmg, ang)
		&"boss_salvo":
			_salvo_counter += 1
			for i in 10:
				var ang := TAU * float(i) / 10.0
				battlefield.spawn_enemy_ring_shot(self, dmg, ang)
			for off in [-30.0, 0.0, 30.0]:
				battlefield.spawn_enemy_shot(self, dmg, off)
			battlefield.add_trauma(0.18)


func flash_hit() -> void:
	_flash_time = 0.07
	_stutter = Vector2(2.0, -2.0) if randf() < 0.5 else Vector2(-2.0, 2.0)


func kill() -> void:
	if dead:
		return
	dead = true
	died.emit(self)
	queue_free()


## Kleiner flackernder Schild-Ring (Spec §3: flackernde Schild-Barrieren).
class ShieldRim:
	extends Node2D
	var radius: float = 12.0
	var _time: float = 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var alpha: float = 0.18 + 0.14 * sin(_time * 11.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 22, Color(0.44, 0.65, 0.78, alpha), 1.0)
