class_name CrewRoleData
extends Resource
## Datenklasse eines festen Crew-Platzes (M8b, Editor-Umbau Phase C).
##
## Die Crew sitzt fest (5 Positionen, kein Drag & Drop — No-Go) und ist
## laut Nutzerbeschluss STRUKTUR + UI OHNE EFFEKT: bonus_value ist ein
## dokumentierter Neutral-Wert (0.0); die Mechanik-Anbindung (RunState/Stats,
## Rekrutierung) folgt in Phase 3.
##
## Dateien: data/crew/*.tres — im Godot-Editor im Inspector anpassbar
## (Name, Rolle, Bonus-Text, künftig Bonus-Wert/-Typ).

## Eindeutige ID (&"kapitaen", &"ingenieur", ...).
@export var id: StringName
## Angezeigter Name (z. B. "B. Vega").
@export var display_name: String = ""
## Rollenbezeichnung (z. B. "Kapitän").
@export var role: String = ""
## Bonus-Beschreibung fürs HUD/Tooltip (z. B. "+0 % Schaden").
@export var bonus_text: String = "+0 %"
## Neutral-Wert 0.0 — Anknüpfungspunkt für Phase 3 (StatType-Anbindung).
@export var bonus_value: float = 0.0
