class_name WeaponData
extends Resource
## Datenklasse einer Waffe (Spec §2.3): Tier-I-Basisprofil, eigene Kampfmechanik,
## Tier-Skalierung und Sockel-Progression. Feuermuster und Mechaniken sind Datenfelder,
## die der Kampf (battle/) interpretiert.

# TODO(tags): [spec-2.5] Tag-Sets und Synergie-Logik werden in Phase 2 ergänzt.

## Sockel-Progression nach Tier (Spec §2.3, Tabelle).
const TIER_SOCKETS := [1, 2, 2, 3]
const MAX_TIER := 4

## Tier-Skalierung der Werte (Index = Tier - 1).
## TODO(balancing): Multiplikatoren sind Platzhalter bis zur ersten Messreihe.
const TIER_DAMAGE_MULT := [1.0, 1.6, 2.4, 3.4]
const TIER_SPS_MULT := [1.0, 1.12, 1.25, 1.4]
## Preis-Multiplikator für Kopien höherer Tiers (Kauf in der Werft).
## TODO(balancing): Platzhalter bis zur ersten Wirtschafts-Messreihe.
const TIER_PRICE_MULT := [1.0, 1.8, 3.2, 5.6]

@export var id: StringName
@export var display_name: String
@export var base_damage: float
@export var shots_per_second: float
@export var price: int
## Eigenes Mechanik-Profil (z. B. &"rhythm_salvo", &"chain_jump") — interpretiert vom Kampf.
@export var mechanic_id: StringName = &""
@export var mechanic_params: Dictionary = {}
## Mechanik-Beschreibung im Spec-Wortlaut (§2.3) für Hover-Tooltips.
@export var mechanic_text: String = ""
## Projektilmuster: &"single", &"fan", &"ring", &"random_targets", &"beam".
@export var pattern: StringName = &"single"
@export var projectiles: int = 1


func damage(tier: int) -> float:
	return base_damage * float(TIER_DAMAGE_MULT[clampi(tier, 1, MAX_TIER) - 1])


func cooldown(tier: int) -> float:
	var sps := shots_per_second * float(TIER_SPS_MULT[clampi(tier, 1, MAX_TIER) - 1])
	return 1.0 / maxf(sps, 0.01)


func price_for_tier(tier: int) -> int:
	return int(round(price * float(TIER_PRICE_MULT[clampi(tier, 1, MAX_TIER) - 1])))


func socket_count(tier: int) -> int:
	return int(TIER_SOCKETS[clampi(tier, 1, MAX_TIER) - 1])
