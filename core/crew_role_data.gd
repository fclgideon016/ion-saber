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
## Neutral-Wert 0.0 — Mechanik-Anbindung seit M9 (Nutzerbeschluss: beide Kanäle).
## Kanal 1 — Stat: bonus_stat = StatType.Type-Index (-1 = kein Stat-Bonus),
## bonus_value wirkt je nach bonus_percent als Flat oder Prozent.
@export var bonus_stat: int = -1
## true = bonus_value ist Prozent (+X %), false = flat (+X).
@export var bonus_percent: bool = true
## Kanal 2 — Wirtschaft: effect_id wie bei Items (z. B. &"credits_mult"),
## bonus_value ist der Wert pro Stapel; wirkt über RunState.effect_total.
@export var bonus_effect_id: StringName = &""
## Der eine Wert für beide Kanäle (bleibt 0.0 bis zum Balancing).
@export var bonus_value: float = 0.0
