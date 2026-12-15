class_name WeaponsDB
extends RefCounted
## Waffen-Datenbank (Spec §2.3): lädt die 7 Startwaffen aus res://data/weapons
## (Editor-Umbau MR7: Daten → .tres — Profile im Inspektor editierbar).
## Tier-Skalierung/Preise bleiben in WeaponData (Konstanten + Methoden).

const WEAPONS_DIR := "res://data/weapons"

static var _weapons: Array[WeaponData] = []


static func get_all() -> Array[WeaponData]:
	if _weapons.is_empty():
		_load()
	return _weapons


static func get_by_id(id: StringName) -> WeaponData:
	for weapon in get_all():
		if weapon.id == id:
			return weapon
	push_error("WeaponsDB: unbekannte Waffen-ID %s" % id)
	return null


static func _load() -> void:
	_weapons.clear()
	for res in DataLoader.load_dir(WEAPONS_DIR):
		var weapon := res as WeaponData
		if weapon != null:
			_weapons.append(weapon)
		else:
			push_error("WeaponsDB: %s ist kein WeaponData" % res.resource_path)
