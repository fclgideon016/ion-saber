class_name GameLog
extends Node
## JSONL-Gamelog (M7, Spec §5): Eine JSON-Zeile pro Run in
## user://playtest_log.jsonl mit Startkonfiguration, Waffen (inkl. Tier),
## Items, node_type-Snapshots vor/nach Knotenwechseln und Werft-Aktionen,
## Kampfdaten (Dauer, Sieg/Niederlage, Kills, Notfall-Trigger), Dauern,
## Endstand, AutoPilot-Diagnosen und reset_run()-Leak-Audit.
##
## Log-Hygiene: Beim Einschalten des Bots (F9/MENÜ-Button) wird die Datei
## frisch angelegt — jede F9-Messreihe startet mit leerem Log. Manuelle
## Runs (Bot aus) werden angehängt und via meta.bot unterscheidbar.
## TODO(m8): Zip-Rotation/Export der Logs aus dem Spiel heraus.

const LOG_PATH := "user://playtest_log.jsonl"
const LOG_VERSION := 1

var main: Node = null

## Aktueller Run-Datensatz (leer = kein Run aktiv/nichts zu schreiben).
var _rec: Dictionary = {}
## Datensatz des aktuellen Knotens (Referenz in _rec["nodes"]).
var _current_node_rec: Dictionary = {}
## Offener Werft-Unterdatensatz (Referenz — überlebt Knotenwechsel in
## _on_shipyard_done, da der neue Knoten die Referenz nicht ersetzt).
var _open_shipyard_rec: Dictionary = {}
var _weapons: Array = []                    ## {id, tier} — aus Events geführt
var _chips: Array = []                      ## {id, slot} — P2b1, aus Events geführt
var _chip_unsockets: Array = []             ## {id, slot} — M5: Abnahmen ins Inventar
var _artifacts: Array = []                  ## [id] — P2c, aus Events geführt
var _run_started_msec := 0
var _battle_kills_start := 0
var _emergency_in_battle := false
var _emergency_at_s := -1.0
var _shipyard_open := false
var _shipyard_open_msec := 0


func setup(p_main: Node) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	main = p_main


func _ready() -> void:
	Events.run_started.connect(_on_run_started)
	Events.run_ended.connect(_on_run_ended)
	Events.node_entered.connect(_on_node_entered)
	Events.node_completed.connect(_on_node_completed)
	Events.battle_started.connect(_on_battle_started)
	Events.battle_ended.connect(_on_battle_ended)
	Events.weapon_acquired.connect(_on_weapon_acquired)
	Events.weapon_merged.connect(_on_weapon_merged)
	Events.weapon_purchase_rejected.connect(_on_weapon_rejected)
	Events.item_acquired.connect(_on_item_acquired)
	Events.chip_offered.connect(_on_chip_offered)
	Events.chip_socketed.connect(_on_chip_socketed)
	Events.chip_unsocketed.connect(_on_chip_unsocketed)
	Events.chip_credits_taken.connect(_on_chip_credits_taken)
	Events.chip_stored.connect(_on_chip_stored)
	Events.artifact_offered.connect(_on_artifact_offered)
	Events.artifact_acquired.connect(_on_artifact_acquired)
	Events.shipyard_rerolled.connect(_on_shipyard_rerolled)
	if main != null and main.get("autopilot") != null:
		main.autopilot.state_changed.connect(_on_bot_state_changed)


## Log-Hygiene: Bot AN -> Datei frisch anlegen (neue Messreihe).
func _on_bot_state_changed() -> void:
	if AutoPilot.is_active():
		_clear_log()
		print("[GameLog] Neue Messreihe — Log frisch angelegt: %s" % ProjectSettings.globalize_path(LOG_PATH))


