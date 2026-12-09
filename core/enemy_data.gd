class_name EnemyData
extends Resource
## Datenklasse eines Gegnerprofils (Spec §2.1): HP/Schild/Schaden, Feuermuster
## und Credit-Wert. Gegner bewegen sich nicht (Spec §1.1) — nur Angreifen & Sterben.

# TODO(tags): [spec-2.5] Verhalten-Tags (Swarm, Flanke, Puffer ...) folgen in Phase 2.

@export var id: StringName
@export var display_name: String
@export var hull: float
@export var shield: float
@export var damage: float
## Sekunden zwischen Angriffen. TODO(balancing): Platzhalter-Werte laut Spec-Basisprofilen.
@export var attack_interval: float = 1.5
## Feuermuster: &"single", &"fan", &"ring", &"boss_salvo".
@export var pattern: StringName = &"single"
@export var projectiles: int = 1
@export var credits: int
@export var is_boss: bool = false
