extends Node2D
## Hauptszene (Phase 1): Run-Start mit Waffenwahl 1 aus 7, Sieg/Niederlage-
## Overlays, Tempo 1x/2x/4x.
## M10 (Sternenkarte, Nutzerbeschluss): freie Bewegung über die 15-Knoten-
## Sektoren (data/maps/*.tres) — Knotenwahl über star_map.tscn, Kampf/
## Werft/Reparatur/Wrack je Knotentyp; Boss am Sektor-Ende mit festen Werten.

const BRASS := Color(0.72, 0.63, 0.36)
const ION := Color(0.62, 0.85, 0.69)
## M10: Die Knoten-Ereignisse (Typ, Folgen, WRECK-Gewichte) liegen je Sektor
## als data/maps/sector_*.tres — im Godot-Editor im Inspector anpassbar.
## Credits-Ausweichoption bei vollen Sockeln (P2b1): Wert seit M8a in
## data/run_config.tres.

var battlefield: Battlefield
var hud: Hud
var player: PlayerShip = null
var shipyard: Shipyard = null
var game_menu: GameMenu = null
var start_screen: StartScreen = null
var autopilot: AutoPilot = null
var debug_overlay: DebugOverlay = null  ## M8e: F1 (Editor-Umbau Phase C)
var gamelog: GameLog = null
var chip_picker: ChipPicker = null       ## P2b1: 1-aus-3-Chip-Wahl
var artifact_picker: ArtifactPicker = null  ## P2c: 1-aus-3-Artefakt-Wahl
var star_map: StarMap = null             ## M10: Sternenkarte (freie Bewegung)
var repair_yard: RepairYard = null       ## M10: Reparaturhof-Knoten
var wreck_event: WreckEvent = null       ## M10: Wrack-Knoten (Loot/Hinterhalt)
var _pending_chip: ChipData = null       ## gewählter Chip im Equipping-Modus
var _pending_offers: Array = []          ## Picker-Angebote (Rechtsklick-Abbruch zeigt sie erneut)
var _pending_credits_fallback := 0
var _pending_from_inventory := -1        ## M5: Index im Inventar (Umsockeln via Menü)
var _artifact_after_chip := false        ## P2c: verkettete Picker am Knoten
var _overlay: CanvasLayer = null
var _overlay_kind: StringName = &""          ## &"victory" / &"end" (M6 Bot)
var _overlay_action: Callable = Callable()   ## Bot-Continue (M6): gleicher Pfad wie Klick


