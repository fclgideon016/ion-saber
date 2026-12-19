class_name MetaBaseSystem
extends RefCounted
## Metabasis-System (M8d, STUB — Phase 3).
##
## Die Starbase/Metabasis (persistente Upgrades zwischen Runs) existiert noch
## nicht — Spec Phase 3: Starbase-Screen, Meta-Währung, permanente Boni.
## Dieses Modul ist der dokumentierte Anknüpfungspunkt: Meta-Progression
## persistent speichern (user://), RunStart-Boni als .tres (TODO(phase-3)).

## Kein persistenter Meta-Zustand vorhanden (Stub).
## Phase 3: user://meta_save.cfg + MetaUpgradeData-Ressourcen.


## RunStart-Bonus auf Start-Credits (Stub: neutral 0).
static func starting_credits_bonus() -> int:
	return 0


## RunStart-Bonus auf Stats (Stub: leer).
static func stat_bonuses() -> Dictionary:
	return {}
