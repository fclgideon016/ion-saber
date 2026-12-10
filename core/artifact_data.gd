class_name ArtifactData
extends RefCounted
## Artefakt-Datensatz (Spec §2.4, Phase 2): einmalig pro Run, starker Trade-off.
## Stat-Effekte laufen über `modifiers` (StatModifier, additive Stat-Formel),
## verhaltenswirksame Effekte über `effects` (StringName -> Faktor/Wert).
## TODO(tags): Tag/Synergie-Anbindung folgt mit §2.5.

var id: StringName
var display_name: String
var description: String
## Stat-Boni (Flach/Prozent) — werden bei Erwerb in RunState.stats übernommen.
var modifiers: Array[StatModifier] = []
## Verhaltens-Effekte, z. B. &"kill_credits": 0.5, &"self_damage_chance": 10.0.
## Auslesbar über RunState.artifact_effect(effect_id).
var effects: Dictionary = {}