func _ready() -> void:
	Engine.time_scale = 1.0
	randomize()
	RunState.reset_run()  # Sauberer Start auch nach Szenen-Reload (Spec §1.1)
	battlefield = Battlefield.new()
	add_child(battlefield)
	Events.battle_ended.connect(_on_battle_ended)
	add_child(load("res://scenes/ui/tooltip.tscn").instantiate())  # M6a: Szene (Deco-Panel im Editor)
	## M4d: Gegner-Hover-Probe — Mausposition gegen die Treffer-Ellipsen/
	## Rechtecke der lebenden Gegner prüfen, Tooltip mit Live-Werten zeigen.
	Tooltip.instance.probe = _enemy_tooltip_probe
	hud = load("res://scenes/ui/hud.tscn").instantiate()  ## M6b: Szene (Panels im Editor editierbar)
	add_child(hud)
	hud.setup(battlefield, null)
	hud.menu_pressed.connect(_toggle_menu)
	## P2b1: Klick-Equipping an den Waffen-Kacheln des HUD.
	hud.weapon_tile_clicked.connect(_on_weapon_tile_clicked)
	hud.chip_mode_cancelled.connect(_on_chip_mode_cancelled)
	## M5: Chip-Abnahme (Sockel-Reihe an der Kachel) — kostenlos ins Inventar.
	hud.chip_remove_requested.connect(_on_chip_remove_requested)
	## Kampf-UI/Kampffeld erst nach Run-Start zeigen (M4c-Fix: nichts vom
	## Gefecht auf dem Startbildschirm sichtbar).
	battlefield.visible = false
	hud.visible = false
	game_menu = GameMenu.create()  # Editor-Umbau MR7: Szene scenes/ui/game_menu.tscn
	game_menu.setup()  # setup() vor add_child() — strikt (Spec §5)
	game_menu.controls_requested.connect(func(): ControlsView.open(self))
	game_menu.to_start_requested.connect(_on_to_start)
	game_menu.quit_requested.connect(func(): get_tree().quit())
	game_menu.menu_toggled.connect(_on_menu_toggled)
	game_menu.bot_toggled.connect(_toggle_bot)
	## M5: Inventar-Slots im Menü — Klick startet den Chip-Modus (Umsockeln).
	game_menu.inventory_chip_clicked.connect(_on_inventory_chip_clicked)
	add_child(game_menu)
	# M4c: eigener Startbildschirm statt Overlay — tooltip-faehig.
	# Editor-Umbau MR7: Szene instanziert (create()-Fabrik, setup() entfaellt).
	start_screen = StartScreen.create()
	start_screen.run_started.connect(_start_run)
	add_child(start_screen)
	# M6: Simulations-Bot (F9 / MENÜ-Button) — statics überleben Szenen-Reloads.
	autopilot = AutoPilot.new()
	autopilot.setup(self)  # setup() vor add_child() — strikt (Spec §5)
	add_child(autopilot)
	# M7: JSONL-Gamelog — node_type-Snapshots, Diagnosen, Leak-Audit pro Run.
	gamelog = GameLog.new()
	gamelog.setup(self)  # setup() vor add_child() — strikt (Spec §5)
	add_child(gamelog)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if RunState.run_active:
		RunState.run_time += delta


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		match event.keycode:
			KEY_1:
				_set_speed(1.0)
			KEY_2:
				_set_speed(2.0)
			KEY_4:
				_set_speed(4.0)
			KEY_ESCAPE:
				_toggle_menu()
			KEY_F11:
				game_menu._toggle_fullscreen()
			KEY_F9:
				_toggle_bot()
			KEY_F1:
				_toggle_debug_overlay()


## M4d: Hover-Probe für Gegner-Tooltips — liefert {"title", "lines"} oder null.
func _enemy_tooltip_probe(mouse: Vector2):
	if battlefield == null or not is_instance_valid(battlefield) or not battlefield.visible:
		return null
	for child in battlefield.enemies_node.get_children():
		var enemy := child as EnemyShip
		if enemy != null and not enemy.dead and enemy.contains_point(mouse):
			return {
				"title": String(enemy.data.display_name),
				"lines": [
					{"text": "Hülle %d / %d" % [int(round(enemy.hull)), int(round(enemy.max_hull))], "color": Color(0.45, 0.62, 0.47)},
					{"text": "Schild %d / %d" % [int(round(enemy.shield)), int(round(enemy.max_shield))], "color": Color(0.44, 0.65, 0.78)},
					{"text": "Schaden %.0f · Angriff alle %.1f s" % [enemy.data.damage, enemy.data.attack_interval], "color": Color(0.85, 0.87, 0.82)},
					{"text": "Angriffsmuster: %s · Credits %d" % [ENEMY_PATTERN_NAMES.get(enemy.data.pattern, "?"), enemy.data.credits], "color": Color(0.72, 0.63, 0.36)},
				],
			}
	return null

## Lesbare Namen der Feuermuster (Spec §2.1).
const ENEMY_PATTERN_NAMES := {
	&"single": "Einzelschuss",
	&"fan": "Fächer-Salve",
	&"ring": "Ring-Salve",
	&"boss_salvo": "Boss-Salve",
}


## M6: Bot umschalten (F9 oder MENÜ-Button im Spielmenü).
func _toggle_bot() -> void:
	if autopilot != null:
		autopilot.toggle()


