class_name AutoPilot
extends Node
## Simulations-Bot (M6, Spec §5): F9 oder MENÜ-Button, 8× Tempo. Testet
## heuristische Strategien in Blöcken (3 Runs je Strategie + 2 Zufall-Runs)
## über dieselben UI-Pfade wie ein menschlicher Spieler: Startwaffen-Wahl
## (StartScreen), Werft-Käufe/Auto-Merges/„SLOT VOLL"/Chunk-Reparatur/
## „Weiter → Knoten X", Overlay-Continue und Auto-Restart (inkl. reset_run()).
## 4 Build-Archetypen mit Synergie-Profilen (BUILDS: Waffen-/Item-Scores,
## Chip-/Artefakt-Präferenzen, Reparatur-Schwelle) + 3 Policy-Strategien.
##
## Robustheit: Aktions-Queue + Watchdog gegen stille Kettenenden; Diagnosen
## landen in diagnostics[] (M7 schreibt sie ins JSONL). TODO(m7): Log-Anbindung.

signal state_changed  ## M7-Hook: Bot-Statuswechsel (an/aus, Run-Nummer, Strategie)

## Strategie-Blöcke: 3 Runs je Strategie + 2 Zufall-Runs (Varianz-Baseline),
## dann Rotation. 8 Strategien × 5 Runs = 40 Runs pro Messreihe.
const POLICIES: Array[StringName] = [
	&"tempo_kauf", &"sustain", &"spar",
	&"krit_durchschlag", &"flaeche_schrott", &"schild_spiegel", &"tempo_kaskade",
	&"zufall",
]
const POLICY_LABELS := {
	&"tempo_kauf": "TEMPO-KAUF (Waffen-Kauf/Merge zuerst)",
	&"sustain": "SUSTAIN (frühe Reparatur + Items)",
	&"spar": "SPAR (minimale Käufe, Credits horten)",
	&"krit_durchschlag": "KRIT-DURCHSCHLAG (Krit-Burst, Rail/Lanze)",
	&"flaeche_schrott": "FLÄCHEN-SCHROTT (Splash-Ökonomie, Streusalven)",
	&"schild_spiegel": "SCHILD-SPIEGEL (Reflektor-Sustain, Siphon/Bogen)",
	&"tempo_kaskade": "TEMPO-KASKADE (Cooldown-Rotation, Taktgeber)",
	&"zufall": "ZUFALL (zufällige Käufe/Auswahl — Varianz)",
}
const RUNS_PER_POLICY := 3
## Letzte Runs je Block laufen als ZUFALL (einzelne Runden mit Zufallskäufen).
const FILLER_RUNS := 2
const BLOCK_SIZE := RUNS_PER_POLICY + FILLER_RUNS
## Bot-Tempo: 8× (Nutzerwunsch — schnellere Messreihen). Pro Physik-Tick
## ändert sich die Bewegung NICHT (Tunneling-Risiko unverändert), aber pro
## Real-Sekunde laufen 8× mehr Ticks → Max-Physik-Schritte pro Frame anheben,
## sonst drosselt Godot (Standard-Cap 8) und der Bot läuft langsamer als 8×.
## TODO(balancing): Bei Instabilität/Ruckeln auf 6× senken.
const TIME_SCALE := 8.0
const MAX_PHYSICS_STEPS := 16  ## Godot-Standard: 8
const WATCHDOG_INTERVAL := 2.0
## Real-Sekunden ohne Knoten-Fortschritt, bevor neu gesteuert wird.
const STUCK_TIMEOUT := 60.0
## Spar-Policy: Mindest-Credits, die nach einem Kauf übrig bleiben müssen.
const SPAR_RESERVE := 40
## Spar-Policy kauft jetzt gezielt Ökonomie-Items (Messreihe-3-Beschluss):
## Kill-/Knoten-Credits steigern den Hort, Rest der Items bleibt Score 0.
## TODO(balancing): Scores nach MR3 bewerten (End-Credits vs. Sieg-Rate).
const SPAR_ITEM_SCORES := {
	&"bergungs_scanner": 6.0,
	&"fracht_gondel": 6.0,
	&"knoten_manifest": 5.0,
}
## KRIT-DURCHSCHLAG (Nutzerbeschluss): dynamische Reparatur-Schwelle —
## riskofreudig bis Knoten 8, konservativ ab Knoten 9 (Werft an Knoten 12
## repariert dann rechtzeitig; 2× Tod an Knoten 15 mit ungenutzten Credits).
const KRIT_REPAIR_EARLY := 0.45
const KRIT_REPAIR_LATE := 0.70
const KRIT_REPAIR_LATE_FROM := 9
## Build-Policies: Reserve für Sekundär-Käufe (werte-ähnliche Karten) — Kern-IDs
## werden immer gekauft (wenn bezahlbar), Sekundär nur, wenn die Reserve bleibt.
## TODO(balancing): Reserve nach Messreihe 4 prüfen.
const BUILD_RESERVE := 30
## Ab diesem Score gilt eine Karte als Kern-ID des Builds (immer kaufen).
const CORE_SCORE_MIN := 8.0

