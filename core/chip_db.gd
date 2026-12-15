class_name ChipsDB
extends RefCounted
## Chip-Datenbank (Spec §2.4, Phase 2): lädt die 8 Start-Chips aus
## res://data/chips (Editor-Umbau MR7: Daten → .tres).
##
## WICHTIG — zwei Kanäle (TODO(mr7): einen Kanon schaffen):
## 1. Die .tres tragen Anzeige-Texte und die Werte (value_a/value_b).
## 2. Die MECHANIK liest der Kampfcode aus den Konstanten hier unten
##    (player_ship.gd/battlefield.gd greifen direkt auf ChipsDB.* zu).
## Beim Ändern eines Werts: .tres UND Konstante mitschalten!

const CHIPS_DIR := "res://data/chips"

## TODO(balancing): Chip-Werte — Startwerte aus der Item-Staffelung abgeleitet.
const SLOW_PCT := 12.0          ## Kryo: Gegner-Angriffstempo −X % je Chip
const SLOW_DURATION := 2.0      ## Kryo: Dauer in Sekunden
const SPLASH_PCT := 25.0        ## Splitter: +X % des Schadens als Splash
const PIERCE_PCT := 35.0        ## Brecher: ignoriert X % des Gegner-Schilds
const LIFESTEAL_PCT := 8.0      ## Saug: X % des Schadens heilen Hülle
const LIFESTEAL_CAP := 40.0     ## Saug: max. Heilung pro Kampf (Cap)
const CRIT_BONUS := 10.0        ## Krit: +X Krit-Chance (Punkte)
const CRIT_DMG_BONUS := 25.0    ## Krit: +Y Krit-Schaden (Punkte)
const TEMPO_BONUS := 15.0       ## Turbo: +X % Angriffstempo (dieser Waffe)
const TEMPO_DMG_PENALTY := 10.0 ## Turbo: −Y % Schaden (Trade-off)
const CASCADE_EVERY_N := 4      ## Kaskade: jeder N-te Schuss
const CASCADE_CUT_PCT := 20.0   ## Kaskade: kürzt Fremd-Abklingzeit um X %
const RESONANCE_PER_HIT := 5.0  ## Resonanz: +X % Schaden je Treffer (bis Kampfende)
const RESONANCE_MAX := 10       ## Resonanz: max. Stapel je Kampf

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
