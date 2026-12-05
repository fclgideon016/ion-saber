class_name ItemsDB

static var _items: Array[ItemData] = []


static func get_all() -> Array[ItemData]:
	if _items.is_empty():
		_build()
	return _items


static func roll_random(wave: int, blocked_ids: Array = []) -> ItemData:
	var all := get_all()
	var roll := randf() * 100.0 + float(wave) * 2.0
	var rarity := 0
	if roll >= 88.0:
		rarity = 2
	elif roll >= 60.0:
		rarity = 1
	var pool := all.filter(func(item): return item.rarity == rarity and not blocked_ids.has(item.id))
	if pool.is_empty():
		pool = all.filter(func(item): return not blocked_ids.has(item.id))
	if pool.is_empty():
		return null
	return pool.pick_random()


static func _build() -> void:
	_items = [
		_make(&"reinforced_hull", "Verstärkte Hülle", 12, 0, Color(0.55, 0.6, 0.7), [[StatType.Type.HULL, 2.0, 0.0]]),
		_make(&"nano_repair", "Nanoreparatur", 12, 0, Color(0.4, 0.9, 0.55), [[StatType.Type.HULL_REGEN, 0.75, 0.0]]),
		_make(&"shield_cell", "Schildzelle", 14, 0, Color(0.35, 0.6, 1.0), [[StatType.Type.SHIELD, 2.0, 0.0]]),
		_make(&"shield_condenser", "Schildkondensator", 14, 1, Color(0.3, 0.85, 1.0), [[StatType.Type.SHIELD_REGEN, 0.75, 0.0]]),
		_make(&"laser_focus", "Laserfokus", 15, 0, Color(1.0, 0.45, 0.4), [[StatType.Type.DAMAGE, 0.0, 5.0]]),
		_make(&"overclocker", "Overclocker", 16, 0, Color(1.0, 0.7, 0.3), [[StatType.Type.ATTACK_SPEED, 0.0, 7.5], [StatType.Type.HULL, -1.0, 0.0]]),
		_make(&"targeting_cpu", "Zielrechner", 14, 0, Color(1.0, 0.9, 0.4), [[StatType.Type.CRIT_CHANCE, 0.0, 3.0]]),
		_make(&"sharp_chip", "Scharfstell-Chip", 13, 0, Color(0.95, 0.8, 0.3), [[StatType.Type.CRIT_DAMAGE, 0.0, 12.5]]),
		_make(&"mirror_plating", "Spiegelpanzerung", 18, 1, Color(0.85, 0.9, 0.95), [[StatType.Type.REFLECTOR, 0.0, 10.0], [StatType.Type.DAMAGE, 0.0, -5.0]]),
		_make(&"vampiric_core", "Vampirkern", 28, 1, Color(0.8, 0.25, 0.4), [[StatType.Type.ATTACK_SPEED, 0.0, -5.0]], &"heal_on_kill", 1.0, "+1 Hülle pro Abschuss"),
		_make(&"fusion_warhead", "Fusionssprengkopf", 32, 2, Color(1.0, 0.55, 0.2), [[StatType.Type.ATTACK_SPEED, 0.0, -10.0]], &"explosion_on_kill", 1.0, "Gegner explodieren beim Tod und verletzen Gegner in der Nähe"),
		_make(&"emergency_coolant", "Notkühlung", 22, 1, Color(0.6, 0.95, 1.0), [], &"shield_break_invuln", 2.0, "Bei Schild-Bruch: kurze Unverwundbarkeit"),
		_make(&"titan_hull", "Titanrumpf", 24, 1, Color(0.7, 0.75, 0.85), [[StatType.Type.HULL, 3.0, 0.0], [StatType.Type.HULL_REGEN, 0.75, 0.0], [StatType.Type.ATTACK_SPEED, 0.0, -5.0]]),
		_make(&"tandem_capacitor", "Tandem-Kondensator", 26, 1, Color(0.75, 0.55, 1.0), [[StatType.Type.DAMAGE, 0.0, 4.0], [StatType.Type.ATTACK_SPEED, 0.0, 5.0]]),
		_make(&"servo_drive", "Servoantrieb", 15, 0, Color(1.0, 0.75, 0.35), [[StatType.Type.ATTACK_SPEED, 0.0, 6.0]]),
		_make(&"ion_amplifier", "Ionenverstärker", 14, 0, Color(0.4, 0.9, 0.95), [[StatType.Type.DAMAGE, 0.0, 4.0]]),
		_make(&"prism_shield", "Prismaschild", 20, 1, Color(0.3, 0.65, 1.0), [[StatType.Type.SHIELD, 4.0, 0.0], [StatType.Type.HULL, -1.0, 0.0]]),
		_make(&"aegis_plate", "Ägis-Platte", 22, 1, Color(0.45, 0.75, 1.0), [[StatType.Type.SHIELD, 3.0, 0.0], [StatType.Type.SHIELD_REGEN, 0.4, 0.0]]),
		_make(&"reactor_cell", "Reaktorzelle", 22, 1, Color(1.0, 0.8, 0.4), [[StatType.Type.ATTACK_SPEED, 0.0, 10.0], [StatType.Type.HULL, -2.0, 0.0]]),
		_make(&"regen_matrix", "Regenerationsmatrix", 20, 1, Color(0.45, 0.95, 0.6), [[StatType.Type.HULL_REGEN, 1.1, 0.0], [StatType.Type.DAMAGE, 0.0, -3.0]]),
		_make(&"hunter_array", "Jäger-Array", 20, 1, Color(1.0, 0.9, 0.45), [[StatType.Type.CRIT_CHANCE, 0.0, 6.0], [StatType.Type.CRIT_DAMAGE, 0.0, 10.0], [StatType.Type.SHIELD, -2.0, 0.0]]),
		_make(&"railgun_coil", "Railgun-Spule", 34, 2, Color(1.0, 0.4, 0.35), [[StatType.Type.DAMAGE, 0.0, 20.0], [StatType.Type.ATTACK_SPEED, 0.0, -10.0]]),
		_make(&"phase_barrier", "Phasenbarriere", 36, 2, Color(0.55, 0.9, 1.0), [[StatType.Type.SHIELD, 5.0, 0.0], [StatType.Type.SHIELD_REGEN, 0.75, 0.0], [StatType.Type.ATTACK_SPEED, 0.0, -5.0]]),
		_make(&"frost_core", "Frostkern", 20, 1, Color(0.48, 0.87, 1.0), [[StatType.Type.DAMAGE, 0.0, -5.0]], &"slow_on_hit", 1.0, "Gegner werden 40 % verlangsamt (1,5 s + 0,5 s pro Stack)"),
		_make(&"berserker_plate", "Berserker-Platte", 22, 1, Color(1.0, 0.48, 0.36), [], &"rage_on_low_hull", 1.0, "+30 % Schaden pro Stack, solange die Hülle unter 50 % liegt"),
		_make(&"crit_cascade", "Krit-Kaskade", 21, 1, Color(1.0, 0.85, 0.29), [], &"crit_speed", 1.0, "Krits gewähren +10 % Angriffstempo (2 s + 0,5 s pro Stack)"),
		_make(&"shield_blade", "Schildklinge", 22, 1, Color(0.29, 0.66, 1.0), [], &"shield_damage", 1.0, "+15 % Schaden pro Stack, solange der Schild hält"),
		_make(&"armor_breaker", "Panzerbrecher", 24, 1, Color(1.0, 0.62, 0.24), [], &"bonus_pierce", 1.0, "Erster Stack +2 Durchschlag, weitere Stacks +1 (alle Waffen)"),
		_make(&"multishot_core", "Multischuss-Kern", 32, 2, Color(0.64, 0.35, 1.0), [[StatType.Type.DAMAGE, 0.0, -15.0]], &"bonus_projectiles", 1.0, "+1 Projektil für alle Waffen pro Stack"),
	_make(&"kredit_line", "Kreditlinie", 26, 1, Color(1.0, 0.84, 0.3), [], &"credits_damage", 2.0, "+2 % Schaden pro volle 20 Credits, max. 8 Stufen (pro Stack) — Credits ausgeben schwächt den Effekt"),
	_make(&"war_bonds", "Kriegsanleihen", 26, 1, Color(0.9, 0.72, 0.25), [], &"credits_speed", 3.0, "+3 % Angriffstempo pro volle 30 Credits, max. 8 Stufen (pro Stack) — Credits ausgeben schwächt den Effekt"),
	]


static func _make(id: StringName, display_name: String, price: int, rarity: int, icon_color: Color, modifier_rows: Array, effect_id: StringName = &"", effect_value: float = 0.0, effect_description: String = "") -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = display_name
	item.price = price
	item.rarity = rarity
	item.icon_color = icon_color
	item.modifiers = _mods(modifier_rows)
	item.effect_id = effect_id
	item.effect_value = effect_value
	item.effect_description = effect_description
	return item


static func _mods(rows: Array) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	for row in rows:
		var modifier := StatModifier.new()
		modifier.stat = row[0]
		modifier.flat = row[1]
		modifier.percent = row[2]
		result.append(modifier)
	return result
