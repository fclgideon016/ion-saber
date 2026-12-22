extends Node
## Zentraler Run-Zustand (Autoload "RunState", Spec §1.1/§5).
## Regel: Sämtlicher run-transienter Zustand lebt hier und wird AUSSCHLIESSLICH
## über reset_run() zurückgesetzt — lückenlos, kein State-Leak zwischen Runs.
## Neue Systeme MÜSSEN ihre Felder hier anlegen und in reset_run() leeren.

## M8a (Editor-Umbau Phase C): zentrale Run-/Balancing-Konfiguration aus
## data/run_config.tres — EINE Quelle für Start-Credits, Knotenzahl, Kampf-Rampe,
## Werft-Preise und Tier-Staffelung. Im Inspector anpassbar.
var config: RunConfigData

var run_active := false
var credits := 0

## Run-Verlauf / Sternenkarte
var zone_index := 0
var node_index := 0                      ## aktueller Knoten, 1-basiert; 0 = Run noch nicht gestartet

## M10 (Sternenkarte, Nutzerbeschluss: ersetzt die lineare Knotenfolge):
## Aktueller Sektor-Graph + Fortschritt. Position/Abchluss lebt HIER, die
## Graph-/Sichtbarkeitslogik in systems/map_system.gd (MapSystem).
var sector: SectorMapData = null
var sector_number := 1
## Abgeschlossene Knoten (int 1-basiert -> true): Events nicht erneut auslösen.
var node_cleared: Dictionary = {}
## Fortschritt für die Kampf-Rampe: Anzahl abgeschlossener Knoten (freie
## Bewegung — die Knotennummer selbst ist kein Fortschritt mehr).
var nodes_cleared := 0
## M10 Debug (F1): Fog-of-War aus — ganze Karte aufdecken. Session-Debug-Flag
## ohne Gameplay-Effekt, bewusst NICHT Teil des Run-Resets.
var fog_off := false

## Tempo & Statistik (Spec §5: vollständige Durchlaufdaten)
var speed := 1.0                         ## 1x / 2x / 4x — logische Stufe; Kampf setzt Engine.time_scale
var run_time := 0.0
var battle_count := 0
var battles_won := 0
var kills := 0

## Stats
var stats: Stats

## Ökonomie & Besitz (M4)
var owned_items: Array[ItemData] = []
var shipyard_visits := 0

## Phase 2 (P2a): Chips je Waffen-Slot — int (Slot 0..3) -> Array[StringName].
## Belegung (Equipping) folgt in P2b; hier liegen Datenbasis, Reset und Helper.
var socketed_chips: Dictionary = {}

## M5 (Nutzerbeschluss): Chip-Inventar im Spielmenü — 6 Slots zum Lagern.
## Abnehmen von Waffen ist kostenlos; Ums sockeln ist reine Anzeige-/
## Mechanik-Neuordnung (Bots sockeln nie um — Messreihen vergleichbar).
const CHIP_INVENTORY_MAX := 6
var chip_inventory: Array[StringName] = []

## Phase 2 (P2c): besessene Artefakte (je 1x pro Run).
var owned_artifacts: Array[ArtifactData] = []

## M9 (Crew-Anbindung): von der Crew angelegte StatModifier (Kanal 1) —
## dient der Transparenz/dem Audit; das Zurücksetzen passiert über stats = Stats.new().
var crew_bonuses: Array[StatModifier] = []

# TODO(phase-3): Schmiede-Nutzungen & Gebührenstufe, Knotenwahl-Verlauf, Zonen.


func _ready() -> void:
	config = load("res://data/run_config.tres") as RunConfigData
	if config == null:
		push_error("RunState: data/run_config.tres nicht ladbar — Fallback-Defaults")
		config = RunConfigData.new()
	reset_run()


