class_name ChipData
extends Resource
## Chip-Datensatz (Spec §2.3/§2.4, Phase 2): passt in Waffen-Sockel.
## Sockel-Progression je Waffe: Tier I = 1, II = 2, III = 2, IV = 3
## (WeaponData.TIER_SOCKETS). Chips bleiben beim Tier-Upgrade erhalten.
## Editor-Umbau (MR7): Chips liegen als .tres unter res://data/chips.
## TODO(tags): Tag/Synergie-Anbindung folgt mit §2.5.
##
## Achtung: Die MECHANIK-Werte (Tempo-Malus, Resonanz-Bonus ...) liest der
## Kampfcode aus den ChipsDB-Konstanten — beim Ändern der .tres-Werte die
## Konstanten in chip_db.gd mitschalten (TODO(mr7): einen Kanon schaffen).

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
## Effekt-Typ (Mechanik-Hook in P2b): &"splash", &"slow", &"shield_pierce",
## &"lifesteal", &"crit", &"tempo", &"cascade", &"resonance".
@export var effect_id: StringName = &""
## Hauptwert des Effekts (Bedeutung je effect_id, alles TODO(balancing)).
@export var value_a: float = 0.0
## Sekundärwert (z. B. Dauer, Cap oder Trade-off).
@export var value_b: float = 0.0
