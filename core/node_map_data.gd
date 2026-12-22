class_name NodeMapData
extends Resource
## Datenklasse eines Sternenkarten-Knotens (M10, Nutzerbeschluss: Sternenkarte
## ersetzt die lineare 16-Knoten-Folge).
##
## 15 Knoten pro Sektor als Nachbarschafts-Graph; Bewegung nur auf direkte
## Nachbarn (Schrittdistanz 1). STATION/REPAIR_YARD sind erst ab
## Schrittdistanz <= 2 identifiziert (Fog-of-War, Regel in MapSystem).
##
## Typen (TYPE_*):
## - battle: normaler Kampf (Optional Boss über boss = true)
## - station: Werft (shipyard.tscn — Nutzerbeschluss M10)
## - repair_yard: Reparatur gegen Credits (repair_yard.tscn)
## - wreck: Wrack — würfelt Loot (Credits) vs. Hinterhalt nach Gewichten

const TYPE_BATTLE := &"battle"
const TYPE_STATION := &"station"
const TYPE_REPAIR_YARD := &"repair_yard"
const TYPE_WRECK := &"wreck"

## 1-basierte Knotennummer im Sektor (1..15).
@export var node_index: int = 1
## Knotentyp — eine der TYPE_*-Konstanten.
@export var type: StringName = TYPE_BATTLE
## Boss-Kampf am Sektor-Ende: feste Werte, KEINE Kampf-Rampe (Nutzerbeschluss).
@export var boss: bool = false
## Benachbarte Knoten (1-basierte Indizes) — freie Bewegung nur dorthin.
@export var neighbors: Array[int] = []
## Position auf der Sternenkarte (logisch 1280x720, im Inspector verschiebbar).
@export var map_position: Vector2 = Vector2(640, 360)
## Chip-Picker nach Abschluss (sinnvoll nur an Kampf-Knoten).
@export var chip_after: bool = false
## Artefakt-Picker nach dem Chip-Picker (verkettet, wie P2c).
@export var artifact_after: bool = false
## WRECK: Würfelgewicht für Loot (Credits) — Anteil loot / (loot + combat).
@export var wreck_loot_weight: float = 1.0
## WRECK: Würfelgewicht für Hinterhalt-Kampf.
@export var wreck_combat_weight: float = 1.0


## Lesbarer Typ für Logs/UI (battle/station/repair_yard/wreck).
func type_label() -> String:
	return String(type)