## Startwaffen-Präferenzen je Strategie (erste verfügbare gewinnt, sonst Zufall).
const WEAPON_PREFS := {
	&"tempo_kauf": [&"impuls_repeater", &"taktischer_taktgeber", &"phasen_lanze"],
	&"sustain": [&"siphon_pulsar", &"bogen_emitter", &"impuls_repeater"],
	&"spar": [&"rail_beschleuniger", &"phasen_lanze", &"streusalven_werfer"],
	&"krit_durchschlag": [&"rail_beschleuniger", &"phasen_lanze"],
	&"flaeche_schrott": [&"streusalven_werfer", &"impuls_repeater"],
	&"schild_spiegel": [&"siphon_pulsar", &"bogen_emitter"],
	&"tempo_kaskade": [&"taktischer_taktgeber", &"impuls_repeater"],
	&"zufall": [],  ## leere Präferenz → Zufalls-Startwaffe (Varianz)
}

## Chip-Präferenzen je Strategie (P2b3): erste im Angebot enthaltene Chip-ID
## gewinnt, sonst Zufall aus dem Angebot; leere Präferenz → Zufall.
## TODO(balancing): Rangfolge nach Messreihe 3 prüfen.
const CHIP_PREFS := {
	&"tempo_kauf": [&"turbo_chip", &"kaskaden_chip", &"krit_chip", &"resonanz_chip", &"splitter_chip"],
	&"sustain": [&"saug_chip", &"kryo_chip", &"krit_chip", &"resonanz_chip"],
	&"spar": [&"brecher_chip", &"krit_chip", &"turbo_chip"],
	&"krit_durchschlag": [&"krit_chip", &"brecher_chip", &"turbo_chip"],
	&"flaeche_schrott": [&"splitter_chip", &"kaskaden_chip", &"kryo_chip"],
	&"schild_spiegel": [&"saug_chip", &"kryo_chip", &"resonanz_chip"],
	&"tempo_kaskade": [&"kaskaden_chip", &"turbo_chip", &"resonanz_chip"],
	&"zufall": [],  ## leere Präferenz → Zufalls-Chip (Varianz)
}

## Artefakt-Präferenzen je Strategie (P2c): erste im Angebot enthaltene ID
## gewinnt, sonst Zufall. TODO(balancing): Rangfolge nach Messreihe 3 prüfen.
const ARTIFACT_PREFS := {
	&"tempo_kauf": [&"instabiler_resonanzkern", &"ueberladungs_relais", &"kaskaden_kondensator"],
	&"sustain": [&"schrott_alchemist", &"kaskaden_kondensator", &"aegis_inverter"],
	&"spar": [&"schrott_alchemist", &"instabiler_resonanzkern", &"kaskaden_kondensator"],
	&"krit_durchschlag": [&"instabiler_resonanzkern", &"ueberladungs_relais"],
	&"flaeche_schrott": [&"kaskaden_kondensator", &"schrott_alchemist"],
	&"schild_spiegel": [&"aegis_inverter", &"schrott_alchemist"],
	&"tempo_kaskade": [&"ueberladungs_relais", &"kaskaden_kondensator"],
	&"zufall": [],  ## leere Präferenz → Zufalls-Artefakt (Varianz)
}

