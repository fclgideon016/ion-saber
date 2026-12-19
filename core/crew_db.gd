class_name CrewDB
extends RefCounted
## Feste Crew-Plätze (Design-Brief, Pixel-Umbau): 5 Positionen ohne Drag & Drop —
## die Crew sitzt fest und wird im Kampf nicht verschoben (No-Go: kein Crew-
## Micromanagement).
##
## Nutzerbeschluss (Pixel-Umbau): STRUKTUR + UI OHNE EFFEKT — die passiven
## Boni sind dokumentierte Neutral-Werte (+0 %); die Mechanik-Anbindung
## (Crew-Boni in RunState/Stats, Rekrutierung) folgt in Phase 3.
##
## M8b (Editor-Umbau Phase C): Die Crew liegt als .tres in data/crew/
## (CrewRoleData) — im Godot-Editor im Inspector anpassbar. Dieser Loader
## liest ALLE .tres aus dem Ordner (DataLoader, alphabetisch sortiert).

const CREW_DIR := "res://data/crew"

static var _crew: Array[CrewRoleData] = []


## Alle Crew-Mitglieder (feste Plätze, immer voll besetzt — Start-Crew).
static func get_all() -> Array[CrewRoleData]:
	_load()
	return _crew


## Crew-Mitglied nach Index (null bei ungültigem Index).
static func entry(i: int) -> CrewRoleData:
	_load()
	if i >= 0 and i < _crew.size():
		return _crew[i]
	return null


## Anzahl der festen Plätze.
static func count() -> int:
	_load()
	return _crew.size()


static func _load() -> void:
	if not _crew.is_empty():
		return
	for res in DataLoader.load_dir(CREW_DIR):
		var cr := res as CrewRoleData
		if cr != null:
			_crew.append(cr)
