class_name NodeEventsDB
extends RefCounted
## Loader für die Knoten-Events (M8c): data/nodes/*.tres, alphabetisch
## sortiert via DataLoader. main.gd fragt hier die Folgen eines Siegs ab
## (Werft/Chip-Picker/Artefakt-Picker) statt hartcodierter Listen.

const NODES_DIR := "res://data/nodes"

static var _events: Dictionary = {}   ## int (node_index) -> NodeEventData


## Event eines Knotens — null, wenn kein .tres existiert (dann: normaler Kampf).
static func event_for(node_index: int) -> NodeEventData:
	_load()
	return _events.get(node_index, null)


## Alle Knoten-Events (aufsteigend nach node_index sortiert).
static func get_all() -> Array[NodeEventData]:
	_load()
	var out: Array[NodeEventData] = []
	var keys: Array = _events.keys()
	keys.sort()
	for k in keys:
		out.append(_events[k])
	return out


static func _load() -> void:
	if not _events.is_empty():
		return
	for res in DataLoader.load_dir(NODES_DIR):
		var ev := res as NodeEventData
		if ev != null:
			_events[ev.node_index] = ev