## M8e: Debug-Overlay (F1) — Ansichten laden, Credits/Hülle setzen.
func _toggle_debug_overlay() -> void:
	if debug_overlay == null:
		debug_overlay = load("res://scenes/ui/debug_overlay.tscn").instantiate()
		debug_overlay.setup(self)  # setup() vor add_child() — strikt (Spec §5)
		add_child(debug_overlay)
	debug_overlay.toggle()


## M6 Bot-API: Overlay-Kind und Continue über denselben Pfad wie der Klick.
func has_overlay() -> bool:
	return _overlay != null


func overlay_kind() -> StringName:
	return _overlay_kind


func bot_press_overlay() -> void:
	if _overlay_action.is_valid():
		var action := _overlay_action
		_close_overlay()
		action.call()


func _toggle_menu() -> void:
	## M4c-Feedback: Esc/MENÜ pausiert zusätzlich (UI-Pause über time_scale = 0
	## statt get_tree().paused — delta-basierte Systeme stehen still, die UI
	## bleibt bedienbar). Beim Schließen läuft der Kampf im gewählten Tempo weiter.
	if game_menu != null:
		game_menu.toggle()


func _on_menu_toggled(open: bool) -> void:
	Engine.time_scale = 0.0 if open else RunState.speed
	if open and game_menu != null:
		game_menu.refresh_inventory(RunState.chip_inventory)  ## M5: Inventar frisch


func _on_to_start() -> void:
	Engine.time_scale = 1.0
	RunState.reset_run()
	get_tree().reload_current_scene()


func _set_speed(multiplier: float) -> void:
	RunState.set_speed(multiplier)
	Engine.time_scale = multiplier


func _start_run(weapon_id: StringName) -> void:
	RunState.reset_run()  # Sauberer RunState vor jedem Run (Spec §1.1)
	RunState.start_run()
	## M4c-Fix: Startbildschirm (inkl. offener Steuerungs-Ansicht) schließen und
	## Kampf-UI/Kampffeld erst jetzt einblenden.
	if start_screen != null:
		start_screen.close()
	battlefield.visible = true
	hud.visible = true
	player = PlayerShip.new()
	player.setup(battlefield, Battlefield.PLAYER_POS)
	player.add_weapon(WeaponsDB.get_by_id(weapon_id), 1)
	battlefield.set_player(player)
	hud.setup(battlefield, player)
	_set_speed(1.0)
	_close_overlay()
	## M10: Run beginnt auf der Sternenkarte (Start = Knoten 1) statt direkt
	## mit einem Kampf — Bewegung/Knotenwahl über die Karte.
	_open_star_map()


func _on_battle_ended(node_index: int, victory: bool, duration: float) -> void:
	var nd := RunState.sector.node(node_index) if RunState.sector != null else null
	if victory:
		RunState.battles_won += 1
		## M10: Knoten abschließen (Events nicht erneut auslösbar) + Belohnung
		## (Spec §2.8, einheitliche Skalierung über effect_total).
		RunState.complete_node(node_index)
		Events.node_completed.emit(node_index)  # M7-Hook: Snapshot
		var node_reward := EconomySystem.node_reward()  ## M8d: Formel in systems/
		RunState.add_credits(maxi(node_reward, 0))
	## M10: Boss am Sektor-Ende (feste Werte) — Sektor 2 geschafft = Run-Sieg.
	if victory and nd != null and nd.boss:
		if RunState.sector_number >= 2:
			_show_end_overlay(true)
		else:
			_show_sector_cleared_overlay()
		return
	if not victory:
		_show_end_overlay(false)
		return
	## M10: Folgen des Siegs stehen am Knoten (chip_after/artifact_after,
	## data/maps/*.tres) — danach zurück zur Sternenkarte.
	if nd != null and nd.chip_after:
		_artifact_after_chip = nd.artifact_after
		_show_chip_picker()
		return
	_show_victory_overlay(node_index, duration)


## --- Sternenkarte (M10) ------------------------------------------------------

func _open_star_map() -> void:
	if star_map == null:
		star_map = load("res://scenes/ui/star_map.tscn").instantiate()
		star_map.node_selected.connect(_on_node_selected)
		add_child(star_map)
	battlefield.visible = false
	star_map.open_map()


