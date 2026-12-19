class_name MapSystem
extends RefCounted
## Karten-System (M8d, Editor-Umbau Phase C): Auskünfte über die Zone —
## zustandslos, Datenbasis data/nodes/*.tres (NodeEventsDB, M8c).
##
## Bewusst KEIN Autoload: Der Knoten-Fortschritt lebt in RunState (Spec §2.6);
## dieses Modul beantwortet nur "was ist an einem Knoten?".

## Knoten-Event eines Knotens — null, wenn keins existiert (normaler Kampf).
static func event_for(node_index: int) -> NodeEventData:
	return NodeEventsDB.event_for(node_index)


## Öffnet sich nach diesem Knoten die Werft (Nutzerbeschluss: 3/8/14)?
static func is_shipyard_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.shipyard_after


## Folgt nach diesem Knoten der Chip-Picker (P2b1: 2/5/8/11/14)?
static func is_chip_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.chip_after


## Folgt nach dem Chip-Picker der Artefakt-Picker (P2c: 5/11)?
static func is_artifact_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.artifact_after


## Ist der Knoten der Zonen-Boss (&"boss" im Knoten-Event)?
static func is_boss_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.kind == &"boss"


## Lesbarer Knotentyp für Logs (Kampf + Werft-Zusatz).
static func node_type(node_index: int) -> String:
	if is_boss_node(node_index):
		return "boss"
	if is_shipyard_node(node_index):
		return "kampf+werft"
	return "kampf"
