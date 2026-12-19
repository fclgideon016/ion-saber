class_name MoraleSystem
extends RefCounted
## Moral-System (M8d, STUB — Phase 3).
##
## Die Moral wurde mit dem Pixel-Umbau aus dem HUD entfernt (Nutzerbeschluss,
## M3b: Energie-/Moral-Balken ENTFERNT). Dieses Modul ist der dokumentierte
## Anknüpfungspunkt für Phase 3: Moral-Wert in RunState anlegen, in reset_run()
## zurücksetzen, Effekte auf Kampf/Wirtschaft definieren (TODO(phase-3)).
##
## Bots/Messreihen: Solange der Stub neutral bleibt, sind Messreihen vergleichbar.

## Neutral-Wert — Phase 3: echter Moral-Zustand in RunState (TODO(phase-3)).
const MORALE_START := 100.0


## Aktuelle Moral (Stub: konstanter Neutral-Wert, keine Effekte).
static func morale() -> float:
	return MORALE_START


## Moral-Multiplikator auf Kampfwerte (Stub: neutral 1.0).
static func combat_multiplier() -> float:
	return 1.0


## Moral-Multiplikator auf Wirtschafts-Werte (Stub: neutral 1.0).
static func economy_multiplier() -> float:
	return 1.0
