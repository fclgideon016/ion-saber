class_name Stats
extends RefCounted
## Additive Stat-Berechnung nach Spec §2.8:
##   Endwert = (Basis + Flat) * (1.0 + Prozent / 100)
## Alle Systeme (HUD, Waffen, Kampf) lesen Stats ausschließlich über diese Klasse.

## Basiswerte des Spielerschiffs. Schaden/Angriffstempo basieren auf 100 (= 100 %),
## Hülle auf 100 (Spec §2.8). Feintuning zentral hier.
const PLAYER_BASE_STATS := {
	StatType.Type.DAMAGE: 100.0,
	StatType.Type.CRIT_CHANCE: 5.0,
	StatType.Type.CRIT_DAMAGE: 50.0,
	StatType.Type.ATTACK_SPEED: 100.0,
	## TODO(balancing): Hülle auf 200 (Spec-Basis 100) — Reparatur-Ökonomie lebt.
	StatType.Type.HULL: 200.0,
	StatType.Type.SHIELD: 20.0,
	## TODO(balancing): Schildregen bewusst über Spec-Basiswert (1,0) auf 4,0 —
	## M4b-Nachjustierung (2. Stufe): Sustain soll Schild-frontrunning tragfähig machen.
	StatType.Type.SHIELD_REGEN: 4.0,
	StatType.Type.REFLECTOR: 0.0,
	## TODO(balancing): Hüllenregen auf 0 — Reparatur in der Werft (1 Credit / 2 HP)
	## soll die einzige verlässliche Hüllenquelle sein; nur die Regeneration-Items
	## (Reaktiv-Panzerung, Notfall-Reparaturdrohne) geben wieder Hüllenregen.
	StatType.Type.HULL_REGEN: 0.0,
}

var _base: Dictionary
var _flat: Dictionary = {}
var _percent: Dictionary = {}


func _init(base: Dictionary = PLAYER_BASE_STATS) -> void:
	_base = base.duplicate()


func reset() -> void:
	_flat.clear()
	_percent.clear()


func add_modifier(mod: StatModifier) -> void:
	_flat[mod.stat] = float(_flat.get(mod.stat, 0.0)) + mod.flat
	_percent[mod.stat] = float(_percent.get(mod.stat, 0.0)) + mod.percent


func get_value(stat: StatType.Type) -> float:
	var base := float(_base.get(stat, 0.0))
	var flat := float(_flat.get(stat, 0.0))
	var percent := float(_percent.get(stat, 0.0))
	return (base + flat) * (1.0 + percent / 100.0)


func get_value_int(stat: StatType.Type) -> int:
	return int(round(get_value(stat)))
