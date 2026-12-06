class_name ArtifactsDB

static var _artifacts: Array[ArtifactData] = []


static func get_all() -> Array[ArtifactData]:
	if _artifacts.is_empty():
		_build()
	return _artifacts


static func roll_offers(count: int, excluded_ids: Array = []) -> Array[ArtifactData]:
	var pool := get_all().filter(func(artifact): return not excluded_ids.has(artifact.id))
	if pool.size() < count:
		var rest := get_all().filter(func(artifact): return excluded_ids.has(artifact.id))
		rest.shuffle()
		for artifact in rest:
			if pool.size() >= count:
				break
			pool.append(artifact)
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


static func _build() -> void:
	_artifacts = [
		_make(&"zwillingsspulen", "Zwillingsspulen", "Alle Waffen feuern eine zweite Salve pro Schuss, aber −30 % Schaden", [[StatType.Type.DAMAGE, 0.0, -30.0]], {&"double_shot": 1.0}),
		_make(&"blutpakt", "Blutpakt", "+100 % Schaden und −10 Hülle, Hüllenregen stoppt komplett", [[StatType.Type.DAMAGE, 0.0, 100.0], [StatType.Type.HULL, -10.0, 0.0]], {&"no_hull_regen": 1.0}),
		_make(&"spiegelschild", "Spiegelschild", "+100 % Reflektor und +5 Schild, aber −25 % Angriffstempo", [[StatType.Type.REFLECTOR, 0.0, 100.0], [StatType.Type.SHIELD, 5.0, 0.0], [StatType.Type.ATTACK_SPEED, 0.0, -25.0]], {}),
		_make(&"overdrive_kern", "Overdrive-Kern", "+60 % Angriffstempo, aber Gegner werden 25 % schneller", [[StatType.Type.ATTACK_SPEED, 0.0, 60.0]], {&"enemy_speed_up": 0.25}),
		_make(&"goldrausch", "Goldrausch", "+60 % Credits, aber −15 % Schaden — stark mit Kredit-Items", [[StatType.Type.DAMAGE, 0.0, -15.0]], {&"credit_mult": 0.6}),
		_make(&"zeitsplitter", "Zeitsplitter", "+15 s Wellenzeit pro Welle, aber +20 % Gegner-HP", [], {&"wave_time_up": 15.0, &"enemy_hp_up": 0.20}),
		_make(&"phantom_protokoll", "Phantom-Protokoll", "3 s Unverwundbarkeit bei jedem Wellenstart, aber −15 % Schaden", [[StatType.Type.DAMAGE, 0.0, -15.0]], {&"wave_start_invuln": 3.0}),
		_make(&"kettenreaktor", "Kettenreaktor", "Explosionen bei Abschuss +2 Stacks und +80 % Explosionsradius, aber −10 % Angriffstempo", [[StatType.Type.ATTACK_SPEED, 0.0, -10.0]], {&"explosion_on_kill": 2.0, &"explosion_radius": 0.8}),
		_make(&"kryo_ampulle", "Kryo-Ampulle", "Gegner werden 65 % statt 40 % verlangsamt, aber −10 % Schaden — stark mit Frostkern", [[StatType.Type.DAMAGE, 0.0, -10.0]], {&"slow_power": 1.0}),
		_make(&"praezisionsmatrix", "Präzisionsmatrix", "+15 % Krit-Chance und +50 % Krit-Schaden, aber −15 % Angriffstempo", [[StatType.Type.CRIT_CHANCE, 0.0, 15.0], [StatType.Type.CRIT_DAMAGE, 0.0, 50.0], [StatType.Type.ATTACK_SPEED, 0.0, -15.0]], {}),
		_make(&"leviathan_rumpf", "Leviathan-Rumpf", "+15 Hülle und +3/s Hüllenregen, aber −25 % Angriffstempo", [[StatType.Type.HULL, 15.0, 0.0], [StatType.Type.HULL_REGEN, 3.0, 0.0], [StatType.Type.ATTACK_SPEED, 0.0, -25.0]], {}),
		_make(&"vampir_syphon", "Vampir-Syphon", "+3 Hülle pro Abschuss, aber −2/s Schildregen", [[StatType.Type.SHIELD_REGEN, -2.0, 0.0]], {&"heal_on_kill": 3.0}),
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
