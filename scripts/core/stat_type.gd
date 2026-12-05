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


static func format_modifier(mod: StatModifier) -> String:
	var stat_name: String = DISPLAY_NAMES.get(mod.stat, "???")
	if IS_PERCENT.get(mod.stat, false):
		return "%+d%% %s" % [roundi(mod.percent), stat_name]
	return "%+d %s" % [roundi(mod.flat), stat_name]
