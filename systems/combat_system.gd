class_name CombatSystem
extends RefCounted
## Kampf-System (M8d, Editor-Umbau Phase C): reine Berechnungen der Zonen-Rampe
## für Gegner-Schaden und Gegner-HP — zustandslos, Werte aus data/run_config.tres
## (RunState.config). Battlefield/EnemyShip delegieren hierher.
##
## Bewusst KEIN Autoload: Der Run-Zustand bleibt in RunState (Spec §1.1);
## dieses Modul fasst nur die Kampf-Formeln zusammen.

## Gegner-Schaden-Faktor am Knoten (Zweiphasen-Rampe, M4b/MR5):
## Phase 1 linear enemy_damage_start -> enemy_damage_end bis ramp_late_from,
## Phase 2 steiler bis enemy_damage_late_end am Zonen-Ende.
static func enemy_damage_scale(node_index: int) -> float:
	var cfg := RunState.config
	var node := float(clampi(node_index, 1, cfg.nodes_per_zone))
	if node <= float(cfg.ramp_late_from):
		var t := (node - 1.0) / float(cfg.ramp_late_from - 1)
		return lerpf(cfg.enemy_damage_start, cfg.enemy_damage_end, t)
	var t_late := (node - float(cfg.ramp_late_from)) / float(cfg.nodes_per_zone - cfg.ramp_late_from)
	return lerpf(cfg.enemy_damage_end, cfg.enemy_damage_late_end, t_late)


## Gegner-HP-Faktor am Knoten (MR5): Früh-Anlauf enemy_hp_early_mult -> 1,0
## bis ramp_early_to, flach bis ramp_late_from, dann linear bis
## enemy_hp_late_mult am Zonen-Ende (Boss zusätzlich boss_hp_mult, EnemyShip).
static func enemy_hp_scale(node_index: int) -> float:
	var cfg := RunState.config
	var node := float(clampi(node_index, 1, cfg.nodes_per_zone))
	if node <= float(cfg.ramp_early_to):
		var t_early := (node - 1.0) / float(cfg.ramp_early_to - 1)
		return lerpf(cfg.enemy_hp_early_mult, 1.0, t_early)
	if node <= float(cfg.ramp_late_from):
		return 1.0
	var t_late := (node - float(cfg.ramp_late_from)) / float(cfg.nodes_per_zone - cfg.ramp_late_from)
	return lerpf(1.0, cfg.enemy_hp_late_mult, t_late)
