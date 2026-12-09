class_name StatType

## Die 9 additiven Stats (Spec §2.8).
enum Type {
	DAMAGE,        ## Globale Waffen-Stärke; 100 = 100 % Waffenschaden
	CRIT_CHANCE,   ## Trefferchance in %
	CRIT_DAMAGE,   ## Bonus-Multiplikator bei Krit in %
	ATTACK_SPEED,  ## 100 = normales Waffentempo; Cooldown / (Wert / 100)
	HULL,          ## Max-HP des Spielerschiffs (Basis 100)
	SHIELD,        ## Zusätzliche Trefferpunkte vor der Hülle
	SHIELD_REGEN,  ## Schildpunkte pro Sekunde
	REFLECTOR,     ## % des erlittenen Schadens, der zurückgeht
	HULL_REGEN,    ## Hüllenpunkte pro Sekunde
}


const LABELS := {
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
