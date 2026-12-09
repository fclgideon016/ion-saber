class_name StartScreen
extends CanvasLayer
## Startbildschirm (Spec §3): eigener Art-Deco-Bildschirm zum Initiieren des
## Runs per Mausklick — Hauptmenü (Run starten / Steuerung / Beenden) und
## Waffenwahl 1 aus 7 mit pause-sicheren Tooltips. RunState.reset_run()
## übernimmt der Aufrufer (main) beim Run-Start.

signal run_started(weapon_id: StringName)

const BRASS := Color(0.72, 0.63, 0.36)
const ION := Color(0.62, 0.85, 0.69)
const PARCHMENT := Color(0.85, 0.87, 0.82)

var _menu_root: Control
var _weapon_root: Control


func _ready() -> void:
	_menu_root = _build_menu_view()
	add_child(_menu_root)
	_weapon_root = _build_weapon_view()
	add_child(_weapon_root)
	_weapon_root.visible = false


func _build_menu_view() -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.03, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "ION SABER"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Sci-Fi-Roguelite-Auto-Battler — Build statt Mikromanagement"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", PARCHMENT)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	box.add_child(_spacer(10))
	_button(box, "Run starten", func(): _show_weapons())
	_button(box, "Steuerung", func(): ControlsView.open(self))
	_button(box, "Beenden", func(): get_tree().quit())

	var hint := Label.new()
	hint.text = "Reine Maussteuerung — Shortcuts (1/2/4, F9, Esc) optional"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", ION)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_spacer(6))
	box.add_child(hint)
	return root


func _build_weapon_view() -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.03, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "Wähle deine Startwaffe (Tier I, 1 Chip-Sockel)"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Kauf, Auto-Merge und Reparatur folgen in der Werft (Knoten 3 / 6 / 9)."
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", PARCHMENT)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)

	for weapon in WeaponsDB.get_all():
		var weapon_id: StringName = weapon.id
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.08, 0.06, 0.98)
		style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.5)
		style.set_border_width_all(1)
		style.set_content_margin_all(8)
		panel.add_theme_stylebox_override("panel", style)
		Tooltip.instance.attach(panel, weapon.display_name, Tooltip.weapon_lines(weapon, 1))
		var button := Button.new()
		button.text = "%s\nTier I · %d Schaden · %.2f/s" % [weapon.display_name, int(weapon.base_damage), weapon.shots_per_second]
		button.custom_minimum_size = Vector2(300, 60)
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func(): run_started.emit(weapon_id))
		panel.add_child(button)
		grid.add_child(panel)

	var back := Button.new()
	back.text = "Zurück"
	back.custom_minimum_size = Vector2(180, 36)
	back.add_theme_font_size_override("font_size", 13)
	back.pressed.connect(func(): _show_menu())
	var back_center := CenterContainer.new()
	back_center.add_child(back)
	box.add_child(back_center)
	return root


## Schließt den Startbildschirm nach Run-Start (inkl. evtl. offener
## Steuerungs-Ansicht als Kind) — sonst bliebe die Auswahl das Bild verdecken.
func close() -> void:
	for child in get_children():
		if child is ControlsView:
			child.queue_free()
	visible = false
	_bot_chosen = false


## M6: Bot-Waffenwahl — erste verfügbare Präferenz (sonst Zufall), exakt
## derselbe Pfad wie der Maus-Klick (run_started-Signal → main._start_run).
func bot_choose(preferred: Array) -> void:
	if _bot_chosen or not visible:
		return
	_bot_chosen = true
	var all: Array = []
	for weapon in WeaponsDB.get_all():
		all.append(weapon.id)
	var choice: StringName = &""
	for pid in preferred:
		if pid in all:
			choice = pid
			break
	if choice == &"":
		choice = all[randi() % all.size()]
	print("[AutoPilot] Startwaffe: %s" % choice)
	run_started.emit(choice)


var _bot_chosen := false


func _show_weapons() -> void:
	_menu_root.visible = false
	_weapon_root.visible = true


func _show_menu() -> void:
	_weapon_root.visible = false
	_menu_root.visible = true


func _button(parent: VBoxContainer, text: String, on_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 46)
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(on_pressed)
	parent.add_child(button)


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer
