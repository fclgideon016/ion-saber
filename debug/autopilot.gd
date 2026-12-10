class_name AutoPilot
extends Node
## Simulations-Bot (M6, Spec §5): F9 oder MENÜ-Button, 4× Tempo. Testet
## heuristische Strategien in Blöcken (3 Runs je Strategie) über dieselben
## UI-Pfade wie ein menschlicher Spieler: Startwaffen-Wahl (StartScreen),
## Werft-Käufe/Auto-Merges/„SLOT VOLL"/Voll-Reparatur/„Weiter → Knoten X",
## Overlay-Continue und Auto-Restart (inkl. RunState.reset_run()).
##
## Robustheit: Aktions-Queue + Watchdog gegen stille Kettenenden; Diagnosen
## landen in diagnostics[] (M7 schreibt sie ins JSONL). TODO(m7): Log-Anbindung.

signal state_changed  ## M7-Hook: Bot-Statuswechsel (an/aus, Run-Nummer, Strategie)

## Strategie-Blöcke: 3 Runs je Strategie, dann Rotation.
const POLICIES: Array[StringName] = [&"tempo_kauf", &"sustain", &"spar"]
const POLICY_LABELS := {
	&"tempo_kauf": "TEMPO-KAUF (Waffen-Kauf/Merge zuerst)",
	&"sustain": "SUSTAIN (frühe Reparatur + Items)",
	&"spar": "SPAR (minimale Käufe, Credits horten)",
	&"zufall": "ZUFALL (zufällige Käufe/Auswahl — Varianz)",
}
const RUNS_PER_POLICY := 3
const TIME_SCALE := 4.0
const WATCHDOG_INTERVAL := 2.0
## Real-Sekunden ohne Knoten-Fortschritt, bevor neu gesteuert wird.
const STUCK_TIMEOUT := 60.0
## Spar-Policy: Mindest-Credits, die nach einem Kauf übrig bleiben müssen.
const SPAR_RESERVE := 40

## Startwaffen-Präferenzen je Strategie (erste verfügbare gewinnt, sonst Zufall).
const WEAPON_PREFS := {
	&"tempo_kauf": [&"impuls_repeater", &"taktischer_taktgeber", &"phasen_lanze"],
	&"sustain": [&"siphon_pulsar", &"bogen_emitter", &"impuls_repeater"],
	&"spar": [&"rail_beschleuniger", &"phasen_lanze", &"streusalven_werfer"],
	&"zufall": [],  ## leere Präferenz → Zufalls-Startwaffe (Varianz)
}

## Chip-Präferenzen je Strategie (P2b3): erste im Angebot enthaltene Chip-ID
## gewinnt, sonst Zufall aus dem Angebot; leere Präferenz → Zufall.
## TODO(balancing): Rangfolge nach Messreihe 3 prüfen.
const CHIP_PREFS := {
	&"tempo_kauf": [&"turbo_chip", &"kaskaden_chip", &"krit_chip", &"resonanz_chip", &"splitter_chip"],
	&"sustain": [&"saug_chip", &"kryo_chip", &"krit_chip", &"resonanz_chip"],
	&"spar": [&"brecher_chip", &"krit_chip", &"turbo_chip"],
	&"zufall": [],  ## leere Präferenz → Zufalls-Chip (Varianz)
}

