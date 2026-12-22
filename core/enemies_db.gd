class_name EnemiesDB
extends RefCounted
## Gegner-Datenbank (Spec §2.1): lädt die 5 Gegnerprofile aus res://data/enemies
## und die 6 festen Gegnergruppen aus res://data/groups (Editor-Umbau MR7:
## Daten → .tres — Werte damit im Inspektor editierbar). API unverändert.
##
## Knoten-Zuordnung (LINEAR_ZONE) bleibt hier: sie ist Zonen-Struktur, keine
## Gegner-Daten. Gegner-Profile: .tres pro Gegner; Gruppen: .tres pro Gruppe
## mit EnemyGroupEntry-Unterressourcen.

const ENEMIES_DIR := "res://data/enemies"
const GROUPS_DIR := "res://data/groups"

## Lineare Testzone Phase 1: Knoten (1-basiert) -> Gruppenname.
## Früh/Mitte/Spät-Phasen laut Spec-Tabelle; Wiederholungen verteilen die
## 6 Gruppen auf 16 Knoten, Overlord-Verband fest auf Knoten 16.
## 16-Knoten-Testzone (Messreihe-2-Follow-up): Eskalation mit leichteren
## Zwischen-Knoten, Werften nach 3/6/9/12/15, Boss an 16.
const LINEAR_ZONE := {
	1: &"patrouille_a",
	2: &"schwarm_spaeher",
	3: &"patrouille_a",
	4: &"schild_konvoi",
	5: &"schwerer_stosstrupp",
	6: &"schild_konvoi",
	7: &"schwarm_spaeher",
	8: &"vanguard_flottille",
	9: &"schwerer_stosstrupp",
	10: &"schild_konvoi",
	11: &"vanguard_flottille",
	12: &"schwerer_stosstrupp",
	13: &"vanguard_flottille",
	14: &"schwerer_stosstrupp",
	15: &"vanguard_flottille",
	16: &"overlord_verband",
}


static var _enemies: Array[EnemyData] = []
static var _groups: Array[Dictionary] = []


static func get_all() -> Array[EnemyData]:
	if _enemies.is_empty():
		_load_enemies()
	return _enemies


static func get_by_id(id: StringName) -> EnemyData:
	for enemy in get_all():
		if enemy.id == id:
			return enemy
	push_error("EnemiesDB: unbekannte Gegner-ID %s" % id)
	return null


## composition: Array aus Dictionaries {"id": StringName, "count": int}
## (altes Format — EnemyGroupData.tres wird beim Laden darauf abgebildet).
static func get_group(group_id: StringName) -> Dictionary:
	if _groups.is_empty():
		_load_groups()
	for group in _groups:
		if group["id"] == group_id:
			return group
	push_error("EnemiesDB: unbekannte Gruppe %s" % group_id)
	return {}


## Feste Gegnergruppe eines linearen Knotens (Spec §2.1, 16-Knoten-Testzone).
## M10: Auf der Sternenkarte wählt battlefield über group_for_progress() —
## diese Funktion bleibt nur für Gamelog-/Abwärtskompatibilität bestehen.
static func get_group_for_node(node_index: int) -> Dictionary:
	return get_group(LINEAR_ZONE.get(node_index, &"patrouille_a"))


## M10 (Sternenkarte): Gegnergruppe nach Fortschritt = abgeschlossene Knoten + 1
## (freie Bewegung — dieselben Phasen wie die lineare Zone).
static func group_for_progress(progress: int) -> StringName:
	return LINEAR_ZONE.get(clampi(progress, 1, 16), &"patrouille_a")


static func _load_enemies() -> void:
	_enemies.clear()
	for res in DataLoader.load_dir(ENEMIES_DIR):
		var enemy := res as EnemyData
		if enemy != null:
			_enemies.append(enemy)
		else:
			push_error("EnemiesDB: %s ist kein EnemyData" % res.resource_path)


static func _load_groups() -> void:
	_groups.clear()
	for res in DataLoader.load_dir(GROUPS_DIR):
		var group := res as EnemyGroupData
		if group == null:
			push_error("EnemiesDB: %s ist kein EnemyGroupData" % res.resource_path)
			continue
		var composition: Array = []
		for entry in group.composition:
			composition.append({"id": entry.id, "count": entry.count})
		_groups.append({
			"id": group.id,
			"name": group.display_name,
			"composition": composition,
		})