## Synergie-Profile der 4 Build-Archetypen: Waffen-/Item-Scores je Build.
## Zwei Stufen: Kern-IDs (&"weapons"/&"items", hohe Scores — Fokus des Builds,
## werden immer gekauft, wenn bezahlbar) und Sekundär-IDs (&"weapons_soft"/
## &"items_soft", moderate Scores — Karten, die ÄHNLICHE Werte verstärken;
## nur kaufen, wenn danach die BUILD_RESERVE übrig bleibt). Alles andere
## wird NICHT gekauft (Score 0) — gezielte Builds statt Alles-Kauf.
## Chips/Artefakte laufen über die Präferenz-Listen oben, Reparatur über
## REPAIR_THRESHOLDS. TODO(balancing): Gewichte nach Messreihe 4 prüfen.
const BUILDS := {
	&"krit_durchschlag": {
		&"weapons": {&"rail_beschleuniger": 12.0, &"phasen_lanze": 11.0, &"impuls_repeater": 4.0},
		&"items": {&"uebertaktete_zieloptik": 10.0, &"fokus_linse": 10.0, &"turbinen_injektor": 5.0},
		## Sekundär: Bergungs-Scanner finanziert weitere Kern-Käufe (Ökonomie).
		&"items_soft": {&"bergungs_scanner": 3.0},
	},
	&"flaeche_schrott": {
		&"weapons": {&"streusalven_werfer": 12.0, &"impuls_repeater": 9.0, &"bogen_emitter": 4.0},
		&"items": {&"bergungs_scanner": 10.0, &"turbinen_injektor": 8.0, &"reaktiv_panzerung": 4.0},
		## Sekundär: Schaden (+Zieloptik) stärkt den Splash, Taktgeber kürzt
		## Cooldowns für Dauerfeuer.
		&"items_soft": {&"uebertaktete_zieloptik": 3.0},
		&"weapons_soft": {&"taktischer_taktgeber": 3.0},
	},
	&"schild_spiegel": {
		&"weapons": {&"siphon_pulsar": 12.0, &"bogen_emitter": 10.0, &"impuls_repeater": 4.0},
		&"items": {&"reflektor_spiegelplatte": 10.0, &"kondensator_bank": 9.0, &"notfall_reparaturdrohne": 8.0},
		## Sekundär: Reaktiv-Panzerung (+Hülle) passt zum Tank-Profil, Scanner
		## finanziert Sustain-Käufe.
		&"items_soft": {&"reaktiv_panzerung": 4.0, &"bergungs_scanner": 2.0},
		&"weapons_soft": {&"taktischer_taktgeber": 2.0},
	},
	&"tempo_kaskade": {
		&"weapons": {&"taktischer_taktgeber": 12.0, &"impuls_repeater": 9.0, &"streusalven_werfer": 4.0},
		&"items": {&"turbinen_injektor": 10.0, &"uebertaktete_zieloptik": 6.0, &"kondensator_bank": 4.0},
		## Sekundär: Siphon/Schrott-Ökonomie hält den Kaufdruck für Kern-IDs.
		&"items_soft": {&"bergungs_scanner": 3.0},
		&"weapons_soft": {&"siphon_pulsar": 2.0, &"bogen_emitter": 2.0},
	},
}

