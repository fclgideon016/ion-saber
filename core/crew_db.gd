class_name CrewDB
extends RefCounted
## Feste Crew-Plätze (Design-Brief, Pixel-Umbau): 5 Positionen ohne Drag & Drop —
## die Crew sitzt fest und wird im Kampf nicht verschoben (No-Go: kein Crew-
## Micromanagement).
##
## Nutzerbeschluss (Pixel-Umbau): STRUKTUR + UI OHNE EFFEKT — die passiven
## Boni sind dokumentierte Neutral-Werte (+0 %); die Mechanik-Anbindung
## (Crew-Boni in RunState/Stats, Rekrutierung) folgt in Phase 3. Bewusst KEIN
## Eingriff in RunState/Stats/Gamelog, damit Bot-Messreihen vergleichbar bleiben.

## bonus_value: Neutral-Wert 0.0 — Anknüpfungspunkt für Phase 3 (StatType).
const CREW := [
	{"id": &"kapitaen", "name": "B. Vega", "role": "Kapitän",
		"bonus_text": "+0 % Schaden", "bonus_value": 0.0},
	{"id": &"ingenieur", "name": "R. Okonkwo", "role": "Ingenieur",
		"bonus_text": "+0 % Hüllenregen", "bonus_value": 0.0},
	{"id": &"waffenoffizier", "name": "S. Marlowe", "role": "Waffenoffizier",
		"bonus_text": "+0 % Angriffstempo", "bonus_value": 0.0},
	{"id": &"navigator", "name": "J. Ara", "role": "Navigator",
		"bonus_text": "+0 % Schildregen", "bonus_value": 0.0},
	{"id": &"funker", "name": "T. Idris", "role": "Funker",
		"bonus_text": "+0 % Credits", "bonus_value": 0.0},
]

## Feste Plätze sind immer voll besetzt (Start-Crew) — kein Zuweisen nötig.
static func count() -> int:
	return CREW.size()


static func entry(i: int) -> Dictionary:
	return CREW[i] if i >= 0 and i < CREW.size() else {}
