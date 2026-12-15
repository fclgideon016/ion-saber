class_name ArtifactsDB
extends RefCounted
## Artefakt-Datenbank (Spec §2.4, Phase 2): lädt die 5 Start-Artefakte aus
## res://data/artifacts (Editor-Umbau MR7: Daten → .tres — Modifier/Effekte
## im Inspektor editierbar). Vergabe: 1 aus 3 nach den Knoten 5 und 11.

const ARTIFACTS_DIR := "res://data/artifacts"

static var _artifacts: Array[ArtifactData] = []


static func get_all() -> Array[ArtifactData]:
	if _artifacts.is_empty():
		_load()
	return _artifacts


static func get_by_id(id: StringName) -> ArtifactData:
	for artifact in get_all():
		if artifact.id == id:
			return artifact
	push_error("ArtifactsDB: unbekannte Artefakt-ID %s" % id)
	return null


static func _load() -> void:
	_artifacts.clear()
	for res in DataLoader.load_dir(ARTIFACTS_DIR):
		var artifact := res as ArtifactData
		if artifact != null:
			_artifacts.append(artifact)
		else:
			push_error("ArtifactsDB: %s ist kein ArtifactData" % res.resource_path)