## Reparatur-Schwellen (Hüllen-Anteil, unter dem repariert wird — in fixen
## 30-HP-Chunks à REPAIR_COST, siehe Shipyard).
## KRIT-DURCHSCHLAG wird dynamisch berechnet (KRIT_REPAIR_*), steht daher
## nicht hier.
const REPAIR_THRESHOLDS := {
	&"tempo_kauf": 0.5, &"sustain": 0.85, &"spar": 0.35,
	&"flaeche_schrott": 0.55,
	&"schild_spiegel": 0.85, &"tempo_kaskade": 0.6,
	&"zufall": -1.0,  ## Zufall: Schwelle wird pro Werft gewürfelt
}

## Statics überleben Szenen-Reloads (Auto-Restart).
static var active := false
static var run_counter := 0
static var policy: StringName = &"tempo_kauf"
## M7: Diagnose-Einträge (Watchdog-Schläge, blockierte Aktionen, SLOT VOLL ...).
static var diagnostics: Array = []

var main: Node = null
var _pending: StringName = &""
var _timer: Timer
var _watchdog: Timer
var _hull_frac_at_node_start := 1.0
var _stuck_node := -1
var _stuck_since := 0.0


static func is_active() -> bool:
	return active


static func add_diagnostic(kind: String, detail: String) -> void:
	var entry := {"kind": kind, "detail": detail, "run": run_counter, "policy": String(policy)}
	diagnostics.append(entry)
	print("[AutoPilot-Diagnose] %s: %s (Run %d)" % [kind, detail, run_counter])


static func policy_name() -> String:
	return String(policy)


## True, wenn der aktuelle Run innerhalb eines Blocks ein Zufall-Run ist
## (letzte FILLER_RUNS Runs laufen als ZUFALL — Varianz-Baseline).
static func filler_active() -> bool:
	return (run_counter % BLOCK_SIZE) >= RUNS_PER_POLICY


## Effektiv aktive Strategie: im Filler-Teil des Blocks immer ZUFALL.
static func effective_policy() -> StringName:
	return &"zufall" if filler_active() else policy


## Chip-Präferenz der aktiven Strategie (P2b3) — leere Liste = Zufall.
static func chip_prefs() -> Array:
	return CHIP_PREFS.get(effective_policy(), [])


## Waffen-Präferenz fürs Chip-Socketing: Build-Kernwaffen nach Score
## absteigend (Chip gehört auf die Kern-Waffe), sonst WEAPON_PREFS der
## Policy; leere Liste = egal (erster freier Sockel).
static func weapon_socket_prefs() -> Array:
	var build: Dictionary = BUILDS.get(effective_policy(), {})
	if not build.is_empty():
		var entries: Array = []
		for wid in build.get(&"weapons", {}):
			entries.append({"id": wid, "score": float(build[&"weapons"][wid])})
		entries.sort_custom(func(a, b): return a["score"] > b["score"])
		var ids: Array = []
		for e in entries:
			ids.append(e["id"])
		return ids
	return WEAPON_PREFS.get(effective_policy(), [])


## Artefakt-Präferenz der aktiven Strategie (P2c) — leere Liste = Zufall.
static func artifact_prefs() -> Array:
	return ARTIFACT_PREFS.get(effective_policy(), [])


## Frische Messreihe: Zähler/Strategie zurücksetzen (beim Einschalten des Bots).
static func reset_series() -> void:
	run_counter = 0
	policy = POLICIES[0]
	diagnostics.clear()


func setup(p_main: Node) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	main = p_main


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer)
	add_child(_timer)
	_watchdog = Timer.new()
	_watchdog.wait_time = WATCHDOG_INTERVAL
	_watchdog.timeout.connect(_on_watchdog)
	add_child(_watchdog)
	_watchdog.start()
	if active:
		## Nach Szenen-Reload (Auto-Restart) sofort wieder übernehmen.
		Engine.time_scale = TIME_SCALE
		_later(&"drive", 0.6)