## Bot-Hook (M6/M10): Sternenkarte — erreichbaren Knoten wählen.
func bot_map_move() -> void:
	if star_map != null and star_map.visible:
		star_map.bot_choose()


## Klick auf einen Kartenknoten: Bewegung (nur Nachbarn, Regel in RunState)
## und Auslösung des Knoten-Events — abgeschlossene Knoten lösen NICHTS erneut
## aus (Nutzerbeschluss M10).
func _on_node_selected(target: int) -> void:
	if player == null or not RunState.travel_to(target):
		return
	star_map.close_map()
	var nd := RunState.sector.node(target)
	if nd == null or RunState.is_node_cleared(target):
		_open_star_map()
		return
	match nd.type:
		NodeMapData.TYPE_STATION:
			_show_shipyard()  ## Nutzerbeschluss: STATION = bestehende Werft
		NodeMapData.TYPE_REPAIR_YARD:
			_show_repair_yard()
		NodeMapData.TYPE_WRECK:
			_show_wreck(nd)
		_:
			_start_node_battle(nd)


func _start_node_battle(nd: NodeMapData) -> void:
	battlefield.visible = true
	battlefield.start_battle(nd.node_index, nd.boss)


func _show_repair_yard() -> void:
	if repair_yard == null:
		repair_yard = load("res://scenes/ui/repair_yard.tscn").instantiate()
		repair_yard.setup(player)  # setup() vor add_child() — strikt (Spec §5)
		repair_yard.repair_done.connect(_on_repair_yard_done)
		add_child(repair_yard)
	repair_yard.open_yard()


func _on_repair_yard_done() -> void:
	_finish_node_without_battle()


func _show_wreck(nd: NodeMapData) -> void:
	if wreck_event == null:
		wreck_event = load("res://scenes/ui/wreck_event.tscn").instantiate()
		wreck_event.wreck_resolved.connect(_on_wreck_resolved)
		add_child(wreck_event)
	wreck_event.open_wreck(nd)


func _on_wreck_resolved(fight: bool) -> void:
	if fight:
		## Hinterhalt: normaler Kampf am Wrack-Knoten (Abschluss nach dem Sieg).
		_start_node_battle(RunState.sector.node(RunState.node_index))
		return
	_finish_node_without_battle()


## Nicht-Kampf-Knoten (Reparaturhof, Wrack-Loot) abschließen + zurück zur Karte.
func _finish_node_without_battle() -> void:
	RunState.complete_node(RunState.node_index)
	Events.node_completed.emit(RunState.node_index)  # M7-Hook: Snapshot
	_open_star_map()


func _show_shipyard() -> void:
	if shipyard == null:
		shipyard = load("res://scenes/ui/shipyard.tscn").instantiate()  ## M6c: Szene (Editor-Umbau)
		shipyard.setup(player)  # setup() vor add_child() — strikt (Spec §5)
		shipyard.shipyard_done.connect(_on_shipyard_done)
		add_child(shipyard)
	shipyard.show_shipyard()


func _on_shipyard_done() -> void:
	## M10: Werft-Besuch abgeschlossen — zurück zur Sternenkarte.
	_finish_node_without_battle()


## --- Chip-Picker & Equipping (P2b1) ----------------------------------------

## 3 zufällige Chips aus den 8 (TODO(balancing): Pool-Gewichtung je
## Knotenfortschritt); sind alle Sockel voll, rückt die Credits-Ausweichoption
## an dritte Stelle (fester Betrag, fixierter P2b1-Beschluss).
func _show_chip_picker() -> void:
	if chip_picker == null:
		chip_picker = ChipPicker.create()  # Editor-Umbau MR7: Szene scenes/ui/chip_picker.tscn
		chip_picker.chip_selected.connect(_on_chip_selected)
		chip_picker.credits_selected.connect(_on_chip_credits)
		add_child(chip_picker)
	var offers: Array = ChipsDB.get_all().duplicate()
	offers.shuffle()
	_pending_credits_fallback = RunState.config.chip_credits_fallback if player != null and player.total_free_sockets() == 0 else 0
	var offer_count := 2 if _pending_credits_fallback > 0 else 3
	_pending_offers = offers.slice(0, offer_count)
	chip_picker.show_picker(RunState.node_index - 1, _pending_offers, _pending_credits_fallback)
	var ids: Array = []
	for chip in _pending_offers:
		ids.append(chip.id)
	Events.chip_offered.emit(RunState.node_index - 1, ids)


