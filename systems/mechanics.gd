class_name Mechanics
extends RefCounted
## Mechanik-Registry (M11) — EINE Quelle für ALLE Spiel-Mechaniken.
##
## Hier ist jede Mechanik-ID registriert, die im Spiel existiert, mit
## Namen, Beschreibung, Parametern und Wirkort im Code:
##   waffen    — mechanic_id aus data/weapons/*.tres (immer aktiv)
##   items     — effect_id aus data/items/*.tres (leer = reine StatModifier)
##   chips     — effect_id aus data/chips/*.tres (nur wenn eingesetzt)
##   crew      — bonus_stat / bonus_effect_id aus data/crew/*.tres
##   artefakte — modifiers / effects aus data/artifacts/*.tres
##
## Die WERTE selbst bleiben in den .tres (Kanon M7a/M8a) — dieses Skript
## dokumentiert, welche Mechanik existiert, was sie tut und wo sie wirkt.
## Die Logik wohnt seit M11b ebenfalls hier (statische Funktionen); player_ship/
## battlefield/run_state rufen nur noch Mechanics.* auf.
##
## Dump: `tools/dump_mechanics.gd` schreibt diese Registry als
## docs/mechanics.json (headless Godot, committed) — docs/DATEN-UEBERSICHT.md
## liest sie via tools/gen_data_doc.py.
##
## Neue Mechanik hinzufügen:
##   1. Hier einen Eintrag in REGISTRY ergänzen (Kategorie, id, Name, Text,
##      Parameter, Wirkort).
##   2. Logik-Funktion an dem im Eintrag genannten Wirkort anlegen (ab M11b:
##      als static func in dieser Datei).
##   3. `python3 tools/gen_sector_map.py` NICHT nötig — stattdessen
##      headless-Godot-Dump + `python3 tools/gen_data_doc.py` neu generieren.

## Feste Kategorien-Reihenfolge für Docs/Dump.
const CATEGORY_ORDER: Array[StringName] = [&"waffen", &"items", &"chips", &"crew", &"artefakte"]

## Deutsche Kategorien-Labels (Docs/JSON).
const CATEGORY_LABELS: Dictionary = {
	&"waffen": "Waffen-Mechaniken",
	&"items": "Item-Effekte",
	&"chips": "Chip-Effekte",
	&"crew": "Crew-Boni",
	&"artefakte": "Artefakt-Effekte",
}