## Schaltet den Bot an/aus (F9 oder MENÜ-Button). Neue Messreihe bei Einschalten.
func toggle() -> void:
	active = not active
	if active:
		reset_series()
		Engine.time_scale = TIME_SCALE
		Engine.max_physics_steps_per_frame = MAX_PHYSICS_STEPS
		print("[AutoPilot] AN — 8x Tempo, Strategie %s (Run %d, Block: 3 Strategie + 2 Zufall)" % [POLICY_LABELS[policy], run_counter + 1])
		_later(&"drive", 0.6)
	else:
		_pending = &""
		_timer.stop()
		Engine.time_scale = 1.0
		Engine.max_physics_steps_per_frame = 8  ## Godot-Standard zurücksetzen
		print("[AutoPilot] AUS — Messreihe: %d Runs, %d Diagnosen" % [run_counter, diagnostics.size()])
	state_changed.emit()


## Aktions-Queue: aktuell ein Slot — der Watchdog fängt verlorene Schritte ab
## (Neu-Ansteuerung ist idempotent, siehe _drive()).
func _later(action: StringName, sec: float) -> void:
	_pending = action
	_timer.start(sec)


func _on_timer() -> void:
	var action := _pending
	_pending = &""
	_dispatch(action)


func _on_watchdog() -> void:
	if not active or main == null:
		return
	## Tempo-Korridor: Wenn kein Menü offen ist, läuft der Bot bei 8x.
	if main.game_menu != null and not main.game_menu.visible and Engine.time_scale != 0.0 \
			and Engine.time_scale != TIME_SCALE:
		Engine.time_scale = TIME_SCALE
	if _pending == &"":
		## Kein Schritt geplant — Kettenende? Neu ansteuern (idempotent).
		_drive()
	elif _timer.is_stopped():
		## Verpasster Timer (z. B. nach Szenen-Reload) — Schritt neu schedulen.
		add_diagnostic(&"watchdog_timer", "verpasster Schritt '%s' neu gescheduled" % _pending)
		_timer.start(0.3)
	## Stuck-Erkennung: gleicher Knoten + gleiche Hülle zu lange (Realzeit).
	var hull_frac := 1.0
	if main.player != null:
		hull_frac = main.player.hull / maxf(main.player.max_hull, 1.0)
	if is_equal_approx(hull_frac, _hull_frac_at_node_start) and RunState.node_index == _stuck_node \
			and Time.get_ticks_msec() / 1000.0 - _stuck_since > STUCK_TIMEOUT:
		_stuck_since = Time.get_ticks_msec() / 1000.0
		add_diagnostic(&"stuck_node", "Knoten %d hängt fest — Neu-Ansteuerung" % RunState.node_index)
		_drive()
	elif not is_equal_approx(hull_frac, _hull_frac_at_node_start) or RunState.node_index != _stuck_node:
		_stuck_node = RunState.node_index
		_stuck_since = Time.get_ticks_msec() / 1000.0
		_hull_frac_at_node_start = hull_frac


## Zustandsgetriebene Ansteuerung — idempotent, jederzeit sicher aufrufbar.
func _drive() -> void:
	if not active or main == null:
		return
	## 1) Startbildschirm: Run mit Strategie-Waffe starten.
	if main.start_screen != null and main.start_screen.visible:
		_later(&"choose_weapon", 0.4)
		return
	## 2) Overlay (Sieg weiterfahren / Run-Ende neu starten).
	if main.has_overlay():
		_later(&"press_overlay", 0.5)
		return
	## 3) Werft (Knoten 3/6/9): Reparatur + Käufe + Weiter.
	if main.shipyard != null and main.shipyard.visible:
		_later(&"shipyard", 0.5)
		return
	## 3b) Chip-Picker (P2b1): Angebot beantworten, ggf. Chip einstecken.
	if main.chip_picker != null and main.chip_picker.visible:
		_later(&"chip_pick", 0.4)
		return
	if main.pending_chip_active():
		_later(&"chip_socket", 0.4)
		return
	## 3c) Artefakt-Picker (P2c): verkettet nach dem Chip-Picker an Knoten 5/11.
	if main.artifact_picker != null and main.artifact_picker.visible:
		_later(&"artifact_pick", 0.4)
		return
	## 3d) Reparaturhof (M10): ggf. reparieren, dann weiter zur Karte.
	if main.repair_yard != null and main.repair_yard.visible:
		_later(&"repair_yard", 0.4)
		return
	## 3e) Wrack (M10): Ergebnis bestätigen (Loot einsammeln oder Kampf).
	if main.wreck_event != null and main.wreck_event.visible:
		_later(&"wreck", 0.4)
		return
	## 3f) Sternenkarte (M10): erreichbaren Knoten wählen (idempotent — solange
	## die Karte offen ist, wählt bot_map_move immer wieder neu).
	if main.star_map != null and main.star_map.visible:
		_later(&"map_move", 0.4)
		return
	## 4) Kampf läuft — nichts zu tun; Notfall-Sicherung garantiert ein Ende.


