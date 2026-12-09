class_name WeaponsDB
extends RefCounted
## Waffen-Datenbank (Spec §2.3): die 7 Startwaffen mit Tier-I-Profilen und ihren
## eigenen Kampfmechaniken. static var + _build() — neuer Inhalt ohne Gameplay-Code.

static var _weapons: Array[WeaponData] = []


static func get_all() -> Array[WeaponData]:
	if _weapons.is_empty():
		_build()
	return _weapons


static func get_by_id(id: StringName) -> WeaponData:
	for weapon in get_all():
		if weapon.id == id:
			return weapon
	push_error("WeaponsDB: unbekannte Waffen-ID %s" % id)
	return null


static func _build() -> void:
	_weapons = [
		_make(
			&"impuls_repeater", "Impuls-Repeater",
			12.0, 1.2, 30,
			&"rhythm_salvo",
			{"every_n": 4, "salvo_mult": 0.8, "tempo_per_proc": 3.0, "tempo_max": 30.0}
		),
		_make(
			&"bogen_emitter", "Bogen-Emitter",
			10.0, 0.85, 35,
			&"chain_jump",
			{"max_jumps": 2, "jump_mult": 0.65, "overload_bonus": 15.0},
			&"chain"
		),
		_make(
			&"rail_beschleuniger", "Schwerer Rail-Beschleuniger",
			36.0, 0.4, 45,
			&"armor_piercing",
			{"shield_bonus_pct": 40.0, "cooldown_cut_pct": 50.0}
		),
		_make(
			&"streusalven_werfer", "Streusalven-Werfer",
			4.0, 0.9, 40,
			&"splitter_focus",
			{"projectiles": 4, "detonation_min_hits": 3, "detonation_damage": 10.0},
			&"random_targets", 4
		),
		_make(
			&"phasen_lanze", "Phasen-Lanze",
			9.0, 1.0, 40,
			&"focus_escalation",
			{"stack_bonus": 20.0, "max_stacks": 5, "keep_on_switch": 0.5},
			&"beam"
		),
		_make(
			&"siphon_pulsar", "Siphon-Pulsar",
			9.0, 0.95, 35,
			&"siphon",
			{"shield_per_hit": 2.0, "overflow_bonus_damage": 6.0}
		),
		_make(
			&"taktischer_taktgeber", "Taktischer Taktgeber",
			8.0, 1.25, 30,
			&"impulse_cascade",
			{"every_n": 3, "cooldown_cut_pct": 25.0}
		),
	]


static func _make(
	id: StringName, display_name: String, damage: float, sps: float, price: int,
	mechanic_id: StringName, mechanic_params: Dictionary,
	pattern: StringName = &"single", projectiles: int = 1
) -> WeaponData:
	var weapon := WeaponData.new()
	weapon.id = id
	weapon.display_name = display_name
	weapon.base_damage = damage
	weapon.shots_per_second = sps
	weapon.price = price
	weapon.mechanic_id = mechanic_id
	weapon.mechanic_params = mechanic_params
	weapon.pattern = pattern
	weapon.projectiles = projectiles
	return weapon
