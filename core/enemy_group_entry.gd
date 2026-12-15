class_name EnemyGroupEntry
extends Resource
## Ein Eintrag einer Gegner-Gruppe (Spec §2.1): Gegner-ID + Anzahl.
## Editor-Umbau (MR7): Gruppen liegen als .tres unter res://data/groups —
## Zusammensetzung damit direkt im Inspektor editierbar.

@export var id: StringName = &""
@export var count: int = 1
