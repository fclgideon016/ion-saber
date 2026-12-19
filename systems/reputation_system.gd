class_name ReputationSystem
extends RefCounted
## Reputations-System (M8d, STUB — Phase 3).
##
## Reputation/Fraktionen existieren im Spiel noch nicht (Spec Phase 3:
## Fraktionen, Ruf als Zugang zu Angeboten). Dieses Modul ist der
## dokumentierte Anknüpfungspunkt: Ruf-Wert in RunState anlegen, in
## reset_run() zurücksetzen, Fraktions-Definitionen als .tres (TODO(phase-3)).

## Ruf-Stufe (Stub: neutral 0 — keine Effekte).
static func reputation() -> int:
	return 0


## Preis-Multiplikator über Ruf (Stub: neutral 1.0).
static func price_multiplier() -> float:
	return 1.0
