class_name WeaponsDB

static var _weapons: Dictionary = {}


static func get_all() -> Array:
	if _weapons.is_empty():
		_build()
	return _weapons.values()


static func get_by_id(id: StringName) -> WeaponData:
	if _weapons.is_empty():
		_build()
	return _weapons[id]


static func get_starting() -> WeaponData:
	return get_by_id(&"ion_saber")


static func upgrade(data: WeaponData) -> WeaponData:
	var next: WeaponData = data.duplicate()
	next.tier += 1
	next.base_damage *= 1.5
	next.cooldown *= 0.9
	if next.pattern == WeaponData.Pattern.STRAIGHT:
		next.pierce += 1
	else:
		next.projectile_count += 1
	return next


static func _build() -> void:
	var saber := _base(&"ion_saber", "Ion Saber", WeaponData.Pattern.STRAIGHT, 3.0, 0.45, 25, Color(0.45, 0.9, 1.0))
	saber.projectile_speed = 700.0
	_weapons[&"ion_saber"] = saber

	var arc := _base(&"arc_emitter", "Bogen-Emitter", WeaponData.Pattern.ARC, 2.0, 0.6, 30, Color(0.55, 1.0, 0.6))
	arc.projectile_count = 3
	arc.spread_degrees = 70.0
	arc.projectile_speed = 620.0
	_weapons[&"arc_emitter"] = arc

	var ring := _base(&"ring_core", "Ringkern", WeaponData.Pattern.RING, 1.5, 0.9, 35, Color(1.0, 0.8, 0.4))
	ring.projectile_count = 6
	ring.projectile_speed = 540.0
	_weapons[&"ring_core"] = ring

	var lance := _base(&"plasma_lance", "Plasma-Lanze", WeaponData.Pattern.STRAIGHT, 5.0, 0.8, 32, Color(0.8, 0.6, 1.0))
	lance.pierce = 2
	lance.projectile_speed = 900.0
	_weapons[&"plasma_lance"] = lance


static func _base(id: StringName, display_name: String, pattern: int, damage: float, cooldown: float, price: int, color: Color) -> WeaponData:
	var weapon := WeaponData.new()
	weapon.id = id
	weapon.display_name = display_name
	weapon.pattern = pattern
	weapon.base_damage = damage
	weapon.cooldown = cooldown
	weapon.price = price
	weapon.color = color
	return weapon
