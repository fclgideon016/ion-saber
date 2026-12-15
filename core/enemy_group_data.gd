class_name EnemyGroupData
extends Resource
## Eine feste Gegner-Gruppe (Spec §2.1): Zusammensetzung aus Gegnertypen.
## Editor-Umbau (MR7): Daten liegen als .tres unter res://data/groups;
## EnemiesDB.get_group() liefert das alte Dictionary-Format zurück
## ({"id", "name", "composition"}) — der Kampfcode bleibt unangetastet.

@export var id: StringName = &""
@export var display_name: String = ""
@export var composition: Array[EnemyGroupEntry] = []