func _dispatch(action: StringName) -> void:
	if not active or main == null:
		return
	match action:
		&"drive":
			_drive()
		&"choose_weapon":
			if main.start_screen != null and main.start_screen.visible:
				main.start_screen.bot_choose(WEAPON_PREFS.get(effective_policy(), []))
		&"press_overlay":
			if main.has_overlay():
				if main.overlay_kind() == &"end":
					run_counter += 1
					policy = POLICIES[int(run_counter / float(BLOCK_SIZE)) % POLICIES.size()]
					var label: String = POLICY_LABELS[policy]
					if filler_active():
						label += " — Zufall-Run %d/%d" % [run_counter % BLOCK_SIZE - RUNS_PER_POLICY + 1, FILLER_RUNS]
					print("[AutoPilot] Run %d beendet — nächster Run: %s" % [run_counter, label])
				main.bot_press_overlay()
		&"shipyard":
			if main.shipyard != null and main.shipyard.visible:
				_run_shipyard()
		&"chip_pick":
			main.bot_chip_pick()
		&"chip_socket":
			main.bot_chip_socket()
		&"artifact_pick":
			main.bot_artifact_pick()
		&"map_move":
			main.bot_map_move()
		&"repair_yard":
			main.repair_yard.bot_visit()
		&"wreck":
			main.wreck_event.bot_press()
		_:
			add_diagnostic(&"unknown_action", "unbekannte Aktion '%s'" % action)


## Werft-Durchlauf: Reparatur nach Policy-Schwelle, Käufe nach Score, dann Weiter.
func _run_shipyard() -> void:
	var sy = main.shipyard
	var pol := effective_policy()
	var build: Dictionary = BUILDS.get(pol, {})
	## 1) Reparatur (Nutzerbeschluss nach MR4: EINMALIG pro Werft-Besuch,
	## 90 HP zum Fixpreis) — die while-Schleife läuft nach dem ersten Kauf
	## automatisch leer: bot_repair_cost() liefert dann 0 (verbraucht).
	var threshold := -1.0
	if pol == &"zufall":
		threshold = randf_range(0.35, 0.8)  # zufällige Reparatur-Schwelle
	elif pol == &"krit_durchschlag":
		## Dynamisch (Nutzerbeschluss): Werft-Check läuft mit dem NÄCHSTEN
		## Knoten-Index — an den Stationen 3/8/14 (node_index 4/9/15) gilt die
		## späte Schwelle ab node_index 9, d. h. erstmals an der Station nach Knoten 8.
		threshold = KRIT_REPAIR_LATE if RunState.node_index >= KRIT_REPAIR_LATE_FROM else KRIT_REPAIR_EARLY
	else:
		threshold = float(REPAIR_THRESHOLDS.get(pol, 0.5))
	if sy.bot_hull_frac() < threshold:
		var guard := 0
		while guard < 12 and sy.bot_hull_frac() < threshold:
			guard += 1
			var cost: int = sy.bot_repair_cost()
			if cost <= 0 or cost > RunState.credits:
				break
			sy.bot_repair()
	## 2) Käufe: Karten nach Strategie-Score, eine Karte max. 1x, Budget-Grenzen.
	var candidates: Array = []
	for card in sy.get_bot_cards():
		var score: float = _card_score(card)
		if score <= 0.0:
			continue
		if int(card["price"]) > RunState.credits:
			continue
		if pol == &"spar" and RunState.credits - int(card["price"]) < SPAR_RESERVE:
			continue
		## Build-Policies: Sekundär-Käufe (werte-ähnliche Karten) nur, wenn die
		## Kredit-Reserve bleibt; Kern-IDs (Score >= CORE_SCORE_MIN) immer.
		if not build.is_empty() and score < CORE_SCORE_MIN \
				and RunState.credits - int(card["price"]) < BUILD_RESERVE:
			continue
		candidates.append({"score": score, "card": card})
	candidates.sort_custom(func(a, b): return a["score"] > b["score"])
	for entry in candidates:
		var card: Dictionary = entry["card"]
		var button: Button = card["button"]
		if not is_instance_valid(button) or button.disabled:
			continue
		## Reserve im Kauf-Loop erneut prüfen (Credits sinken mit jedem Kauf).
		if not build.is_empty() and float(entry["score"]) < CORE_SCORE_MIN \
				and RunState.credits - int(card["price"]) < BUILD_RESERVE:
			continue
		if int(card["price"]) > RunState.credits:
			continue
		button.pressed.emit()  # gleicher Pfad wie der Maus-Klick (inkl. SLOT VOLL)
	## 3) Weiter → nächster Knoten (Schild füllt gratis).
	sy.bot_continue()


