class_name ItemData
extends Resource
## Datenklasse eines Items (Spec §2.4): Stat-Modifier mit leichten Trade-offs
## plus optionaler Spezial-Effekt (z. B. Credits-Multiplikator).

# TODO(tags): [spec-2.5] Item-Tags und Set-/Schwellwert-Logik folgen in Phase 2.

@export var id: StringName
@export var display_name: String
@export var description: String
@export var price: int
@export var modifiers: Array[StatModifier] = []
## Effekt-ID für nicht-statistische Mechaniken (z. B. &"credits_mult").
@export var effect_id: StringName = &""
@export var effect_value: float = 0.0
## Stapel-Limit pro Item-Typ. TODO(balancing): Platzhalter bis zur ersten Messreihe.
@export var max_stacks := 5
