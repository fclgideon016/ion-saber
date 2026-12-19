class_name WeaponData
extends Resource
## Datenklasse einer Waffe (Spec §2.3): Tier-I-Basisprofil, eigene Kampfmechanik,
## Tier-Skalierung und Sockel-Progression. Feuermuster und Mechaniken sind Datenfelder,
## die der Kampf (battle/) interpretiert.

# TODO(tags): [spec-2.5] Tag-Sets und Synergie-Logik werden in Phase 2 ergänzt.

## M8a: Die Tier-Staffelung liegt in data/run_config.tres (RunState.config) —
## im Godot-Editor im Inspector anpassbar. MAX_TIER bleibt strukturelle Grenze.
const MAX_TIER := 4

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
	return base_damage * RunState.config.tier_damage_mult[clampi(tier, 1, MAX_TIER) - 1]


func cooldown(tier: int) -> float:
	var sps := shots_per_second * RunState.config.tier_sps_mult[clampi(tier, 1, MAX_TIER) - 1]
	return 1.0 / maxf(sps, 0.01)


func price_for_tier(tier: int) -> int:
	return int(round(price * RunState.config.tier_price_mult[clampi(tier, 1, MAX_TIER) - 1]))


func socket_count(tier: int) -> int:
	return int(RunState.config.tier_sockets[clampi(tier, 1, MAX_TIER) - 1])
