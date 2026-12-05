class_name ItemData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var price: int = 10
@export var rarity: int = 0
@export var icon_color: Color = Color(0.6, 0.6, 0.6)
@export var modifiers: Array[StatModifier] = []
@export var effect_id: StringName = &""
@export var effect_value: float = 0.0
@export_multiline var effect_description: String = ""