func _on_chip_selected(chip_id: StringName) -> void:
	## Chip gewählt → Klick-Equipping-Modus (HUD-Banner, freie Sockel markiert).
	_pending_chip = ChipsDB.get_by_id(chip_id)
	if _pending_chip != null and player != null and player.total_free_sockets() > 0:
		hud.enter_chip_mode(_pending_chip.display_name)
		return
	## Nutzerbeschluss: Alle Waffen-Slots voll → der Chip verfällt NICHT,
	## sondern wandert direkt ins Inventar (Meldung im HUD-Banner).
	if _pending_chip != null:
		if RunState.chip_to_inventory(_pending_chip.id):
			Events.chip_stored.emit(_pending_chip.id)
			hud.flash_message("Alle Waffenslots belegt, Chip ist im Inventar", ArtDeco.ION)
		else:
			hud.flash_message("INVENTAR VOLL (%d/%d) — Chip verfällt" % [
				RunState.CHIP_INVENTORY_MAX, RunState.CHIP_INVENTORY_MAX], ArtDeco.DANGER)
	_pending_chip = null
	_continue_after_chips()  # defensiv: kein Equipping möglich → weiter


func _on_chip_credits(amount: int) -> void:
	## Credits-Ausweichoption (volle Sockel) — Gamelog-Buchung über das Event.
	RunState.add_credits(amount)
	Events.chip_credits_taken.emit(amount)
	_continue_after_chips()


func _on_weapon_tile_clicked(slot: int) -> void:
	_equip_pending_chip(slot)


## M5 (Nutzerbeschluss): Chip von einer Waffe abnehmen — kostenlos, ins
## Inventar (max. 6 Slots). Bei vollem Inventar bleibt der Chip gesteckt.
## M5: Inventar-Chip gewählt (Spielmenü) — Chip-Modus im HUD; der Kampf
## pausiert (Menü offen), das HUD bleibt bedienbar → Klick auf eine Kachel.
func _on_inventory_chip_clicked(index: int) -> void:
	if player == null or index < 0 or index >= RunState.chip_inventory.size():
		return
	if player.total_free_sockets() == 0:
		game_menu.set_inventory_hint("Keine freien Sockel — erst Waffe aufrüsten/Tier erhöhen", ArtDeco.DANGER)
		return
	var chip_id: StringName = RunState.chip_inventory[index]
	var chip: ChipData = ChipsDB.get_by_id(chip_id)
	if chip == null:
		return
	_pending_chip = chip
	_pending_from_inventory = index
	hud.enter_chip_mode(chip.display_name)


func _on_chip_remove_requested(slot_index: int, chip_index: int) -> void:
	if player == null:
		return
	var chip_id: StringName = RunState.unsocket_chip(slot_index, chip_index)
	if chip_id == &"":
		return
	if not RunState.chip_to_inventory(chip_id):
		RunState.socket_chip(slot_index, chip_id)  ## zurueckstecken
		hud.flash_message("INVENTAR VOLL (%d/%d) — Chip bleibt gesteckt" % [
			RunState.CHIP_INVENTORY_MAX, RunState.CHIP_INVENTORY_MAX], ArtDeco.DANGER)
		return
	Events.chip_unsocketed.emit(chip_id, slot_index)
	if game_menu != null and game_menu.visible:
		game_menu.refresh_inventory(RunState.chip_inventory)


