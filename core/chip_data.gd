class_name ChipData
extends RefCounted
## Chip-Datensatz (Spec §2.3/§2.4, Phase 2): passt in Waffen-Sockel.
## Sockel-Progression je Waffe: Tier I = 1, II = 2, III = 2, IV = 3
## (WeaponData.TIER_SOCKETS). Chips bleiben beim Tier-Upgrade erhalten.
## TODO(tags): Tag/Synergie-Anbindung folgt mit §2.5.

var id: StringName
var display_name: String
var description: String
## Effekt-Typ (Mechanik-Hook in P2b): &"splash", &"slow", &"shield_pierce",
## &"lifesteal", &"crit", &"tempo", &"cascade", &"resonance".
var effect_id: StringName
## Hauptwert des Effekts (Bedeutung je effect_id, alles TODO(balancing)).
var value_a: float = 0.0
## Sekundärwert (z. B. Dauer, Cap oder Trade-off).
var value_b: float = 0.0