## Strategie-Score einer Werft-Karte (<= 0 = nie kaufen).
## Build-Archetypen scoren über ihr Synergie-Profil (BUILDS) — alles andere
## bleibt ungekauft; die 3 Policy-Strategien behalten ihre flachen Scores.
func _card_score(card: Dictionary) -> float:
	var pol := effective_policy()
	var build: Dictionary = BUILDS.get(pol, {})
	if card["kind"] == &"weapon":
		if not build.is_empty():
			var core: Dictionary = build.get(&"weapons", {})
			if core.has(card["id"]):
				return float(core[card["id"]])
			return float(build.get(&"weapons_soft", {}).get(card["id"], 0.0))
		match pol:
			&"tempo_kauf":
				return 10.0
			&"sustain":
				## Leichtbuff (Nutzerbeschluss, MR3: Sustain kollabierte auf 11 %):
				## Waffen-Score 4.0 -> 5.5, damit die Baseline ohne Build-Strategie
				## nicht mehr am Schadensmangel stirbt. TODO(balancing): MR4.
				return 5.5
			&"spar":
				return 6.0
			&"zufall":
				return _random_buy_score()
	else:
		var item = card["data"]
		if RunState.item_stack_count(item.id) >= item.max_stacks:
			return 0.0  # Stack voll — Kauf wäre Geldverbrennung
		if not build.is_empty():
			var core: Dictionary = build.get(&"items", {})
			if core.has(card["id"]):
				return float(core[card["id"]])
			return float(build.get(&"items_soft", {}).get(card["id"], 0.0))
		if pol == &"spar":
			## SPAR: nur Ökonomie-Items (SPAR_RESERVE gilt weiter oben).
			return float(SPAR_ITEM_SCORES.get(card["id"], 0.0))
		match pol:
			&"tempo_kauf":
				return 2.0
			&"sustain":
				return 7.0
			&"spar":
				return 0.0
			&"zufall":
				return _random_buy_score()
	return 0.0


## Zufalls-Runs (letzte 2 Runs je Block + ZUFALL-Strategie): 30 % Chance pro
## Karte, sie bewusst NICHT zu kaufen, sonst zufälliger Kauf-Score — erzeugt
## Varianz in den Messreihen (Manuelle Zufalls-Builds gegen die festen Builds).
func _random_buy_score() -> float:
	if randf() < 0.3:
		return 0.0
	return randf() * 10.0
