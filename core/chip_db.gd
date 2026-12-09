class_name ChipsDB
extends RefCounted
## Chip-Datenbank (Spec §2.4, Phase 2): die 8 Start-Chips als Datenbasis.
## static var + _build() — neuer Inhalt ohne Gameplay-Code; Effekt-Hooks
## (Mechanik) folgen in P2b. Alle Werte TODO(balancing): erste Schätzwerte,
## verhandelt über die Messreihen.

static var _chips: Array[ChipData] = []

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


static func get_all() -> Array[ChipData]:
	if _chips.is_empty():
		_build()
	return _chips


static func get_by_id(id: StringName) -> ChipData:
	for chip in get_all():
		if chip.id == id:
			return chip
	push_error("ChipsDB: unbekannte Chip-ID %s" % id)
	return null


static func _build() -> void:
	_chips = [
		_make(
			&"splitter_chip", "Splitter-Chip",
			"Treffer dieser Waffe verursachen zusätzlich %.0f %% ihres Schadens als Splash an angrenzenden Gegnern." % SPLASH_PCT,
			&"splash", SPLASH_PCT, 0.0
		),
		_make(
			&"kryo_chip", "Kryo-Chip",
			"Treffer dieser Waffe verlangsamen das Angriffstempo des Ziels um %.0f %% für %.0f s (Cap: ein Slow pro Ziel)." % [SLOW_PCT, SLOW_DURATION],
			&"slow", SLOW_PCT, SLOW_DURATION
		),
		_make(
			&"brecher_chip", "Brecher-Chip",
			"Diese Waffe ignoriert %.0f %% des Gegner-Schilds." % PIERCE_PCT,
			&"shield_pierce", PIERCE_PCT, 0.0
		),
		_make(
			&"saug_chip", "Saug-Chip",
			"%.0f %% des Schadens dieser Waffe heilen die Hülle (max. %.0f HP pro Kampf)." % [LIFESTEAL_PCT, LIFESTEAL_CAP],
			&"lifesteal", LIFESTEAL_PCT, LIFESTEAL_CAP
		),
		_make(
			&"krit_chip", "Krit-Chip",
			"+%.0f Krit-Chance und +%.0f Krit-Schaden für diese Waffe." % [CRIT_BONUS, CRIT_DMG_BONUS],
			&"crit", CRIT_BONUS, CRIT_DMG_BONUS
		),
		_make(
			&"turbo_chip", "Turbo-Chip",
			"+%.0f %% Angriffstempo für diese Waffe, aber −%.0f %% Schaden." % [TEMPO_BONUS, TEMPO_DMG_PENALTY],
			&"tempo", TEMPO_BONUS, TEMPO_DMG_PENALTY
		),
		_make(
			&"kaskaden_chip", "Kaskaden-Chip",
			"Jeder %d. Schuss dieser Waffe verkürzt die laufende Abklingzeit ALLER anderen Waffen um %.0f %%." % [CASCADE_EVERY_N, CASCADE_CUT_PCT],
			&"cascade", float(CASCADE_EVERY_N), CASCADE_CUT_PCT
		),
		_make(
			&"resonanz_chip", "Resonanz-Chip",
			"Jeder Treffer erhöht den Schaden dieser Waffe bis Kampfende um +%.0f %% (max. %d Stapel, Reset bei Kampfstart)." % [RESONANCE_PER_HIT, RESONANCE_MAX],
			&"resonance", RESONANCE_PER_HIT, RESONANCE_MAX
		),
	]


static func _make(
	id: StringName, display_name: String, description: String,
	effect_id: StringName, value_a: float, value_b: float
) -> ChipData:
	var chip := ChipData.new()
	chip.id = id
	chip.display_name = display_name
	chip.description = description
	chip.effect_id = effect_id
	chip.value_a = value_a
	chip.value_b = value_b
	return chip