func _process(_delta: float) -> void:
	if _rec.is_empty() or main == null:
		return
	## Notfall-Sicherung (Spec §2.1): ersten Trigger im Kampf erfassen.
	var bf = main.get("battlefield")
	if bf != null and is_instance_valid(bf) and bf.emergency_active and not _emergency_in_battle:
		_emergency_in_battle = true
		_emergency_at_s = _run_elapsed_s()
	## Werft öffnet signallos — per Poll erfassen (Schließen via shipyard_done).
	var sy = main.get("shipyard")
	var sy_visible: bool = sy != null and is_instance_valid(sy) and sy.visible
	if sy_visible and not _shipyard_open:
		_shipyard_open = true
		_shipyard_open_msec = Time.get_ticks_msec()
		var ship_rec := {"before": _snapshot(), "actions": [], "after": null}
		_open_shipyard_rec = ship_rec
		if not _current_node_rec.is_empty():
			_current_node_rec["shipyard"] = ship_rec
		if sy != null and not sy.shipyard_done.is_connected(_on_shipyard_done):
			sy.shipyard_done.connect(_on_shipyard_done)


## Werft geschlossen: Abschluss-Snapshot + Dauer (Referenz hält den Datensatz).
func _on_shipyard_done() -> void:
	_shipyard_open = false
	if not _open_shipyard_rec.is_empty():
		_open_shipyard_rec["after"] = _snapshot()
		_open_shipyard_rec["duration_s"] = snappedf((Time.get_ticks_msec() - _shipyard_open_msec) / 1000.0, 0.01)
		_open_shipyard_rec = {}


func _on_run_started() -> void:
	_rec = {
		"meta": {
			"version": LOG_VERSION,
			"timestamp": Time.get_datetime_string_from_system(true),
			"bot": AutoPilot.is_active(),
			"policy": AutoPilot.policy_name(),
			"filler": AutoPilot.filler_active(),
			"run": AutoPilot.run_counter,
		},
		"start_config": {
			"credits": RunState.credits,
			"nodes_per_zone": RunState.config.nodes_per_zone,
			"start_weapon": "",
		},
		"leak_audit": _leak_audit(),
		"nodes": [],
	}
	_weapons = []
	_chips = []
	_chip_unsockets = []
	_artifacts = []
	_current_node_rec = {}
	_open_shipyard_rec = {}
	_run_started_msec = Time.get_ticks_msec()
	if not _rec["leak_audit"]["ok"]:
		push_warning("[GameLog] reset_run()-Leak: %s" % str(_rec["leak_audit"]["issues"]))


func _on_node_entered(node_index: int) -> void:
	## Snapshot NACH dem Knotenwechsel (Spec §5) — im Folgeknoten-Rec vermerkt.
	if not _current_node_rec.is_empty():
		_current_node_rec["entered_next_t_s"] = snappedf(_run_elapsed_s(), 0.01)


func _on_node_completed(node_index: int) -> void:
	## Snapshot UNMITTELBAR VOR dem Knotenwechsel (Spec §5).
	if not _current_node_rec.is_empty() and int(_current_node_rec.get("node", -1)) == node_index:
		_current_node_rec["after"] = _snapshot()


func _on_battle_started(node_index: int) -> void:
	## M10: tatsächlich gewürfelte Gruppe (Fortschritt statt Knotennummer).
	var group_id: StringName = &"?"
	if main.battlefield != null and main.battlefield.last_group_id != &"":
		group_id = main.battlefield.last_group_id
	_current_node_rec = {
		"node": node_index,
		"type": _node_type(node_index),
		"group": String(group_id),
		"before": _snapshot(),
		"battle": null,
		"shipyard": null,
		"after": null,
	}
	## Boss-Verifikation (MR6-Fund): BOSS_HP_MULT war im MR6-Lauf trotz
	## korrektem Code nicht wirksam (Run 80: Sieg in 5,07 s). Der Log schreibt
	## jetzt die zur Laufzeit TATSACHELICH gesetzte Boss-Hoehe mit, damit die
	## naechste Messreihe den Multiplikator direkt belegt.
	if main != null and main.get("battlefield") != null:
		var bf: Node = main.get("battlefield")
		var boss: Node = bf.get("boss")
		if boss != null and is_instance_valid(boss):
			_current_node_rec["boss"] = {
				"max_hull": snappedf(float(boss.get("max_hull")), 0.1),
				"max_shield": snappedf(float(boss.get("max_shield")), 0.1),
			}
	if not _rec.is_empty():
		_rec["nodes"].append(_current_node_rec)
	_battle_kills_start = RunState.kills
	_emergency_in_battle = false
	_emergency_at_s = -1.0


