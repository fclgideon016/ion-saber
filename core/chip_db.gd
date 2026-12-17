class_name ChipsDB
extends RefCounted
## Chip-Datenbank (Spec §2.4, Phase 2): lädt die 8 Start-Chips aus
## res://data/chips (Editor-Umbau MR7: Daten → .tres).
##
## Kanon (TODO(mr7) ERLEDIGT, Nutzerbeschluss): Die Mechanik liest die Werte
## AUSSCHLIESSLICH aus den .tres (value_a/value_b je effect_id) —
## player_ship.gd (_chip_value/_apply_chip_opts) und battlefield.gd greifen
## darauf zu. EIN Wert, EINE Stelle: data/chips/*.tres im Inspector.

const CHIPS_DIR := "res://data/chips"

static var _chips: Array[ChipData] = []


static func get_all() -> Array[ChipData]:
	if _chips.is_empty():
		_load()
	return _chips


static func get_by_id(id: StringName) -> ChipData:
	for chip in get_all():
		if chip.id == id:
			return chip
	push_error("ChipsDB: unbekannte Chip-ID %s" % id)
	return null


static func _load() -> void:
	_chips.clear()
	for res in DataLoader.load_dir(CHIPS_DIR):
		var chip := res as ChipData
		if chip != null:
			_chips.append(chip)
		else:
			push_error("ChipsDB: %s ist kein ChipData" % res.resource_path)
