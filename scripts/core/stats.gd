class_name Stats
extends RefCounted

var base: Dictionary = {}
var _flat: Dictionary = {}
var _percent: Dictionary = {}


func _init(base_values: Dictionary = {}) -> void:
	for stat in StatType.ALL:
		base[stat] = float(base_values.get(stat, 0.0))


func add_modifier(mod: StatModifier) -> void:
	_flat[mod.stat] = float(_flat.get(mod.stat, 0.0)) + mod.flat
	_percent[mod.stat] = float(_percent.get(mod.stat, 0.0)) + mod.percent


func get_value(stat: int) -> float:
	var flat: float = float(_flat.get(stat, 0.0))
	var percent: float = float(_percent.get(stat, 0.0))
	return (float(base[stat]) + flat) * (1.0 + percent / 100.0)


func get_int(stat: int) -> int:
	return int(round(get_value(stat)))