func _on_battle_ended(node_index: int, victory: bool, duration: float) -> void:
	if not _current_node_rec.is_empty() and int(_current_node_rec.get("node", -1)) == node_index:
		_current_node_rec["battle"] = {
			"victory": victory,
			"duration_s": snappedf(duration, 0.01),
			"kills": RunState.kills - _battle_kills_start,
			"emergency": _emergency_in_battle,
			"emergency_at_s": snappedf(_emergency_at_s, 0.1) if _emergency_at_s >= 0.0 else -1.0,
		}


func _on_weapon_acquired(weapon_id: StringName, tier: int) -> void:
	var entry := {"id": String(weapon_id), "tier": tier}
	_weapons.append(entry)
	if not _rec.is_empty() and String(_rec["start_config"]["start_weapon"]).is_empty():
		_rec["start_config"]["start_weapon"] = String(weapon_id)
	_shipyard_action({"kind": "waffe_kauf", "id": String(weapon_id), "tier": tier})


func _on_weapon_merged(weapon_id: StringName, from_tier: int, to_tier: int) -> void:
	for w in _weapons:
		if w["id"] == String(weapon_id) and int(w["tier"]) == from_tier:
			w["tier"] = to_tier
			break
	_shipyard_action({"kind": "merge", "id": String(weapon_id), "from_tier": from_tier, "to_tier": to_tier})


func _on_weapon_rejected(weapon_id: StringName, reason: StringName) -> void:
	_shipyard_action({"kind": "abgelehnt", "id": String(weapon_id), "grund": String(reason)})


func _on_item_acquired(item_id: StringName) -> void:
	_shipyard_action({"kind": "item_kauf", "id": String(item_id)})


## Werft-Reroll (MR5): als Werft-Aktion loggen (Nummer 1 = 12 CR, 2 = 25 CR).
func _on_shipyard_rerolled(cost: int, reroll_index: int) -> void:
	_shipyard_action({"kind": "reroll", "kosten": cost, "nummer": reroll_index})


## Chips (P2b1): Angebot, Auflösung (Chip/Sockel oder Credits) und Endbestand.
func _on_chip_offered(node_index: int, offer_ids: Array) -> void:
	if _current_node_rec.is_empty():
		return
	var ids: Array = []
	for id in offer_ids:
		ids.append(String(id))
	_current_node_rec["chip"] = {"node": node_index, "offers": ids, "resolved": null}


func _on_chip_socketed(chip_id: StringName, slot_index: int) -> void:
	_chips.append({"id": String(chip_id), "slot": slot_index})
	if not _current_node_rec.is_empty() and _current_node_rec.has("chip"):
		_current_node_rec["chip"]["resolved"] = {"kind": "chip", "id": String(chip_id), "slot": slot_index}


## M5 (Nutzerbeschluss): Chip-Abnahme ins Inventar (kostenlos) — Buchung als
## eigene Liste; Bots sockeln nie um, Messreihen bleiben unverändert.
func _on_chip_unsocketed(chip_id: StringName, slot_index: int) -> void:
	for i in range(_chips.size() - 1, -1, -1):
		if _chips[i]["id"] == String(chip_id) and _chips[i]["slot"] == slot_index:
			_chips.remove_at(i)
			break
	_chip_unsockets.append({"id": String(chip_id), "slot": slot_index})


func _on_chip_credits_taken(amount: int) -> void:
	if not _current_node_rec.is_empty() and _current_node_rec.has("chip"):
		_current_node_rec["chip"]["resolved"] = {"kind": "credits", "amount": amount}


## Nutzerbeschluss: volle Sockel — Picker-Chip direkt ins Inventar (Endbestand
## landet via chip_inventory_final im Record; hier wird der Picker-Entscheid
## aufgelöst, damit Messreihen die Wahl nachvollziehen können).
func _on_chip_stored(chip_id: StringName) -> void:
	if not _current_node_rec.is_empty() and _current_node_rec.has("chip"):
		_current_node_rec["chip"]["resolved"] = {"kind": "inventar", "id": String(chip_id)}