func _equip_pending_chip(slot: int) -> bool:
	if _pending_chip == null or player == null:
		return false
	if not player.socket_chip(slot, _pending_chip.id):
		hud.flash_socket_reject(slot)  # „Sockel voll“/„leerer Slot“ — Auswahl bleibt
		return false
	if _pending_from_inventory >= 0:
		## M5: Umsockeln aus dem Inventar — KEIN Picker-Weiterschalten
		## (Knoten-Flow lief bereits; Chip verlässt das Inventar).
		RunState.chip_from_inventory(_pending_from_inventory)
		_pending_from_inventory = -1
		_pending_chip = null
		hud.exit_chip_mode()
		if game_menu != null and game_menu.visible:
			game_menu.refresh_inventory(RunState.chip_inventory)
			game_menu.set_inventory_hint("Chip in Waffe %d eingesetzt — weitere Chips oder Zurück (Esc)" % (slot + 1), ArtDeco.ION)
		return true
	_pending_chip = null
	hud.exit_chip_mode()
	_continue_after_chips()
	return true


func _on_chip_mode_cancelled() -> void:
	## Rechtsklick-Abbruch (fixierter Beschluss): der Chip verfällt nicht —
	## der Picker öffnet sich erneut mit denselben Angeboten.
	_pending_chip = null
	hud.exit_chip_mode()
	if _pending_from_inventory >= 0:
		## M5: Inventar-Abbruch — Chip BLEIBT im Inventar (kein Picker nötig).
		_pending_from_inventory = -1
		if game_menu != null and game_menu.visible:
			game_menu.set_inventory_hint("Abgebrochen — Chip bleibt im Inventar", ArtDeco.MUTED)
		return
	if chip_picker != null:
		chip_picker.show_picker(RunState.node_index - 1, _pending_offers, _pending_credits_fallback)


func _continue_after_chips() -> void:
	if player == null:
		return  # defensiv — kein Spieler (Run bereits beendet)
	## P2c: an den Knoten 5/11 verkettet — erst Artefakt-Picker, dann weiter.
	if _artifact_after_chip:
		_artifact_after_chip = false
		_show_artifact_picker()
		return
	_finish_pickers()


## 3 zufällige, noch nicht besessene Artefakte (P2c); keine Credits-Option —
## Artefakte sind einmalige Build-Entscheidungen.
func _show_artifact_picker() -> void:
	if artifact_picker == null:
		artifact_picker = ArtifactPicker.create()  # Editor-Umbau MR7: Szene scenes/ui/artifact_picker.tscn
		artifact_picker.artifact_selected.connect(_on_artifact_selected)
		add_child(artifact_picker)
	var offers: Array = []
	for artifact in ArtifactsDB.get_all():
		if not RunState.has_artifact(artifact.id):
			offers.append(artifact)
	if offers.is_empty():  # defensiv: alle 5 bereits besessen
		_finish_pickers()
		return
	offers.shuffle()
	offers = offers.slice(0, 3)
	artifact_picker.show_picker(RunState.node_index - 1, offers)
	var ids: Array = []
	for artifact in offers:
		ids.append(artifact.id)
	Events.artifact_offered.emit(RunState.node_index - 1, ids)


func _on_artifact_selected(artifact_id: StringName) -> void:
	var artifact: ArtifactData = ArtifactsDB.get_by_id(artifact_id)
	if artifact != null:
		RunState.add_artifact(artifact)
		if player != null:
			player.refresh_maxes()  # z. B. Überladungs-Relais: max. Hülle −25 %
	_finish_pickers()


func _finish_pickers() -> void:
	## Gleicher Übergang wie im Victory-Overlay: Schild gratis auffüllen,
	## Hülle bleibt persistent — M10: zurück zur Sternenkarte.
	if player == null:
		return
	player.refill_shield()
	_open_star_map()


## M6-Bot-Hooks (P2b1-Minimalpfad — volle Chip-Präferenzen folgen in P2b3).
func pending_chip_active() -> bool:
	return _pending_chip != null


func bot_chip_pick() -> void:
	if chip_picker != null and chip_picker.visible:
		var can_chip: bool = player != null and player.total_free_sockets() > 0
		chip_picker.bot_choose(can_chip, AutoPilot.chip_prefs())


