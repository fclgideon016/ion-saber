class_name Stats
extends RefCounted

var base: Dictionary = {}
var _flat: Dictionary = {}
var _percent: Dictionary = {}


func _init(base_values: Dictionary = {}) -> void:
	for stat in StatType.ALL:
		base[stat] = float(base_values.get(stat, 0.0))


func add_modifier(mod: StatModifier) -> void:
	var flat := mod.flat
	if mod.stat == StatType.Type.HULL or mod.stat == StatType.Type.SHIELD:
		flat = ceilf(flat)
	_flat[mod.stat] = float(_flat.get(mod.stat, 0.0)) + flat
	_percent[mod.stat] = float(_percent.get(mod.stat, 0.0)) + mod.percent


func get_value(stat: int) -> float:
	var flat: float = float(_flat.get(stat, 0.0))
	var percent: float = float(_percent.get(stat, 0.0))
	return float(base[stat]) + flat + percent


func get_int(stat: int) -> int:
	return int(round(get_value(stat)))
