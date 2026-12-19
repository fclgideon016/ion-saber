class_name NodeEventData
extends Resource
## Datenklasse eines Zonen-Knotens (M8c, Editor-Umbau Phase C).
##
## Beschreibt, was an einem Knoten passiert: Kampf-/Boss-Knoten und welche
## Ansichten nach dem Sieg folgen (Chip-Picker, Artefakt-Picker, Werft).
## Die 16 Knoten der Testzone liegen als data/nodes/*.tres — im Godot-Editor
## im Inspector anpassbar (neue Zonen = weitere .tres).
##
## Historische Nutzerbeschlüsse (Stand M8c):
## - Werft nach den Knoten 3/8/14 (Knoten 16 = Boss).
## - Chip-Picker nach 2/5/8/11/14 (gedrosselte Picks, dokumentierte §8-Abweichung).
## - Artefakt-Picker nach 5/11, verkettet NACH dem Chip-Picker.
## - An 8/14 öffnet sich die Werft erst NACH dem Chip-Picker.

## 1-basierte Knotennummer innerhalb der Zone.
@export var node_index: int = 1
## Knoten-Typ: &"kampf" (Standard), &"boss" (Zonen-Endgegner).
@export var kind: StringName = &"kampf"
## Chip-Picker statt Victory-Overlay nach dem Sieg (P2b1).
@export var chip_after: bool = false
## Artefakt-Picker nach dem Chip-Picker (P2c, nur mit chip_after sinnvoll).
@export var artifact_after: bool = false
## Werft statt Victory-Overlay nach dem Sieg (M4b).
@export var shipyard_after: bool = false
