class_name ControlsView
extends CanvasLayer
## Steuerungs- und Tastenbelegungs-Ansicht (Spec §3): per Mausklick vom
## Startbildschirm und aus dem Spielmenü aufrufbar. Erklärt die reine
## Mausbedienung (Klicken, Hover, Drag-and-Drop) sowie die optionalen
## Tastatur-Shortcuts. Kein Spielzug erfordert die Tastatur.

## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION
const PARCHMENT := ArtDeco.PARCHMENT


static func open(parent: Node) -> void:
	## Legt die Ansicht als Kind-CanvasLayer (Layer 45) über den Aufrufer.
	var view := ControlsView.new()
	view.layer = 45
	parent.add_child(view)


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.02, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Klick auf den Hintergrund schließt die Ansicht.
	dim.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			queue_free())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = ArtDeco.CARD_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.9)
	style.set_border_width_all(2)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	ArtDeco.add_double_frame(panel, 5.0)  ## Messing-Doppellinie (Deco-Rahmen)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "STEUERUNG & TASTENBELEGUNG"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	box.add_child(columns)

	var mouse_box := VBoxContainer.new()
	mouse_box.add_theme_constant_override("separation", 5)
	mouse_box.custom_minimum_size = Vector2(340, 0)
	columns.add_child(mouse_box)
	_section(mouse_box, "MAUSBEDIENUNG (Standard)")
	_line(mouse_box, "Klicken", "Run starten, Waffe wählen, Werft-Käufe/Auto-Merge, Reparatur, Weiter, Menü-Buttons")
	_line(mouse_box, "Hover", "Pause-sichere Tooltips: Waffen (Tier/Werte/Mechanik), Items, Stats, Werft-Karten")
	_line(mouse_box, "Drag-and-Drop", "Für kommende Systeme: Chips in Waffen-Sockel, Ionenschmiede (Phase 2/3)")

	var keys_box := VBoxContainer.new()
	keys_box.add_theme_constant_override("separation", 5)
	keys_box.custom_minimum_size = Vector2(300, 0)
	columns.add_child(keys_box)
	_section(keys_box, "TASTATUR (optional)")
	_line(keys_box, "1 / 2 / 4", "Spieltempo 1x / 2x / 4x — nie erforderlich")
	_line(keys_box, "F9", "Simulations-Bot an/aus (folgt mit der Messreihe, M6)")
	_line(keys_box, "Esc", "Spielmenü öffnen/schließen — KEINE taktische Pause, der Kampf läuft weiter")
	_line(keys_box, "F11", "Vollbild an/aus (auch als Button im Spielmenü)")

	var close := Button.new()
	close.text = "Schließen"
	close.custom_minimum_size = Vector2(200, 40)
	ArtDeco.style_button(close, 15)
	close.pressed.connect(queue_free)
	var close_center := CenterContainer.new()
	close_center.add_child(close)
	box.add_child(close_center)


func _section(parent: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", ION)
	parent.add_child(label)


func _line(parent: VBoxContainer, key: String, desc: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key_label := Label.new()
	key_label.text = key
	key_label.custom_minimum_size = Vector2(110, 0)
	key_label.add_theme_font_size_override("font_size", 13)
	key_label.add_theme_color_override("font_color", BRASS)
	row.add_child(key_label)
	var desc_label := Label.new()
	desc_label.text = desc
	desc_label.add_theme_font_size_override("font_size", 13)
	desc_label.add_theme_color_override("font_color", PARCHMENT)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(desc_label)
