extends Node2D
## Hauptszene (Phase 1): Run-Start mit Waffenwahl 1 aus 7, linearer Kampf-Loop
## über die 10-Knoten-Testzone, Sieg/Niederlage-Overlays, Tempo 1x/2x/4x.
## Werft (Kauf/Merge/Reparatur) folgt in M4 —TEMP: nach jedem Sieg erhält das
## Schiff eine Zufallswaffe, damit Slot-/Merge-Logik und spätere Knoten spielbar sind.

const BRASS := Color(0.72, 0.63, 0.36)
const ION := Color(0.62, 0.85, 0.69)

var battlefield: Battlefield
var hud: Hud
var player: PlayerShip = null
var _overlay: CanvasLayer = null
var _run_time_accumulated := false


func _ready() -> void:
	Engine.time_scale = 1.0
	randomize()
	RunState.reset_run()  # Sauberer Start auch nach Szenen-Reload (Spec §1.1)
	battlefield = Battlefield.new()
	add_child(battlefield)
	Events.battle_ended.connect(_on_battle_ended)
	hud = Hud.new()
	add_child(hud)
	hud.setup(battlefield, null)
	_show_start_overlay()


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


func _set_speed(multiplier: float) -> void:
	RunState.set_speed(multiplier)
	Engine.time_scale = multiplier


func _show_start_overlay() -> void:
	_close_overlay()
	_overlay = CanvasLayer.new()
	_overlay.layer = 30
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.03, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := Label.new()
	title.text = "ION SABER"
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Wähle deine Startwaffe (Tier I, 1 Chip-Sockel)"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.87, 0.82))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for weapon in WeaponsDB.get_all():
		var button := Button.new()
		button.text = "%s\n%d Schaden · %.2f/s" % [weapon.display_name, int(weapon.base_damage), weapon.shots_per_second]
		button.custom_minimum_size = Vector2(290, 62)
		button.add_theme_font_size_override("font_size", 14)
		var weapon_id: StringName = weapon.id
		button.pressed.connect(func(): _start_run(weapon_id))
		grid.add_child(button)


func _start_run(weapon_id: StringName) -> void:
	RunState.start_run()
	player = PlayerShip.new()
	player.setup(battlefield, Battlefield.PLAYER_POS)
	player.add_weapon(WeaponsDB.get_by_id(weapon_id), 1)
	battlefield.set_player(player)
	hud.setup(battlefield, player)
	_set_speed(1.0)
	_close_overlay()
	battlefield.start_battle(RunState.node_index)


func _on_battle_ended(node_index: int, victory: bool, duration: float) -> void:
	if victory:
		RunState.battles_won += 1
	if victory and RunState.node_index >= RunState.NODES_PER_ZONE:
		_show_end_overlay(true)
		return
	if not victory:
		_show_end_overlay(false)
		return
	# TEMP(M4): bis die Werft existiert, gibt jeder Sieg eine Zufallswaffe —
	# damit Slots, Auto-Merge und spätere Gruppen spielbar bleiben.
	var pool := WeaponsDB.get_all()
	player.add_weapon(pool[randi() % pool.size()], 1)
	player.hull = player.max_hull
	player.shield = player.max_shield
	RunState.advance_node()
	_show_victory_overlay(node_index, duration)


func _show_victory_overlay(node_index: int, duration: float) -> void:
	var next_node: int = RunState.node_index
	var lines: Array[String] = [
		"Knoten %d überstanden (%.1f s)" % [node_index, duration],
		"Kills: %d · Credits: %d" % [RunState.kills, RunState.credits],
	]
	_make_overlay(
		"SIEG",
		lines,
		"Weiter → Knoten %d" % next_node,
		func():
			_close_overlay()
			battlefield.start_battle(RunState.node_index)
	)


func _show_end_overlay(victory: bool) -> void:
	var minutes := int(RunState.run_time) / 60
	var seconds := int(RunState.run_time) % 60
	var lines: Array[String] = []
	if victory:
		lines.append("Die Zone ist gesichert — Overlord vernichtet!")
	else:
		lines.append("Die Hülle ist gefallen bei Knoten %d." % RunState.node_index)
	lines.append("Spielzeit: %02d:%02d · Knoten: %d/%d" % [minutes, seconds, RunState.node_index, RunState.NODES_PER_ZONE])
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
	var button_center := CenterContainer.new()
	button_center.add_child(button)
	box.add_child(button_center)


func victory_title(title_text: String) -> bool:
	return title_text == "ZONE GESICHERT"


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