## Artefakte (P2c): Angebot + Erwerb je Knoten, Endbestand, Leak-Audit.
func _on_artifact_offered(node_index: int, offer_ids: Array) -> void:
	if _current_node_rec.is_empty():
		return
	var ids: Array = []
	for id in offer_ids:
		ids.append(String(id))
	_current_node_rec["artifact"] = {"node": node_index, "offers": ids, "resolved": null}


func _on_artifact_acquired(artifact_id: StringName) -> void:
	_artifacts.append(String(artifact_id))
	if not _current_node_rec.is_empty() and _current_node_rec.has("artifact"):
		_current_node_rec["artifact"]["resolved"] = String(artifact_id)


## Aktionen nur der Werft zuordnen, wenn sie gerade offen ist (Kaufpfad).
func _shipyard_action(action: Dictionary) -> void:
	if not _open_shipyard_rec.is_empty():
		action["t_s"] = snappedf(_run_elapsed_s(), 0.01)
		_open_shipyard_rec["actions"].append(action)


func _on_run_ended(victory: bool) -> void:
	## Deferred geschrieben: run_ended wird innerhalb der battle_ended-Signal-
	## Kette emittiert (main → _show_end_overlay). Der Deferred-Aufruf stellt
	## sicher, dass ALLE battle_ended-Handler zuerst durchgelaufen sind — sonst
	## fehlte der entscheidende letzte Kampf (Boss-Sieg/Todes-Kampf) im Log.
	call_deferred("_finalize_run", victory)


func _finalize_run(victory: bool) -> void:
	if _rec.is_empty():
		return
	var battle_s := 0.0
	var shipyard_s := 0.0
	for nrec in _rec["nodes"]:
		if nrec.get("battle") != null:
			battle_s += float(nrec["battle"]["duration_s"])
		if nrec.get("shipyard") != null:
			shipyard_s += float(nrec["shipyard"].get("duration_s", 0.0))
	_rec["durations"] = {
		"run_real_s": snappedf(_run_elapsed_s(), 0.01),
		"run_game_s": snappedf(RunState.run_time, 0.01),
		"battles_s": snappedf(battle_s, 0.01),
		"shipyard_s": snappedf(shipyard_s, 0.01),
	}
	_rec["weapons_final"] = _weapons.duplicate(true)
	_rec["items_final"] = _item_counts()
	_rec["chips_final"] = _chips.duplicate(true)
	_rec["chips_unsockets"] = _chip_unsockets.duplicate(true)
	_rec["chip_inventory_final"] = RunState.chip_inventory.duplicate()
	_rec["artifacts_final"] = _artifacts.duplicate(true)
	var p = main.get("player") if main != null else null
	var hull := -1.0
	var shield := -1.0
	if p != null and is_instance_valid(p):
		hull = p.hull
		shield = p.shield
	_rec["end"] = {
		"victory": victory,
		"node": RunState.node_index,
		"credits": RunState.credits,
		"kills": RunState.kills,
		"battles_won": RunState.battles_won,
		"battle_count": RunState.battle_count,
		"shipyard_visits": RunState.shipyard_visits,
		"hull": int(round(hull)),
		"shield": int(round(shield)),
		"speed": RunState.speed,
	}
	## Diagnosen drainen (Watchdog/Stuck/SLOT VOLL/blockierte Aktionen).
	var diags: Array = AutoPilot.diagnostics.duplicate(true)
	AutoPilot.diagnostics.clear()
	_rec["diagnostics"] = diags
	_write_record()
	_rec = {}
	_current_node_rec = {}
	_open_shipyard_rec = {}