## Artefakt-Präferenzen je Strategie (P2c): erste im Angebot enthaltene ID
## gewinnt, sonst Zufall. TODO(balancing): Rangfolge nach Messreihe 3 prüfen.
const ARTIFACT_PREFS := {
	&"tempo_kauf": [&"instabiler_resonanzkern", &"ueberladungs_relais", &"kaskaden_kondensator"],
	&"sustain": [&"schrott_alchemist", &"kaskaden_kondensator", &"aegis_inverter"],
	&"spar": [&"schrott_alchemist", &"instabiler_resonanzkern", &"kaskaden_kondensator"],
	&"zufall": [],  ## leere Präferenz → Zufalls-Artefakt (Varianz)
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


## Chip-Präferenz der aktiven Strategie (P2b3) — leere Liste = Zufall.
static func chip_prefs() -> Array:
	return CHIP_PREFS.get(policy, [])


## Artefakt-Präferenz der aktiven Strategie (P2c) — leere Liste = Zufall.
static func artifact_prefs() -> Array:
	return ARTIFACT_PREFS.get(policy, [])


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
		print("[AutoPilot] AN — 4x Tempo, Strategie %s (Run %d)" % [POLICY_LABELS[policy], run_counter + 1])
		_later(&"drive", 0.6)
	else:
		_pending = &""
		_timer.stop()
		Engine.time_scale = 1.0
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
	## Tempo-Korridor: Wenn kein Menü offen ist, läuft der Bot bei 4x.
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
	## 4) Kampf läuft — nichts zu tun; Notfall-Sicherung garantiert ein Ende.


func _dispatch(action: StringName) -> void:
	if not active or main == null:
		return
	match action:
		&"drive":
			_drive()
		&"choose_weapon":
			if main.start_screen != null and main.start_screen.visible:
				main.start_screen.bot_choose(WEAPON_PREFS.get(policy, []))
		&"press_overlay":
			if main.has_overlay():
				if main.overlay_kind() == &"end":
					run_counter += 1
					policy = POLICIES[int(run_counter / float(RUNS_PER_POLICY)) % POLICIES.size()]
					print("[AutoPilot] Run %d beendet — nächster Run: %s" % [run_counter, POLICY_LABELS[policy]])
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
		_:
			add_diagnostic(&"unknown_action", "unbekannte Aktion '%s'" % action)


## Werft-Durchlauf: Reparatur nach Policy-Schwelle, Käufe nach Score, dann Weiter.
func _run_shipyard() -> void:
	var sy = main.shipyard
	## 1) Voll-Reparatur (nur wenn nötig und bezahlbar).
	var frac: float = sy.bot_hull_frac()
	var want_repair := false
	match policy:
		&"sustain":
			want_repair = frac < 0.85
		&"tempo_kauf":
			want_repair = frac < 0.5
		&"spar":
			want_repair = frac < 0.35
		&"zufall":
			want_repair = frac < randf_range(0.35, 0.8)  # zufällige Reparatur-Schwelle
	var cost: int = sy.bot_repair_cost()
	if want_repair and cost > 0 and cost <= RunState.credits:
		sy.bot_repair()
	## 2) Käufe: Karten nach Strategie-Score, eine Karte max. 1x, Budget-Grenzen.
	var candidates: Array = []
	for card in sy.get_bot_cards():
		var score: float = _card_score(card)
		if score <= 0.0:
			continue
		if int(card["price"]) > RunState.credits:
			continue
		if policy == &"spar" and RunState.credits - int(card["price"]) < SPAR_RESERVE:
			continue
		candidates.append({"score": score, "card": card})
	candidates.sort_custom(func(a, b): return a["score"] > b["score"])
	for entry in candidates:
		var card: Dictionary = entry["card"]
		var button: Button = card["button"]
		if not is_instance_valid(button) or button.disabled:
			continue
		if int(card["price"]) > RunState.credits:
			continue
		button.pressed.emit()  # gleicher Pfad wie der Maus-Klick (inkl. SLOT VOLL)
	## 3) Weiter → nächster Knoten (Schild füllt gratis).
	sy.bot_continue()


## Strategie-Score einer Werft-Karte (<= 0 = nie kaufen).
func _card_score(card: Dictionary) -> float:
	if card["kind"] == &"weapon":
		match policy:
			&"tempo_kauf":
				return 10.0
			&"sustain":
				return 4.0
			&"spar":
				return 6.0
			&"zufall":
				return _random_buy_score()
	else:
		var item = card["data"]
		if RunState.item_stack_count(item.id) >= item.max_stacks:
			return 0.0  # Stack voll — Kauf wäre Geldverbrennung
		match policy:
			&"tempo_kauf":
				return 2.0
			&"sustain":
				return 7.0
			&"spar":
				return 0.0
			&"zufall":
				return _random_buy_score()
	return 0.0


## Zufalls-Runden (Messreihe-2-Follow-up): 30 % Chance pro Karte, sie bewusst
## NICHT zu kaufen, sonst zufälliger Kauf-Score — erzeugt Varianz in den
## Messreihen (Manuelle Zufalls-Builds gegen die festen Strategien).
func _random_buy_score() -> float:
	if randf() < 0.3:
		return 0.0
	return randf() * 10.0