## --- REGISTRY -----------------------------------------------------------------
## Eintrag-Schlüssel: kategorie, id, name, text, params, wirkort.
## params = dokumentierte Parameter mit den Defaults aus dem Code —
## die laufenden Werte kommen aus den .tres (Inspector).
const REGISTRY: Array[Dictionary] = [
	# ---- WAFFEN (mechanic_id, data/weapons/*.tres) --------------------------
	{
		"kategorie": &"waffen",
		"id": &"chain_jump",
		"name": "Bogen-Emitter — Ketten-Übersprung",
		"text": "Ketten-Übersprung: Springt auf bis zu 2 weitere Gegner über (je 65 % Schaden); jeder Übersprung überlädt das Ziel leicht (+15 % Schaden beim nächsten Treffer auf dieses Ziel).",
		"params": {"max_jumps": 2, "jump_mult": 0.65},
		"wirkort": "Mechanics.fire_weapon → battlefield (Ketten-Treffer)",
	},
	{
		"kategorie": &"waffen",
		"id": &"rhythm_salvo",
		"name": "Impuls-Repeater — Rhythmus-Salve",
		"text": "Rhythmus-Salve: Jeder 4. Schuss feuert eine Doppelsalve (2x 80 % Schaden) und erhöht das Angriffstempo dieser Waffe bis Kampfende um +3 % (max. +30 %).",
		"params": {"every_n": 4, "salvo_mult": 0.8, "tempo_per_proc": 3.0, "tempo_max": 30.0},
		"wirkort": "Mechanics.fire_weapon (Doppelsalve + tempo_bonus)",
	},
	{
		"kategorie": &"waffen",
		"id": &"focus_escalation",
		"name": "Phasen-Lanze — Fokus-Eskalation",
		"text": "Fokus-Eskalation: Jeder ununterbrochene Treffer auf dasselbe Ziel steigert den Schaden um +20 % pro Stapel (max. +100 %); bei Zielwechsel bleibt die Hälfte der Stapel erhalten.",
		"params": {"stack_bonus": 20.0, "max_stacks": 5, "keep_on_switch": 0.5},
		"wirkort": "Mechanics.fire_weapon (fire_beam + focus_stacks)",
	},
	{
		"kategorie": &"waffen",
		"id": &"armor_piercing",
		"name": "Schwerer Rail-Beschleuniger — Panzerbrecher-Impuls",
		"text": "Panzerbrecher-Impuls: +40 % Schaden gegen gegnerische Schilde; durchbricht ein Schuss ein Schild oder zerstört einen Gegner, wird die laufende Abklingzeit sofort um 50 % verkürzt.",
		"params": {"shield_bonus_pct": 40.0},
		"wirkort": "Mechanics.fire_weapon (opts) + battlefield.hit_enemy (Schildbonus) + battlefield (Cooldown-Rabatt)",
	},
	{
		"kategorie": &"waffen",
		"id": &"siphon",
		"name": "Siphon-Pulsar — Energie-Absaugung",
		"text": "Energie-Absaugung: Stellt pro Treffer 2 eigenes Schild wieder her; bei bereits vollem Schild wird der Überschuss als +6 Bonus-Schaden auf denselben Treffer entladen.",
		"params": {"siphon_gain": 2.0, "overflow_bonus_damage": 6.0},
		"wirkort": "Mechanics.fire_weapon (opts) + battlefield.hit_enemy (Schild-Gewinn/Überschuss)",
	},
	{
		"kategorie": &"waffen",
		"id": &"splitter_focus",
		"name": "Streusalven-Werfer — Splitter-Fokus",
		"text": "Splitter-Fokus: Feuert 4 Mikro-Projektile auf zufällige Ziele; treffen mindestens 3 Projektile dasselbe Ziel, löst dort eine Sekundär-Detonation (10 Flächenschaden an allen Gegnern) aus.",
		"params": {"projectiles": 4, "detonation_min_hits": 3, "detonation_damage": 10.0},
		"wirkort": "Mechanics.fire_weapon (Volley) + battlefield._splitter_check (Detonation)",
	},
	{
		"kategorie": &"waffen",
		"id": &"impulse_cascade",
		"name": "Taktischer Taktgeber — Impuls-Kaskade",
		"text": "Impuls-Kaskade: Jeder 3. Schuss verkürzt die laufende Abklingzeit der Waffe im nächsten Slot um 25 % (bei Solo-Waffe die eigene nächste Abklingzeit um 25 %).",
		"params": {"every_n": 3, "cooldown_cut_pct": 25.0},
		"wirkort": "Mechanics.fire_weapon → Mechanics.next_runtime (Cooldown-Kürzung)",
	},
	# ---- ITEMS (effect_id, data/items/*.tres) --------------------------------
	{
		"kategorie": &"items",
		"id": &"credits_mult",
		"name": "Bergungs-Scanner / Fracht-Gondel — Credits-Multiplikator",
		"text": "+10 % (Scanner) bzw. +15 % (Gondel) Credits nach Kämpfen, pro Stapel; die Item-Stat-Nachteile (−5 Hülle / −4 Schild) stehen im .tres.",
		"params": {"bergungs_scanner": 0.1, "fracht_gondel": 0.15},
		"wirkort": "RunState.effect_total (Mechanics.effect_total) → Mechanics.kill_credits",
	},
	{
		"kategorie": &"items",
		"id": &"node_reward_mult",
		"name": "Knoten-Manifest — Knotenbelohnungs-Multiplikator",
		"text": "+20 % Knotenbelohnung pro Stapel (−6 max. Hülle als Nachteil im .tres).",
		"params": {"wert_pro_stapel": 0.2},
		"wirkort": "RunState.effect_total → main (Knotenbelohnung nach Kampf)",
	},
	{
		"kategorie": &"items",
		"id": &"fokus_linse",
		"name": "Fokus-Linse — reine Stat-Modifier",
		"text": "+18 % Krit-Schaden und +5 % Schaden, aber −4 % Angriffstempo.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"items",
		"id": &"kondensator_bank",
		"name": "Kondensator-Bank — reine Stat-Modifier",
		"text": "+10 max. Schild und +1 Schildregen/s, aber −5 max. Hülle.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"items",
		"id": &"notfall_reparaturdrohne",
		"name": "Notfall-Reparaturdrohne — reine Stat-Modifier",
		"text": "+1,2 Hüllenregen/s und +8 max. Hülle, aber −0,8 Schildregen/s.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"items",
		"id": &"reaktiv_panzerung",
		"name": "Reaktiv-Panzerung — reine Stat-Modifier",
		"text": "+12 max. Hülle und +0,8 Hüllenregen/s, aber −3 % Angriffstempo.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"items",
		"id": &"reflektor_spiegelplatte",
		"name": "Reflektor-Spiegelplatte — reine Stat-Modifier",
		"text": "+12 Reflektor und +6 max. Schild, aber −3 % Schaden.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"items",
		"id": &"turbinen_injektor",
		"name": "Turbinen-Injektor — reine Stat-Modifier",
		"text": "+10 % Angriffstempo für alle Waffen, aber −4 % Krit-Schaden.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"items",
		"id": &"uebertaktete_zieloptik",
		"name": "Übertaktete Zieloptik — reine Stat-Modifier",
		"text": "+8 % Schaden und +5 % Krit-Chance, aber −4 max. Schild.",
		"params": {},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	# ---- CHIPS (effect_id, data/chips/*.tres) --------------------------------
	{
		"kategorie": &"chips",
		"id": &"shield_pierce",
		"name": "Brecher-Chip — Schild-Durchdringung",
		"text": "Diese Waffe ignoriert 35 % des Gegner-Schilds.",
		"params": {"pierce_pct": 35.0},
		"wirkort": "battlefield.hit_enemy (Schild-Absorption)",
	},
	{
		"kategorie": &"chips",
		"id": &"cascade",
		"name": "Kaskaden-Chip — Fremd-Abklingzeit kürzen",
		"text": "Jeder 4. Schuss dieser Waffe verkürzt die laufende Abklingzeit ALLER anderen Waffen um 20 %.",
		"params": {"every_n": 4, "cut_pct": 20.0},
		"wirkort": "Mechanics.apply_cascade (nach dem Schuss, kein Selbst-Trigger)",
	},
	{
		"kategorie": &"chips",
		"id": &"crit",
		"name": "Krit-Chip — Waffen-lokaler Krit-Bonus",
		"text": "+10 Krit-Chance und +25 Krit-Schaden für diese Waffe.",
		"params": {"chance_bonus": 10.0, "dmg_bonus": 25.0},
		"wirkort": "battlefield.hit_enemy (globaler Krit-Roll + Bonus aus opts)",
	},
	{
		"kategorie": &"chips",
		"id": &"slow",
		"name": "Kryo-Chip — Ziel verlangsamen",
		"text": "Treffer dieser Waffe verlangsamen das Angriffstempo des Ziels um 12 % für 2 s (Cap: ein Slow pro Ziel).",
		"params": {"slow_pct": 12.0, "dauer_s": 2.0},
		"wirkort": "battlefield.hit_enemy → EnemyShip.apply_chip_slow",
	},
	{
		"kategorie": &"chips",
		"id": &"resonance",
		"name": "Resonanz-Chip — Schaden je Treffer",
		"text": "Jeder Treffer erhöht den Schaden dieser Waffe bis Kampfende um +5 % (max. 10 Stapel, Reset bei Kampfstart).",
		"params": {"pro_stapel_pct": 5.0, "max_stapel": 10.0},
		"wirkort": "Mechanics.chip_damage_mult (Multiplikator) + battlefield.hit_enemy (Stapel +1)",
	},
	{
		"kategorie": &"chips",
		"id": &"lifesteal",
		"name": "Saug-Chip — Schaden heilt",
		"text": "8 % des Schadens dieser Waffe heilen die Hülle (max. 40 HP pro Kampf).",
		"params": {"heil_pct": 8.0, "cap_pro_kampf": 40.0},
		"wirkort": "battlefield.hit_enemy (Heilung mit Kampf-Cap)",
	},
	{
		"kategorie": &"chips",
		"id": &"splash",
		"name": "Splitter-Chip — Flächenschaden",
		"text": "Treffer dieser Waffe verursachen zusätzlich 25 % ihres Schadens als Splash an angrenzenden Gegnern.",
		"params": {"splash_pct": 25.0},
		"wirkort": "battlefield.hit_enemy → _chip_splash (Basis-Radius 120 px)",
	},
	{
		"kategorie": &"chips",
		"id": &"tempo",
		"name": "Turbo-Chip — Tempo-Trade-off",
		"text": "+15 % Angriffstempo für diese Waffe, aber −10 % Schaden.",
		"params": {"tempo_pct": 15.0, "schaden_malus_pct": 10.0},
		"wirkort": "Mechanics.chip_damage_mult (Schadens-Malus) + Abklingzeit-Tick (Mechanics.chip_tempo_pct)",
	},
	# ---- CREW (bonus_stat / bonus_effect_id, data/crew/*.tres) ---------------
	{
		"kategorie": &"crew",
		"id": &"kapitaen",
		"name": "B. Vega — Kapitän",
		"text": "Stat-Kanal: +0 % Schaden (StatType DAMAGE) — Werte im .tres (bonus_value) hochsetzen, um zu wirken.",
		"params": {"bonus_stat": "DAMAGE", "bonus_percent": true, "bonus_value": 0.0},
		"wirkort": "Mechanics.crew_stat_modifiers → RunState.reset_run + RunState.crew_effect",
	},
	{
		"kategorie": &"crew",
		"id": &"waffenoffizier",
		"name": "S. Marlowe — Waffenoffizier",
		"text": "Stat-Kanal: +0 % Angriffstempo (StatType ATTACK_SPEED).",
		"params": {"bonus_stat": "ATTACK_SPEED", "bonus_percent": true, "bonus_value": 0.0},
		"wirkort": "Mechanics.crew_stat_modifiers → RunState.reset_run + RunState.crew_effect",
	},
	{
		"kategorie": &"crew",
		"id": &"navigator",
		"name": "J. Ara — Navigator",
		"text": "Stat-Kanal: +0 % Schildregen (StatType SHIELD_REGEN).",
		"params": {"bonus_stat": "SHIELD_REGEN", "bonus_percent": true, "bonus_value": 0.0},
		"wirkort": "Mechanics.crew_stat_modifiers → RunState.reset_run + RunState.crew_effect",
	},
	{
		"kategorie": &"crew",
		"id": &"ingenieur",
		"name": "R. Okonkwo — Ingenieur",
		"text": "Stat-Kanal: +0 % Hüllenregen (StatType HULL_REGEN).",
		"params": {"bonus_stat": "HULL_REGEN", "bonus_percent": true, "bonus_value": 0.0},
		"wirkort": "Mechanics.crew_stat_modifiers → RunState.reset_run + RunState.crew_effect",
	},
	{
		"kategorie": &"crew",
		"id": &"funker",
		"name": "T. Idris — Funker",
		"text": "Wirtschaftskanal: +0 % Credits (effect_id credits_mult) — wirkt über RunState.effect_total.",
		"params": {"bonus_effect_id": "credits_mult", "bonus_value": 0.0},
		"wirkort": "RunState.effect_total (Mechanics.effect_total) → Mechanics.kill_credits",
	},
	# ---- ARTEFAKTE (modifiers / effects, data/artifacts/*.tres) --------------
	{
		"kategorie": &"artefakte",
		"id": &"aegis_inverter",
		"name": "Aegis-Inverter — Reflektor-Trade-off",
		"text": "Reflektor +100 % — erlittener Schaden wird zur Hälfte zurückgespiegelt; dafür fällt der Schildregen auf 0.",
		"params": {"reflektor_pct": 100.0, "schildregen_flat": -100.0},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
	{
		"kategorie": &"artefakte",
		"id": &"instabiler_resonanzkern",
		"name": "Instabiler Resonanzkern — Selbstschaden",
		"text": "+100 % Schaden; jeder eigene Treffer hat 10 % Chance, 3 Hülle Selbstschaden zu verursachen.",
		"params": {"self_damage_chance": 10.0, "self_damage": 3.0},
		"wirkort": "battlefield.hit_enemy (Selbstschaden-Roll je Treffer)",
	},
	{
		"kategorie": &"artefakte",
		"id": &"kaskaden_kondensator",
		"name": "Kaskaden-Kondensator — Splash-Radius",
		"text": "Splitter-Splash-Radius +80 %, aber Angriffstempo −10 %.",
		"params": {"splash_radius": 0.8},
		"wirkort": "Mechanics.splash_radius → battlefield._chip_splash (Radius-Faktor)",
	},
	{
		"kategorie": &"artefakte",
		"id": &"schrott_alchemist",
		"name": "Schrott-Alchemist — Kill-Credits-Trade-off",
		"text": "+50 % Credits je Abschuss, aber −50 % Knotenbelohnung.",
		"params": {"kill_credits": 0.5, "node_reward": -0.5},
		"wirkort": "RunState.effect_total → Kill-Credits + Knotenbelohnung",
	},
	{
		"kategorie": &"artefakte",
		"id": &"ueberladungs_relais",
		"name": "Überladungs-Relais — Tempo/Hülle-Trade-off",
		"text": "+40 % Angriffstempo, aber −25 % maximale Hülle.",
		"params": {"angriffstempo_pct": 40.0, "huelle_pct": -25.0},
		"wirkort": "RunState.stats (StatModifier, kein Effekt-Kanal)",
	},
]


## --- Accessors ----------------------------------------------------------------


## Alle Registry-Einträge (in CATEGORY_ORDER-Reihenfolge).
static func entries() -> Array[Dictionary]:
	return REGISTRY


## Alle Einträge einer Kategorie (z. B. &"waffen").
static func entries_by_category(kategorie: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in REGISTRY:
		if e.get("kategorie", &"") == kategorie:
			out.append(e)
	return out


## Registrierter Eintrag zu einer Mechanik-ID (leeres Dictionary, wenn unbekannt).
static func info(id: StringName) -> Dictionary:
	for e in REGISTRY:
		if e.get("id", &"") == id:
			return e
	return {}


## Ist eine Mechanik-ID registriert?
static func has(id: StringName) -> bool:
	return not info(id).is_empty()


## Deutsche Bezeichnung einer Kategorie.
static func category_label(kategorie: StringName) -> String:
	return str(CATEGORY_LABELS.get(kategorie, kategorie))


## --- Logik (M11b) --------------------------------------------------------------
## Ab M11b wohnt die Mechanik-LOGIK ebenfalls hier — player_ship /
## battlefield / run_state rufen nur noch auf. Werte kommen weiterhin
## aus den .tres (Kanon M7a/M8a); hier steht nur die Formel.
##
## Hinweis: WeaponRuntime ist eine innere Klasse von player_ship.gd —
## die rt-Parameter sind bewusst untypisiert (ducks auf shot_counter,
## resonance_stacks, tempo_bonus, focus_stacks, cooldown_left u. a.).

## Basis-Radius des Splitter-Splashs in px (Kaskaden-Kondensator skaliert
## darauaf, s. splash_radius()).
const SPLASH_RADIUS := 120.0


## --- Chip-Grundlagen (vorher player_ship._chip_*) ------------------------------

## Chip-IDs des Waffen-Slots (leer bei leerem/unbekanntem Slot, slot_index -1).
static func chip_ids(slot_index: int) -> Array:
	return RunState.chips_in_slot(slot_index) if slot_index >= 0 else []


## Mechanik-Wert eines Chips im Slot (Kanon M7a: AUSSCHLIESSLICH aus dem
## .tres — value_a oder value_b). Liefert 0.0, wenn der Chip nicht gesteckt ist.
static func chip_value(slot_index: int, effect_id: StringName, use_value_b := false) -> float:
	for chip_id in chip_ids(slot_index):
		var chip: ChipData = ChipsDB.get_by_id(chip_id)
		if chip != null and chip.effect_id == effect_id:
			return float(chip.value_b if use_value_b else chip.value_a)
	return 0.0


## Turbo-Chip: +X %% Angriffstempo für genau diese Waffe (Abklingzeit-Tick).
static func chip_tempo_pct(slot_index: int) -> float:
	return chip_value(slot_index, &"tempo")


## Schadens-Multiplikator aus Chips (vorher in _try_fire): Turbo-Malus
## (Trade-off, value_b) × Resonanz (je Stapel +X %, value_a).
static func chip_damage_mult(slot_index: int, resonance_stacks: int) -> float:
	var mult := 1.0
	if chip_ids(slot_index).has(&"turbo_chip"):
		mult *= 1.0 - chip_value(slot_index, &"tempo", true) / 100.0
	mult *= 1.0 + float(resonance_stacks) * chip_value(slot_index, &"resonance") / 100.0
	return mult


## Treffer-Effekte (Splash/Slow/Pierce/Saug/Krit/Resonanz-Cap) aus den
## Chips des Slots in die Treffer-Optionen übersetzen (vorher _apply_chip_opts).
static func apply_chip_opts(slot_index: int, rt, opts: Dictionary) -> void:
	opts["weapon_runtime"] = rt
	for chip_id in chip_ids(slot_index):
		var chip: ChipData = ChipsDB.get_by_id(chip_id)
		if chip == null:
			continue
		match chip.effect_id:
			&"splash":
				opts["chip_splash_pct"] = chip.value_a
			&"slow":
				opts["chip_slow_pct"] = chip.value_a
				opts["chip_slow_duration"] = chip.value_b
			&"shield_pierce":
				opts["chip_pierce_pct"] = chip.value_a
			&"lifesteal":
				opts["chip_lifesteal_pct"] = chip.value_a
				opts["chip_lifesteal_cap"] = chip.value_b
			&"crit":
				opts["chip_crit_bonus"] = chip.value_a
				opts["chip_crit_dmg_bonus"] = chip.value_b
			&"resonance":
				opts["chip_resonance_max"] = chip.value_b
			_:
				pass  # tempo/cascade sind Waffen-lokal (chip_damage_mult/apply_cascade)


## Nächster belegter Waffen-Slot nach rt (vorher player_ship._next_runtime).
static func next_runtime(rt, slots: Array):
	var idx := slots.find(rt)
	for step in range(1, slots.size()):
		var cand = slots[(idx + step) % slots.size()]
		if cand != null:
			return cand
	return null


## Waffen-Mechaniken: löst den Schuss je mechanic_id aus (vorher das match in
## player_ship._try_fire). ctx: battlefield, muzzle, target, dmg, opts,
## player_scale, slots (Array der WeaponRuntimes, für impulse_cascade).
static func fire_weapon(rt, ctx: Dictionary) -> void:
	var bf = ctx["battlefield"]
	var muzzle: Vector2 = ctx["muzzle"]
	var target = ctx["target"]
	var dmg: float = ctx["dmg"]
	var opts: Dictionary = ctx["opts"]
	var player_scale: float = ctx.get("player_scale", 1.0)
	var params: Dictionary = rt.data.mechanic_params
	match rt.data.mechanic_id:
		&"rhythm_salvo":
			# Jeder 4. Schuss: Doppelsalve (2x 80 %), +3 % Waffentempo bis max. +30 %.
			if rt.shot_counter % int(params.get("every_n", 4)) == 0:
				opts["mult"] = float(params.get("salvo_mult", 0.8))
				rt.tempo_bonus = minf(rt.tempo_bonus + float(params.get("tempo_per_proc", 3.0)), float(params.get("tempo_max", 30.0)))
				bf.spawn_player_shot(rt, muzzle, target, dmg, opts)
				bf.spawn_player_shot(rt, muzzle + Vector2(0.0, 4.0) * player_scale, target, dmg, opts)
			else:
				bf.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"chain_jump":
			opts["chain_left"] = int(params.get("max_jumps", 2))
			opts["chain_mult"] = float(params.get("jump_mult", 0.65))
			bf.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"armor_piercing":
			opts["shield_bonus_pct"] = float(params.get("shield_bonus_pct", 40.0))
			bf.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"splitter_focus":
			# 4 Mikro-Projektile auf zufällige Ziele; >= 3 auf demselben Ziel -> Detonation.
			var volley: int = bf.next_volley_id()
			opts["volley_id"] = volley
			opts["detonation_min_hits"] = int(params.get("detonation_min_hits", 3))
			opts["detonation_damage"] = float(params.get("detonation_damage", 10.0))
			for i in int(params.get("projectiles", 4)):
				var t = bf.random_target()
				if t == null:
					break
				bf.spawn_player_shot(rt, muzzle, t, dmg, opts)
		&"focus_escalation":
			# Fokus-Eskalation: +20 % pro Stapel (max. +100 %), bei Zielwechsel Halbierung.
			var mult := 1.0 + (float(params.get("stack_bonus", 20.0)) / 100.0) * float(rt.focus_stacks)
			bf.fire_beam(rt, muzzle, target, dmg * mult, opts)
			if rt.focus_target == target:
				rt.focus_stacks = mini(rt.focus_stacks + 1, int(params.get("max_stacks", 5)))
			else:
				rt.focus_stacks = int(ceilf(rt.focus_stacks * float(params.get("keep_on_switch", 0.5))))
			rt.focus_target = target
		&"siphon":
			opts["siphon"] = true
			opts["siphon_bonus"] = float(params.get("overflow_bonus_damage", 6.0))
			bf.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"impulse_cascade":
			# Jeder 3. Schuss kürzt die laufende Abklingzeit der nächsten Waffe um 25 %
			# (bei Solo-Waffe die eigene nächste Abklingzeit).
			var next_rt = next_runtime(rt, ctx.get("slots", []))
			if rt.shot_counter % int(params.get("every_n", 3)) == 0:
				if next_rt != null:
					next_rt.cooldown_left *= 1.0 - float(params.get("cooldown_cut_pct", 25.0)) / 100.0
				else:
					rt.cooldown_left *= 1.0 - float(params.get("cooldown_cut_pct", 25.0)) / 100.0
			bf.spawn_player_shot(rt, muzzle, target, dmg, opts)
		_:
			bf.spawn_player_shot(rt, muzzle, target, dmg, opts)


## Kaskaden-Chip: jeder N-te Schuss kürzt die laufende Abklingzeit ALLER
## anderen Waffen — einmal pro Schuss, kein Selbst-Trigger, keine Kette
## (vorher der Block am Ende von player_ship._try_fire).
static func apply_cascade(slot_index: int, rt, slots: Array) -> void:
	var cascade_every := int(chip_value(slot_index, &"cascade"))
	if cascade_every > 0 and rt.shot_counter % cascade_every == 0:
		var cascade_cut := chip_value(slot_index, &"cascade", true) / 100.0
		for other in slots:
			if other != null and other != rt and other.cooldown_left > 0.0:
				other.cooldown_left *= 1.0 - cascade_cut


## --- Kampf-/Wirtschafts-Mechaniken (vorher battlefield) ------------------------

## Einheitliche Credit-Skalierung (Messreihe-3-Beschluss): Item-, Artefakt- und
## Crew-Effekte addieren sich über RunState.effect_total.
static func kill_credits(base_credits: float) -> int:
	return int(round(float(base_credits) * (1.0 + RunState.effect_total(&"credits_mult") + RunState.effect_total(&"kill_credits"))))


## Instabiler Resonanzkern (P2c): X % Chance pro eigenem Treffer auf Y Hülle
## Selbstschaden — liefert den Selbstschaden (0.0 = kein Auslösen).
static func self_damage_roll(rng: RandomNumberGenerator) -> float:
	var chance := RunState.artifact_effect(&"self_damage_chance")
	if chance > 0.0 and rng.randf() * 100.0 < chance:
		return RunState.artifact_effect(&"self_damage")
	return 0.0


## Aktueller Splitter-Splash-Radius (Basis-Radius × Kaskaden-Kondensator-Faktor).
static func splash_radius() -> float:
	return SPLASH_RADIUS * (1.0 + RunState.artifact_effect(&"splash_radius"))


## --- Effekt-Kanäle (vorher run_state) -------------------------------------------

## Einheitliche Effekt-Skalierung: Item-Effekte (get_effect_total),
## Artefakt-Effekte (artifact_effect) und Crew-Effekte (crew_effect) addieren
## sich in EINEM Accessor — Kill-Credits, Knotenbelohnung etc. skalieren
## durch alle Quellen mit derselben Formel.
static func effect_total(effect_id: StringName) -> float:
	return RunState.get_effect_total(effect_id) + RunState.artifact_effect(effect_id) + RunState.crew_effect(effect_id)


## Crew-Stat-Modifier (Stat-Kanal, M9a): ein StatModifier je Crew-Platz mit
## bonus_stat >= 0 und bonus_value != 0 (Neutral-Wert +0 wirkt nicht).
static func crew_stat_modifiers() -> Array[StatModifier]:
	var out: Array[StatModifier] = []
	for cr in CrewDB.get_all():
		if cr.bonus_stat >= 0 and absf(cr.bonus_value) > 0.0:
			out.append(StatModifier.new(
				cr.bonus_stat as StatType.Type,
				0.0 if cr.bonus_percent else cr.bonus_value,
				cr.bonus_value if cr.bonus_percent else 0.0))
	return out
