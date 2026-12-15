class_name ArtifactData
extends Resource
## Artefakt-Datensatz (Spec §2.4, Phase 2): einmalig pro Run, starker Trade-off.
## Stat-Effekte laufen über `modifiers` (StatModifier, additive Stat-Formel),
## verhaltenswirksame Effekte über `effects` (StringName -> Faktor/Wert).
## Editor-Umbau (MR7): Artefakte liegen als .tres unter res://data/artifacts.
## TODO(tags): Tag/Synergie-Anbindung folgt mit §2.5.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
## Stat-Boni (Flach/Prozent) — werden bei Erwerb in RunState.stats übernommen.
@export var modifiers: Array[StatModifier] = []
## Verhaltens-Effekte, z. B. &"kill_credits": 0.5, &"self_damage_chance": 10.0.
## Auslesbar über RunState.artifact_effect(effect_id).
@export var effects: Dictionary = {}
