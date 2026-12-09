class_name StatModifier
extends Resource
## Ein einzelner Stat-Bonus (Flat und/oder Prozent).
## Prozent ist in Prozentpunkten gemeint (8.0 = +8 %) und multipliziert
## über den Endwert: Endwert = (Basis + Flat) * (1 + Prozent / 100) — Spec §2.8.

# TODO(tags): Tags/Sets greifen später auf Modifier-Gruppen zu.
@export var stat: StatType.Type = StatType.Type.DAMAGE
@export var flat: float = 0.0
@export var percent: float = 0.0


func _init(p_stat: StatType.Type = StatType.Type.DAMAGE, p_flat: float = 0.0, p_percent: float = 0.0) -> void:
	stat = p_stat
	flat = p_flat
	percent = p_percent


func describe() -> String:
	var parts: Array[String] = []
	if absf(flat) > 0.001:
		parts.append("%+.0f %s" % [flat, StatType.LABELS[stat]])
	if absf(percent) > 0.001:
		parts.append("%+.0f%% %s" % [percent, StatType.LABELS[stat]])
	return ", ".join(parts)