func bot_chip_socket() -> void:
	if _pending_chip == null or player == null:
		return
	## Chip bevorzugt auf die Kern-Waffe des Builds sockeln (P2b3-Follow-up);
	## preferred_socket_slot fällt auf den ersten freien Slot zurück.
	var slot: int = player.preferred_socket_slot(AutoPilot.weapon_socket_prefs())
	if slot >= 0:
		_equip_pending_chip(slot)


func bot_artifact_pick() -> void:
	if artifact_picker != null and artifact_picker.visible:
		artifact_picker.bot_choose(AutoPilot.artifact_prefs())


func _show_victory_overlay(node_index: int, duration: float) -> void:
	var lines: Array[String] = [
		"Knoten %d überstanden (%.1f s)" % [node_index, duration],
		"Kills: %d · Credits: %d" % [RunState.kills, RunState.credits],
	]
	_make_overlay(
		"SIEG",
		lines,
		"Weiter → Sternenkarte",
		func():
			_close_overlay()
			player.refill_shield()  # Schild gratis zwischen Kämpfen; Hülle persistent
			_open_star_map()
	)


## M10: Sektor-Boss besiegt — mit Overlay in den nächsten Sektor (Knoten 1).
func _show_sector_cleared_overlay() -> void:
	var lines: Array[String] = [
		"Sektor %d gesichert — der Weg ist frei." % RunState.sector_number,
		"Kills: %d · Credits: %d" % [RunState.kills, RunState.credits],
	]
	_make_overlay(
		"SEKTOR GESICHERT",
		lines,
		"Weiter → Sektor %d" % (RunState.sector_number + 1),
		func():
			_close_overlay()
			player.refill_shield()
			RunState.advance_sector()
			_open_star_map()
	)


func _show_end_overlay(victory: bool) -> void:
	Events.run_ended.emit(victory)  # M7-Hook: GameLog schreibt den Run
	var minutes := int(RunState.run_time) / 60
	var seconds := int(RunState.run_time) % 60
	var lines: Array[String] = []
	if victory:
		lines.append("Beide Sektoren gesichert — Overlord vernichtet!")
	else:
		lines.append("Die Hülle ist gefallen bei Knoten %d (Sektor %d)." % [RunState.node_index, RunState.sector_number])
	lines.append("Spielzeit: %02d:%02d · Fortschritt: %d Knoten · Sektor %d" % [minutes, seconds, RunState.nodes_cleared, RunState.sector_number])
	lines.append("Siege: %d · Kills: %d · Credits: %d" % [RunState.battles_won, RunState.kills, RunState.credits])
	lines.append("Waffen: %s" % _loadout_text())
	_make_overlay(
		"ZONE GESICHERT" if victory else "NIEDERLAGE",
		lines,
		"Neuer Run",
		func():
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()
	)


func _loadout_text() -> String:
	if player == null:
		return "—"
	var parts: Array[String] = []
	for info in player.get_slot_info():
		if info["tier"] != 0:
			parts.append("%s T%d" % [info["name"], info["tier"]])
	return ", ".join(parts) if not parts.is_empty() else "—"


func _make_overlay(title_text: String, lines: Array[String], button_text: String, on_pressed: Callable) -> void:
	_close_overlay()
	_overlay = CanvasLayer.new()
	_overlay.layer = 30
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.03, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", ION if title_text == "SIEG" else (BRASS if victory_title(title_text) else Color(0.85, 0.4, 0.3)))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for line in lines:
		var label := Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color(0.85, 0.87, 0.82))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(280, 48)
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(on_pressed)
	_overlay_action = on_pressed
	_overlay_kind = &"victory" if victory_title(title_text) else &"end"
	var button_center := CenterContainer.new()
	button_center.add_child(button)
	box.add_child(button_center)


func victory_title(title_text: String) -> bool:
	return title_text == "ZONE GESICHERT" or title_text == "SEKTOR GESICHERT"


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_overlay_action = Callable()
	_overlay_kind = &""
