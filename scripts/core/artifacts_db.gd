class_name ArtifactsDB

static var _artifacts: Array[ArtifactData] = []


static func get_all() -> Array[ArtifactData]:
	if _artifacts.is_empty():
		_build()
	return _artifacts


static func roll_offers(count: int, excluded_ids: Array = []) -> Array[ArtifactData]:
	var pool := get_all().filter(func(artifact): return not excluded_ids.has(artifact.id))
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


static func _build() -> void:
	_artifacts = [
		_make(&"zwillingsspulen", "Zwillingsspulen", "Alle Waffen feuern eine zweite Salve pro Schuss", [], {&"double_shot": 1.0}),
		_make(&"blutpakt", "Blutpakt", "+60 % Schaden, aber Hüllenregen stoppt komplett", [[StatType.Type.DAMAGE, 0.0, 60.0]], {&"no_hull_regen": 1.0}),
		_make(&"spiegelschild", "Spiegelschild", "+50 % Reflektor und +5 Schild — Geschosse prallen massiv zurück", [[StatType.Type.REFLECTOR, 0.0, 50.0], [StatType.Type.SHIELD, 5.0, 0.0]], {}),
		_make(&"overdrive_kern", "Overdrive-Kern", "+40 % Angriffstempo, aber Gegner werden 15 % schneller", [[StatType.Type.ATTACK_SPEED, 0.0, 40.0]], {&"enemy_speed_up": 0.15}),
		_make(&"goldrausch", "Goldrausch", "+40 % Credits, aber −10 % Schaden — stark mit Kredit-Items", [[StatType.Type.DAMAGE, 0.0, -10.0]], {&"credit_mult": 0.4}),
		_make(&"zeitsplitter", "Zeitsplitter", "+10 s Wellenzeit, aber +10 % Gegner-HP", [], {&"wave_time_up": 10.0, &"enemy_hp_up": 0.10}),
		_make(&"phantom_protokoll", "Phantom-Protokoll", "2 s Unverwundbarkeit bei jedem Wellenstart", [], {&"wave_start_invuln": 2.0}),
		_make(&"kettenreaktor", "Kettenreaktor", "Explosionen bei Abschuss +2 Stacks und +50 % Explosionsradius", [], {&"explosion_on_kill": 2.0, &"explosion_radius": 0.5}),
		_make(&"kryo_ampulle", "Kryo-Ampulle", "Verlangsamung trifft 55 % statt 40 % — stark mit Frostkern", [], {&"slow_power": 1.0}),
		_make(&"praezisionsmatrix", "Präzisionsmatrix", "+10 % Krit-Chance und +30 % Krit-Schaden", [[StatType.Type.CRIT_CHANCE, 0.0, 10.0], [StatType.Type.CRIT_DAMAGE, 0.0, 30.0]], {}),
		_make(&"leviathan_rumpf", "Leviathan-Rumpf", "+10 Hülle und +2/s Hüllenregen, aber −15 % Angriffstempo", [[StatType.Type.HULL, 10.0, 0.0], [StatType.Type.HULL_REGEN, 2.0, 0.0], [StatType.Type.ATTACK_SPEED, 0.0, -15.0]], {}),
		_make(&"vampir_syphon", "Vampir-Syphon", "+2 Hülle pro Abschuss, aber −1/s Schildregen", [[StatType.Type.SHIELD_REGEN, -1.0, 0.0]], {&"heal_on_kill": 2.0}),
	]


static func _make(id: StringName, display_name: String, description: String, modifier_rows: Array, effects: Dictionary) -> ArtifactData:
	var artifact := ArtifactData.new()
	artifact.id = id
	artifact.display_name = display_name
	artifact.description = description
	artifact.modifiers = _mods(modifier_rows)
	artifact.effects = effects
	return artifact


static func _mods(rows: Array) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	for row in rows:
		var modifier := StatModifier.new()
		modifier.stat = row[0]
		modifier.flat = row[1]
		modifier.percent = row[2]
		result.append(modifier)
	return result