func reset_run() -> void:
	## Atomarer Run-Reset (Spec §1.1): deterministisch bei Null starten.
	run_active = false
	credits = config.starting_credits
	zone_index = 0
	node_index = 0
	sector = null
	sector_number = 1
	node_cleared = {}
	nodes_cleared = 0
	speed = 1.0
	run_time = 0.0
	battle_count = 0
	battles_won = 0
	kills = 0
	owned_items = []
	shipyard_visits = 0
	socketed_chips = {}
	chip_inventory = []
	owned_artifacts = []
	stats = Stats.new()
	## M9: Crew-Boni (Kanal 1) anlegen — Werte sind +0 (neutral), damit
	## Bot-Messreihen unverändert bleiben; Inspector-Werte wirken sofort.
	crew_bonuses = []
	for cr in CrewDB.get_all():
		if cr.bonus_stat >= 0 and absf(cr.bonus_value) > 0.0:
			var mod := StatModifier.new(
				cr.bonus_stat as StatType.Type,
				0.0 if cr.bonus_percent else cr.bonus_value,
				cr.bonus_value if cr.bonus_percent else 0.0)
			stats.add_modifier(mod)
			crew_bonuses.append(mod)
	Events.credits_changed.emit(credits)
	Events.stats_changed.emit()


func start_run() -> void:
	reset_run()
	run_active = true
	## M10: Sektor 1 laden, Startposition = Knoten 1.
	sector = MapSystem.load_sector(1)
	sector_number = 1
	node_index = 1
	Events.run_started.emit()
	Events.node_entered.emit(node_index)


func set_speed(multiplier: float) -> void:
	speed = multiplier
	Events.speed_changed.emit(multiplier)


func add_credits(amount: int) -> void:
	credits = maxi(0, credits + amount)
	Events.credits_changed.emit(credits)


func spend_credits(amount: int) -> bool:
	if credits < amount:
		return false
	add_credits(-amount)
	return true


## Item kaufen (Spec §2.4): Stapel-Limit pro Typ, Modifier direkt in die Stats.
func add_item(item: ItemData) -> bool:
	if item_stack_count(item.id) >= item.max_stacks:
		return false
	owned_items.append(item)
	for mod in item.modifiers:
		stats.add_modifier(mod)
	Events.item_acquired.emit(item.id)  # M7: Gamelog-Buchung
	Events.stats_changed.emit()
	return true


## Chips im Slot (P2a): leeres Array, wenn der Slot keine Chips trägt.
func chips_in_slot(slot_index: int) -> Array:
	return socketed_chips.get(slot_index, [])


## Freie Sockelplätze im Slot (P2a): Die Sockelanzahl hängt von Waffe UND Tier
## ab (WeaponData.TIER_SOCKETS), deshalb übergibt der Aufrufer die Gesamtanzahl.
func free_sockets(slot_index: int, sockets_total: int) -> int:
	return maxi(0, sockets_total - chips_in_slot(slot_index).size())


## Chip einstecken (P2b1) — der Aufrufer prüft freie Sockel via free_sockets().
func socket_chip(slot_index: int, chip_id: StringName) -> void:
	if not socketed_chips.has(slot_index):
		socketed_chips[slot_index] = []
	socketed_chips[slot_index].append(chip_id)


## M5: Chip von einer Waffe abnehmen (Nutzerbeschluss: kostenlos, Inventar 6).
## Gibt false zurück, wenn der Chip-Index ungültig ist — Aufrufer zeigt
## eine Rückmeldung („Inventar voll“/„kein Chip“) über das HUD.
func unsocket_chip(slot_index: int, chip_index: int) -> StringName:
	var chips: Array = chips_in_slot(slot_index)
	if chip_index < 0 or chip_index >= chips.size():
		return &""
	var chip_id: StringName = chips[chip_index]
	chips.remove_at(chip_index)
	if chips.is_empty():
		socketed_chips.erase(slot_index)
	return chip_id


## M5: Chip ins Inventar legen (false = Inventar voll).
func chip_to_inventory(chip_id: StringName) -> bool:
	if chip_inventory.size() >= CHIP_INVENTORY_MAX:
		return false
	chip_inventory.append(chip_id)
	return true


## M5: Chip aus dem Inventar nehmen (fürs Um sockeln in eine Waffe).
func chip_from_inventory(index: int) -> StringName:
	if index < 0 or index >= chip_inventory.size():
		return &""
	var chip_id: StringName = chip_inventory[index]
	chip_inventory.remove_at(index)
	return chip_id


