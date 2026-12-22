class_name RunConfigData
extends Resource
## Zentrale Run-/Balancing-Konfiguration (M8a, Editor-Umbau Phase C).
##
## EINE Quelle der Wahrheit für alle hartcodierten Zahlen aus Kampf (Rampe),
## Zone (Start-Credits, Knotenzahl), Werft (Reparatur/Reroll/Inflation) und
## Tier-Staffelung (Waffen-Skalierung). Wird von RunState als Autoload-Bezug
## geladen (data/run_config.tres) und im Godot-Editor im Inspector angepasst.
##
## Kanon-Regel: Der Kampf-/Wirtschaftscode liest AUSSCHLIESSLICH diese Werte.
## Nach Änderungen: python3 tools/gen_data_doc.py (Doku synchron halten).
##
## Hinweis Bot-Messreihen: Werte hier ändern das Verhalten — für vergleichbare
## Messreihen die .tres unverändert lassen.

@export_group("Zone & Start")
## Start-Credits eines Runs (Spec §2.8).
@export var starting_credits: int = 40
## Knoten pro Zone (Testzone: 16, Overlord-Verband an Knoten 16).
@export var nodes_per_zone: int = 16
## Flache Knotenbelohnung nach Sieg (Spec §2.8), vor Multiplikatoren.
@export var node_credit_reward: int = 10
## Credits-Ausweichoption im Chip-Picker, wenn alle Sockel voll sind (P2b1).
@export var chip_credits_fallback: int = 30
## M10: Wrack-Loot = node_credit_reward × wreck_loot_mult (±20 % Würfel).

@export_group("Kampf-Rampe (Gegner)")
## Gegner-Schaden-Faktor an Knoten 1 (linear bis enemy_damage_end).
@export var enemy_damage_start: float = 0.30
## Gegner-Schaden-Faktor an ramp_late_from (Phase-1-Ende).
@export var enemy_damage_end: float = 0.48
## Gegner-Schaden-Faktor an Knoten nodes_per_zone (Phase-2-Ende).
@export var enemy_damage_late_end: float = 0.80
## Knoten, ab dem die steile zweite Rampe beginnt (MR5-Beschluss).
@export var ramp_late_from: int = 10
## Gegner-HP-Faktor an Knoten 1 (Früh-Tempo, MR5: 5-7-s-Kämpfe).
@export var enemy_hp_early_mult: float = 0.35
## Knoten, bis zu dem die Früh-HP auf 1,0 anläuft.
@export var ramp_early_to: int = 6
## Gegner-HP-Faktor an Knoten nodes_per_zone (Spät-Attraktion).
@export var enemy_hp_late_mult: float = 1.8
## Zusätzlicher HP-Multiplikator OBEN auf Boss-Gegner (is_boss).
@export var boss_hp_mult: float = 4.0

@export_group("Notfall-Sicherung")
## Kampfzeit (s), ab der die Notfall-Sicherung hochskaliert.
@export var emergency_time: float = 90.0
## Intervall (s) je Notfall-Stufe.
@export var emergency_step: float = 15.0
## Schadens-Bonus je Notfall-Stufe (+40 % pro Stufe).
@export var emergency_bonus: float = 0.4

@export_group("Werft")
## Reparatur-Chunk in HP.
@export var repair_amount: float = 120.0
## Preis eines Reparatur-Chunks in Credits.
@export var repair_cost: int = 60
## Gestaffelte Reroll-Preise (je Nutzung eine Stufe weiter).
@export var reroll_costs: Array[int] = [12, 25]
## Preis-Inflation je erreichtem Knoten (+10 % = 0.10).
@export var price_growth: float = 0.10
## Anzahl der Karten im Werft-Angebot.
@export var card_count: int = 4
## M10: Wrack-Loot-Multiplikator (Loot vs. Hinterhalt wird am Knoten gewürfelt).
@export var wreck_loot_mult: float = 4.0

@export_group("Tier-Staffelung (Waffen)")
## Schaden-Multiplikator je Tier (Index = Tier - 1).
@export var tier_damage_mult: Array[float] = [1.0, 1.6, 2.4, 3.4]
## Schüsse/s-Multiplikator je Tier.
@export var tier_sps_mult: Array[float] = [1.0, 1.12, 1.25, 1.4]
## Preis-Multiplikator je Tier (Kauf höherer Tiers).
@export var tier_price_mult: Array[float] = [1.0, 1.8, 3.2, 5.6]
## Sockel je Tier (Spec §2.3, Tabelle).
@export var tier_sockets: Array[int] = [1, 2, 2, 3]
