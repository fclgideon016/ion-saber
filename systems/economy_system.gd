class_name EconomySystem
extends RefCounted
## Wirtschafts-System (M8d, Editor-Umbau Phase C): reine Berechnungen der
## Credits-Ströme — zustandslos, Werte aus data/run_config.tres und
## RunState.effect_total (Artefakte/Items).
##
## Bewusst KEIN Autoload: Credits-BESTAND lebt in RunState (Spec §2.8);
## dieses Modul fasst nur die Wirtschafts-Formeln zusammen.

## Knotenbelohnung nach Sieg (Spec §2.8): Flachbetrag aus der RunConfig,
## skaliert über die einheitlichen Effekt-Multiplikatoren (Messreihe-3-Beschluss):
## Schrott-Alchemist (−50 %, node_reward) + Knoten-Manifest (+20 %/Stapel, node_reward).
static func node_reward() -> int:
	var reward := int(round(RunState.config.node_credit_reward
		* (1.0 + RunState.effect_total(&"node_reward_mult") + RunState.effect_total(&"node_reward"))))
	return maxi(reward, 0)


## Wrack-Loot (M10): node_credit_reward × wreck_loot_mult, ±20 % gewürfelt —
## Wracks sind riskant (Hinterhalt nach Gewichten) und entsprechend lohnend.
static func wreck_loot() -> int:
	var base := float(RunState.config.node_credit_reward) * RunState.config.wreck_loot_mult
	return maxi(int(round(base * randf_range(0.8, 1.2))), 1)


## Preis inkl. Werft-Inflation: +price_growth pro erreichtem Knoten
## (Knoten 4/7/10 -> ×1,3/1,6/1,9 bei 10 %). Fixpreis-Angebote (Reparatur,
## Reroll) nehmen bewusst NICHT daran teil (Nutzerbeschluss MR5).
static func inflated_price(base_price: int) -> int:
	var factor := 1.0 + RunState.config.price_growth * float(RunState.node_index - 1)
	return int(round(float(base_price) * factor))