func item_stack_count(item_id: StringName) -> int:
	var count := 0
	for owned in owned_items:
		if owned.id == item_id:
			count += 1
	return count


## Summe aller Effekt-Stapel eines Effekts (z. B. &"credits_mult": 0.10 pro Stapel).
func get_effect_total(effect_id: StringName) -> float:
	var total := 0.0
	for owned in owned_items:
		if owned.effect_id == effect_id:
			total += owned.effect_value
	return total


## Artefakt kaufen/annehmen (P2c): einmalig, Modifier direkt in die Stats.
func add_artifact(artifact: ArtifactData) -> void:
	if has_artifact(artifact.id):
		return
	owned_artifacts.append(artifact)
	for mod in artifact.modifiers:
		stats.add_modifier(mod)
	Events.artifact_acquired.emit(artifact.id)
	Events.stats_changed.emit()


func has_artifact(artifact_id: StringName) -> bool:
	for owned in owned_artifacts:
		if owned.id == artifact_id:
			return true
	return false


## Verhaltens-Effekt über alle besessenen Artefakte summieren (P2c),
## z. B. &"kill_credits", &"self_damage_chance", &"splash_radius". 0 ohne Artefakt.
func artifact_effect(effect_id: StringName) -> float:
	var total := 0.0
	for owned in owned_artifacts:
		total += float(owned.effects.get(effect_id, 0.0))
	return total


## M9 (Crew-Anbindung, Kanal 2): Crew-Wirtschaftseffekte summieren
## (z. B. Funker &"credits_mult") — 0.0 solange bonus_value +0 ist.
func crew_effect(effect_id: StringName) -> float:
	var total := 0.0
	for cr in CrewDB.get_all():
		if cr.bonus_effect_id == effect_id:
			total += cr.bonus_value
	return total


## Einheitliche Credit-/Effekt-Skalierung (Messreihe-3-Beschluss): Item-Effekte
## (get_effect_total), Artefakt-Effekte (artifact_effect) und Crew-Effekte
## (crew_effect, M9) addieren sich in EINEM Accessor — Kill-Credits,
## Knotenbelohnung etc. skalieren durch alle Quellen mit derselben Formel.
func effect_total(effect_id: StringName) -> float:
	return get_effect_total(effect_id) + artifact_effect(effect_id) + crew_effect(effect_id)


func get_stat(stat: StatType.Type) -> float:
	return stats.get_value(stat)


func get_stat_int(stat: StatType.Type) -> int:
	return stats.get_value_int(stat)


## --- Sternenkarte (M10): Bewegung & Abschluss --------------------------------

## Bewegungsregel (Nutzerbeschluss M10): Ziel muss direkter Nachbar sein
## (Schrittdistanz == 1 im Sektor-Graph).
func can_travel_to(target: int) -> bool:
	if sector == null or target < 1 or target > sector.node_count():
		return false
	return MapSystem.is_adjacent(sector, node_index, target)


## Auf einen Nachbarknoten ziehen — false, wenn kein Nachbar.
func travel_to(target: int) -> bool:
	if not can_travel_to(target):
		return false
	node_index = target
	Events.node_entered.emit(target)
	return true


## Ist der Knoten bereits abgeschlossen (Kampf/Event NICHT erneut auslösen)?
func is_node_cleared(target: int) -> bool:
	return node_cleared.get(target, false)


## Knoten als abgeschlossen markieren (zählt für die Kampf-Rampe).
func complete_node(target: int) -> void:
	if node_cleared.get(target, false):
		return
	node_cleared[target] = true
	nodes_cleared += 1


## Kampf-Rampen-Fortschritt: abgeschlossene Knoten + 1 (1..nodes_per_zone).
func battle_progress() -> int:
	return clampi(nodes_cleared + 1, 1, config.nodes_per_zone)


## Sektor wechseln (nach dem Boss): Nächster Sektor, Position zurück auf 1,
## Abschluss-Markierungen des neuen Graphen leer.
func advance_sector() -> void:
	sector_number += 1
	sector = MapSystem.load_sector(sector_number)
	node_index = 1
	node_cleared = {}
	Events.node_entered.emit(node_index)
