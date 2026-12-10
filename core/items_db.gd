class_name ItemsDB
extends RefCounted
## Item-Datenbank (Spec §2.4): die 8 Start-Items mit leichten Trade-offs.
## static var + _build() — neuer Inhalt ohne Gameplay-Code.

static var _items: Array[ItemData] = []

## TODO(balancing): Messreihe 1 (100 Bot-Runs) — Items relativ zu Waffen zu
## teuer (Sustain-Sieg-Rate 30 % vs. 91 % bei Waffen-Builds). Globale
## Preis-Senkung −15 % statt Einzelpreise anzupassen (nächste Stellschraube).
const PRICE_FACTOR := 0.85


static func get_all() -> Array[ItemData]:
	if _items.is_empty():
		_build()
	return _items


static func get_by_id(id: StringName) -> ItemData:
	for item in get_all():
		if item.id == id:
			return item
	push_error("ItemsDB: unbekannte Item-ID %s" % id)
	return null


static func _build() -> void:
	_items = [
		_make(
			&"reaktiv_panzerung", "Reaktiv-Panzerung", 30,
			"+12 max. Hülle und +0,8 Hüllenregen/s, aber −3 % Angriffstempo.",
			[StatModifier.new(StatType.Type.HULL, 12.0, 0.0), StatModifier.new(StatType.Type.HULL_REGEN, 0.8, 0.0), StatModifier.new(StatType.Type.ATTACK_SPEED, 0.0, -3.0)]
		),
		_make(
			&"kondensator_bank", "Kondensator-Bank", 28,
			"+10 max. Schild und +1 Schildregen/s, aber −5 max. Hülle.",
			[StatModifier.new(StatType.Type.SHIELD, 10.0, 0.0), StatModifier.new(StatType.Type.SHIELD_REGEN, 1.0, 0.0), StatModifier.new(StatType.Type.HULL, -5.0, 0.0)]
		),
		_make(
			&"uebertaktete_zieloptik", "Übertaktete Zieloptik", 32,
			"+8 % Schaden und +5 % Krit-Chance, aber −4 max. Schild.",
			[StatModifier.new(StatType.Type.DAMAGE, 0.0, 8.0), StatModifier.new(StatType.Type.CRIT_CHANCE, 5.0, 0.0), StatModifier.new(StatType.Type.SHIELD, -4.0, 0.0)]
		),
		_make(
			&"turbinen_injektor", "Turbinen-Injektor", 30,
			"+10 % Angriffstempo für alle Waffen, aber −4 % Krit-Schaden.",
			[StatModifier.new(StatType.Type.ATTACK_SPEED, 0.0, 10.0), StatModifier.new(StatType.Type.CRIT_DAMAGE, 0.0, -4.0)]
		),
		_make(
			&"reflektor_spiegelplatte", "Reflektor-Spiegelplatte", 26,
			"+12 Reflektor und +6 max. Schild, aber −3 % Schaden.",
			[StatModifier.new(StatType.Type.REFLECTOR, 12.0, 0.0), StatModifier.new(StatType.Type.SHIELD, 6.0, 0.0), StatModifier.new(StatType.Type.DAMAGE, 0.0, -3.0)]
		),
		_make(
			&"bergungs_scanner", "Bergungs-Scanner", 24,
			"+10 % Credits nach Kämpfen (pro Stapel), aber −5 max. Hülle.",
			[StatModifier.new(StatType.Type.HULL, -5.0, 0.0)],
			&"credits_mult", 0.10
		),
		_make(
			&"fokus_linse", "Fokus-Linse", 32,
			"+18 % Krit-Schaden und +5 % Schaden, aber −4 % Angriffstempo.",
			[StatModifier.new(StatType.Type.CRIT_DAMAGE, 0.0, 18.0), StatModifier.new(StatType.Type.DAMAGE, 0.0, 5.0), StatModifier.new(StatType.Type.ATTACK_SPEED, 0.0, -4.0)]
		),
		_make(
			&"notfall_reparaturdrohne", "Notfall-Reparaturdrohne", 28,
			"+1,2 Hüllenregen/s und +8 max. Hülle, aber −0,8 Schildregen/s.",
			[StatModifier.new(StatType.Type.HULL_REGEN, 1.2, 0.0), StatModifier.new(StatType.Type.HULL, 8.0, 0.0), StatModifier.new(StatType.Type.SHIELD_REGEN, -0.8, 0.0)]
		),
		_make(
			&"fracht_gondel", "Fracht-Gondel", 26,
			"+15 % Credits nach Kämpfen (pro Stapel), aber −4 max. Schild.",
			[StatModifier.new(StatType.Type.SHIELD, -4.0, 0.0)],
			&"credits_mult", 0.15
		),
		_make(
			&"knoten_manifest", "Knoten-Manifest", 30,
			"+20 % Knotenbelohnung (pro Stapel), aber −6 max. Hülle.",
			[StatModifier.new(StatType.Type.HULL, -6.0, 0.0)],
			&"node_reward_mult", 0.20
		),
	]


static func _make(
	id: StringName, display_name: String, price: int, description: String,
	modifiers: Array, effect_id: StringName = &"", effect_value: float = 0.0
) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = display_name
	item.price = int(round(float(price) * PRICE_FACTOR))
	item.description = description
	item.modifiers.assign(modifiers)
	item.effect_id = effect_id
	item.effect_value = effect_value
	return item
