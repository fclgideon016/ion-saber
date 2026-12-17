extends Node
## Zentraler Signal-Bus (Autoload "Events").
## Systeme koppeln sich ausschließlich über diese Signale — keine harten Querverweise.

## Run-Lebenszyklus
signal run_started
signal run_ended(victory: bool)

## Ökonomie & Stats
signal credits_changed(credits: int)
signal stats_changed

## Tempo (1x / 2x / 4x, Spec §1.1)
signal speed_changed(multiplier: float)

## Knoten der Testzone (Phase 1 linear, Phase 3 Sternenkarte)
signal node_entered(node_index: int)
signal node_completed(node_index: int)

## Kampf (Spec §2.1)
signal battle_started(node_index: int)
signal battle_ended(node_index: int, victory: bool, duration: float)
signal enemy_killed(enemy_id: StringName)
signal hull_changed(hull: float, max_hull: float)
signal shield_changed(shield: float, max_shield: float)

## Waffen & Progression (Spec §2.3)
signal weapon_acquired(weapon_id: StringName, tier: int)
signal weapon_merged(weapon_id: StringName, from_tier: int, to_tier: int)
signal weapon_purchase_rejected(weapon_id: StringName, reason: StringName)

## Items (M7: Gamelog-Buchung)
signal item_acquired(item_id: StringName)

## Chips (P2b1: Picker + Klick-Equipping, Gamelog-Buchung)
signal chip_offered(node_index: int, offer_ids: Array)
signal chip_socketed(chip_id: StringName, slot_index: int)
signal chip_unsocketed(chip_id: StringName, slot_index: int)  ## M5: Abnahme (kostenlos) ins Inventar
signal chip_stored(chip_id: StringName)  ## Nutzerbeschluss: volle Sockel — Picker-Chip direkt ins Inventar
signal chip_credits_taken(amount: int)

## Artefakte (P2c: 1-aus-3 nach Knoten 5/11, Gamelog-Buchung)
signal artifact_offered(node_index: int, offer_ids: Array)
signal artifact_acquired(artifact_id: StringName)

## Werft-Reroll (MR5): cost = fixer Preis (12/25), reroll_index = 1./2. Einsatz.
signal shipyard_rerolled(cost: int, reroll_index: int)
