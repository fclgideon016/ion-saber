class_name SectorMapData
extends Resource
## Datenklasse eines Sternenkarten-Sektors (M10): 15 Knoten als
## Nachbarschafts-Graph (freie Bewegung auf Nachbarn, Sichtbarkeit via BFS
## in MapSystem).
##
## Presets: data/maps/sector_1.tres + sector_2.tres (deterministisch generiert
## durch tools/gen_sector_map.py, im Inspector anpassbar). Gewürfelte Sektoren
## (Debug-Hook F1) entstehen über MapSystem.generate_sector().

## Sektor-Nummer (1-basiert) — wählt das Preset bzw. labelt Würfel-Ergebnisse.
@export var sector_index: int = 1
## Die 15 Knoten des Sektors (Index 0 = Knoten 1).
@export var nodes: Array[NodeMapData] = []


func node_count() -> int:
	return nodes.size()


## Knoten per 1-basiertem Index — null bei ungültigem Index.
func node(index_1based: int) -> NodeMapData:
	if index_1based < 1 or index_1based > nodes.size():
		return null
	return nodes[index_1based - 1]
