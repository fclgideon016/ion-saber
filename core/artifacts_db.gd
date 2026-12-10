class_name ArtifactsDB
extends RefCounted
## Artefakt-Datenbank (Spec §2.4, Phase 2): die 5 Start-Artefakte als
## Datenbasis — static var + _build(). Vergabe: 1 aus 3 nach den Knoten
## 5 und 11 (Nutzerbeschluss, ersetzt die ursprünglichen Knoten 5 + 9,
## weil Knoten 9 Werft-Knoten ist). Alle Werte TODO(balancing).

static var _artifacts: Array[ArtifactData] = []

## TODO(balancing): Artefakt-Werte — erste Schätzwerte, verhandelt über die
## Messreihen (Resonanzkern: 10 % je eigenem Treffer laut Nutzerbeschluss,
## "vielleicht ist 10 % zu viel — die Testruns zeigen es").
const RELAIS_TEMPO_PCT := 40.0        ## Überladungs-Relais: +Angriffstempo
const RELAIS_HULL_PCT := -25.0        ## Überladungs-Relais: −max. Hülle
const KERN_DAMAGE_PCT := 100.0        ## Resonanzkern: +Schaden
const KERN_SELF_CHANCE := 10.0        ## Resonanzkern: Chance je eigenem Treffer
const KERN_SELF_DAMAGE := 3.0         ## Resonanzkern: Selbstschaden (Hülle)
const INVERTER_REFLECT_PCT := 100.0   ## Aegis-Inverter: +Reflektor
const ALCHEMIST_KILL := 0.5           ## Schrott-Alchemist: +50 % Kill-Credits
const ALCHEMIST_NODE := -0.5          ## Schrott-Alchemist: −50 % Knotenbelohnung
const KONDENSATOR_RADIUS := 0.8       ## Kaskaden-Kondensator: +80 % Splash-Radius
const KONDENSATOR_TEMPO_PCT := -10.0  ## Kaskaden-Kondensator: −Angriffstempo


static func get_all() -> Array[ArtifactData]:
	if _artifacts.is_empty():
		_build()
	return _artifacts


static func get_by_id(id: StringName) -> ArtifactData:
	for artifact in get_all():
		if artifact.id == id:
			return artifact
	push_error("ArtifactsDB: unbekannte Artefakt-ID %s" % id)
	return null


static func _build() -> void:
	_artifacts = [
		_make(
			&"ueberladungs_relais", "Überladungs-Relais",
			"+%.0f %% Angriffstempo, aber −%.0f %% maximale Hülle." % [RELAIS_TEMPO_PCT, absf(RELAIS_HULL_PCT)],
			{},
			[
				StatModifier.new(StatType.Type.ATTACK_SPEED, 0.0, RELAIS_TEMPO_PCT),
				StatModifier.new(StatType.Type.HULL, 0.0, RELAIS_HULL_PCT),
			]
		),
		_make(
			&"instabiler_resonanzkern", "Instabiler Resonanzkern",
			"+%.0f %% Schaden; jeder eigene Treffer hat %.0f %% Chance, %.0f Hülle Selbstschaden zu verursachen (Build für kräftige Kanonen mit geringer Feuerrate)." % [KERN_DAMAGE_PCT, KERN_SELF_CHANCE, KERN_SELF_DAMAGE],
			{&"self_damage_chance": KERN_SELF_CHANCE, &"self_damage": KERN_SELF_DAMAGE},
			[StatModifier.new(StatType.Type.DAMAGE, 0.0, KERN_DAMAGE_PCT)]
		),
		_make(
			&"aegis_inverter", "Aegis-Inverter",
			"Reflektor +%.0f %% — erlittener Schaden wird zur Hälfte zurückgespiegelt; dafür fällt der Schildregen auf 0." % INVERTER_REFLECT_PCT,
			{},
			[
				StatModifier.new(StatType.Type.REFLECTOR, 0.0, INVERTER_REFLECT_PCT),
				StatModifier.new(StatType.Type.SHIELD_REGEN, -100.0, 0.0),  # Basis 4 → 0 (Nutzung clamp)
			]
		),
		_make(
			&"schrott_alchemist", "Schrott-Alchemist",
			"+%.0f %% Credits je Abschuss, aber −%.0f %% Knotenbelohnung." % [ALCHEMIST_KILL * 100.0, absf(ALCHEMIST_NODE) * 100.0],
			{&"kill_credits": ALCHEMIST_KILL, &"node_reward": ALCHEMIST_NODE},
			[]
		),
		_make(
			&"kaskaden_kondensator", "Kaskaden-Kondensator",
			"Splitter-Splash-Radius +%.0f %%, aber Angriffstempo −%.0f %%." % [KONDENSATOR_RADIUS * 100.0, absf(KONDENSATOR_TEMPO_PCT)],
			{&"splash_radius": KONDENSATOR_RADIUS},
			[StatModifier.new(StatType.Type.ATTACK_SPEED, 0.0, KONDENSATOR_TEMPO_PCT)]
		),
	]


static func _make(
	id: StringName, display_name: String, description: String,
	effects: Dictionary, modifiers: Array
) -> ArtifactData:
	var artifact := ArtifactData.new()
	artifact.id = id
	artifact.display_name = display_name
	artifact.description = description
	artifact.effects = effects
	for mod in modifiers:
		artifact.modifiers.append(mod)
	return artifact
