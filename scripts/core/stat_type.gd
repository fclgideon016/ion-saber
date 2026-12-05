class_name StatType

enum Type {
	DAMAGE,
	CRIT_CHANCE,
	CRIT_DAMAGE,
	ATTACK_SPEED,
	HULL,
	SHIELD,
	SHIELD_REGEN,
	REFLECTOR,
	HULL_REGEN,
}

const ALL: Array = [
	Type.DAMAGE,
	Type.CRIT_CHANCE,
	Type.CRIT_DAMAGE,
	Type.ATTACK_SPEED,
	Type.HULL,
	Type.SHIELD,
	Type.SHIELD_REGEN,
	Type.REFLECTOR,
	Type.HULL_REGEN,
]

const IS_PERCENT: Dictionary = {
	Type.DAMAGE: true,
	Type.CRIT_CHANCE: true,
	Type.CRIT_DAMAGE: true,
	Type.ATTACK_SPEED: true,
	Type.REFLECTOR: true,
}

const COLORS: Dictionary = {
	Type.DAMAGE: Color(1.0, 0.48, 0.36),
	Type.CRIT_CHANCE: Color(1.0, 0.85, 0.29),
	Type.CRIT_DAMAGE: Color(1.0, 0.7, 0.28),
	Type.ATTACK_SPEED: Color(1.0, 0.62, 0.24),
	Type.HULL: Color(0.36, 0.85, 0.49),
	Type.SHIELD: Color(0.29, 0.66, 1.0),
	Type.SHIELD_REGEN: Color(0.48, 0.87, 1.0),
	Type.REFLECTOR: Color(0.81, 0.85, 0.91),
	Type.HULL_REGEN: Color(0.56, 0.91, 0.63),
}

const SPECIAL_COLOR := Color(1.0, 0.36, 0.62)

const DISPLAY_NAMES: Dictionary = {
	Type.DAMAGE: "Schaden",
	Type.CRIT_CHANCE: "Krit-Chance",
	Type.CRIT_DAMAGE: "Krit-Schaden",
	Type.ATTACK_SPEED: "Angriffstempo",
	Type.HULL: "Hülle",
	Type.SHIELD: "Schild",
	Type.SHIELD_REGEN: "Schildregen",
	Type.REFLECTOR: "Reflektor",
	Type.HULL_REGEN: "Hüllenregen",
}


static func format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return "%+d" % roundi(value)
	return "%+.1f" % value


static func format_modifier(mod: StatModifier) -> String:
	var stat_name: String = DISPLAY_NAMES.get(mod.stat, "???")
	if IS_PERCENT.get(mod.stat, false):
		return "%s%% %s" % [format_number(mod.percent), stat_name]
	return "%s %s" % [format_number(mod.flat), stat_name]
