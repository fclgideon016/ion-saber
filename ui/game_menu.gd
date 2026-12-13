class_name GameMenu
extends CanvasLayer
## Spielmenü (Spec §3): jederzeit per Esc oder per Mausklick (HUD-Button)
## erreichbar. Zeigt Steuerung/Tastenbelegung, Rückkehr zum Startbildschirm
## und Beenden — OHNE taktische Pause: der Echtzeit-Kampfloop läuft weiter,
## keine get_tree().paused-Nutzung, Tooltips (Layer 50) bleiben aktiv.

signal controls_requested
signal to_start_requested
signal quit_requested
signal menu_toggled(open: bool)  ## M4c-Feedback: Öffnen/Schließen pausiert zusätzlich.
signal bot_toggled  ## M6: Simulations-Bot umschalten (F9 parallel möglich).

## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION

var _root: Control
var _fullscreen_button: Button


func setup() -> void:
	## setup() vor add_child() — strikt (Spec §5).
	layer = 42
	visible = false


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.02, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Bewusst NICHT blockierend für die Maus im Kampffeld? Doch — Klicks auf
	# das Menü sollen nicht durchsickern; dim friert Maus-Events ein.
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = ArtDeco.CARD_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.9)
	style.set_border_width_all(2)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	ArtDeco.add_double_frame(panel, 5.0)  ## Messing-Doppellinie (Deco-Rahmen)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "SPIELMENÜ"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(ArtDeco.deco_divider(220.0))  ## Ornament-Trenner unter dem Titel

	var hint := Label.new()
	hint.text = "Der Kampf läuft im Echtzeit-Loop weiter (keine taktische Pause)."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", ION)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	_button(box, "Steuerung & Tastenbelegung", func(): controls_requested.emit())
	_fullscreen_button = _button(box, "VOLLBILD (F11)", _toggle_fullscreen)
	_refresh_fullscreen_label()
	_button(box, "BOT (F9)", func(): bot_toggled.emit())  ## M6: Simulations-Bot
	_button(box, "Zum Startbildschirm", func(): _close(); to_start_requested.emit())
	_button(box, "Spiel beenden", func(): quit_requested.emit())
	_button(box, "Zurück (Esc)", func(): _close())


func _button(parent: VBoxContainer, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 42)
	ArtDeco.style_button(button, 15)
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button


## Vollbild-Umschalter (F11 oder Menü-Button): behebt versetzte/große
## Fenster auf kleinen Monitoren — das logische 1280x720-Raster skaliert
## per canvas_items-Stretch automatisch auf die volle Bildschirmgröße.
func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_refresh_fullscreen_label()


func _refresh_fullscreen_label() -> void:
	if _fullscreen_button == null:
		return
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen_button.text = "FENSTERMODUS (F11)" if fs else "VOLLBILD (F11)"


func toggle() -> void:
	visible = not visible
	menu_toggled.emit(visible)


func _close() -> void:
	if not visible:
		return
	visible = false
	menu_toggled.emit(false)