## Zustands-Snapshot (Spec §5: vor/nach Knotenwechseln und Werft-Aktionen).
func _snapshot() -> Dictionary:
	var p = main.get("player") if main != null else null
	var hull := -1.0
	var max_hull := -1.0
	var shield := -1.0
	var max_shield := -1.0
	if p != null and is_instance_valid(p):
		hull = p.hull
		max_hull = p.max_hull
		shield = p.shield
		max_shield = p.max_shield
	return {
		"t_s": snappedf(_run_elapsed_s(), 0.01),
		"node": RunState.node_index,
		"credits": RunState.credits,
		"kills": RunState.kills,
		"hull": int(round(hull)),
		"max_hull": int(round(max_hull)),
		"shield": int(round(shield)),
		"max_shield": int(round(max_shield)),
		"weapons": _weapons.duplicate(true),
		"items": _item_counts(),
	}


func _item_counts() -> Array:
	var counts := {}
	for item in RunState.owned_items:
		var key := String(item.id)
		counts[key] = int(counts.get(key, 0)) + 1
	var list: Array = []
	for key in counts.keys():
		list.append({"id": key, "count": counts[key]})
	return list


func _node_type(node_index: int) -> String:
	## M10: Typ aus dem Sektor-Graphen (data/maps/*.tres) statt linearer Zone.
	if RunState.sector == null:
		return "kampf"
	var nd := RunState.sector.node(node_index)
	if nd == null:
		return "kampf"
	if nd.boss:
		return "boss"
	match nd.type:
		NodeMapData.TYPE_STATION:
			return "station"
		NodeMapData.TYPE_REPAIR_YARD:
			return "repair_yard"
		NodeMapData.TYPE_WRECK:
			return "wreck"
	return "kampf"


func _run_elapsed_s() -> float:
	if _run_started_msec == 0:
		return 0.0
	return (Time.get_ticks_msec() - _run_started_msec) / 1000.0


## reset_run()-Leak-Audit (Spec §5): sind nach reset_run()+start_run()
## sämtliche Felder deterministisch im Anfangszustand?
func _leak_audit() -> Dictionary:
	var issues: Array = []
	if RunState.credits != RunState.config.starting_credits:
		issues.append("credits=%d ( erwartet %d)" % [RunState.credits, RunState.config.starting_credits])
	if RunState.kills != 0:
		issues.append("kills=%d" % RunState.kills)
	if RunState.battle_count != 0:
		issues.append("battle_count=%d" % RunState.battle_count)
	if RunState.battles_won != 0:
		issues.append("battles_won=%d" % RunState.battles_won)
	if RunState.run_time > 0.001:
		issues.append("run_time=%.2f" % RunState.run_time)
	if not RunState.owned_items.is_empty():
		issues.append("owned_items nicht leer (%d)" % RunState.owned_items.size())
	if RunState.shipyard_visits != 0:
		issues.append("shipyard_visits=%d" % RunState.shipyard_visits)
	if RunState.node_index != 1:
		issues.append("node_index=%d" % RunState.node_index)
	## M10: Sternenkarte — Sektor muss geladen sein (lineare Knotenstatus-Liste
	## wurde durch node_cleared/sektor ersetzt).
	if RunState.sector == null:
		issues.append("sektor nicht geladen")
	elif RunState.sector.node_count() == 0:
		issues.append("sektor leer")
	if RunState.speed != 1.0:
		issues.append("speed=%.1f" % RunState.speed)
	if not RunState.socketed_chips.is_empty():
		issues.append("socketed_chips nicht leer (%d)" % RunState.socketed_chips.size())
	if not RunState.chip_inventory.is_empty():
		issues.append("chip_inventory nicht leer (%d)" % RunState.chip_inventory.size())
	if not RunState.owned_artifacts.is_empty():
		issues.append("owned_artifacts nicht leer (%d)" % RunState.owned_artifacts.size())
	return {"ok": issues.is_empty(), "issues": issues}


func _write_record() -> void:
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		push_error("[GameLog] Kann %s nicht öffnen (Fehler %d)" % [LOG_PATH, FileAccess.get_open_error()])
		return
	f.seek_end()
	f.store_line(JSON.stringify(_rec))
	f.close()


func _clear_log() -> void:
	var f := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f != null:
		f.close()
