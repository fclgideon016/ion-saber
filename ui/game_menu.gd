class_name GameMenu
extends CanvasLayer
## Spielmenü (Spec §3): jederzeit per Esc oder per Mausklick (HUD-Button)
## erreichbar. Zeigt Steuerung/Tastenbelegung, Rückkehr zum Startbildschirm
## und Beenden — OHNE taktische Pause: der Echtzeit-Kampfloop läuft weiter,
## keine get_tree().paused-Nutzung, Tooltips (Layer 50) bleiben aktiv.
##
## Editor-Umbau (MR7, Phase B2): Die statische Struktur lebt jetzt in
## scenes/ui/game_menu.tscn (Root/Dim/Center/Panel/Box + Buttons) und kann
## im Godot-Editor angepasst werden. Dynamisches Styling (Art-Déco-Button-
## Rahmen, Doppelrahmen am Panel) bleibt Code in _ready().

signal controls_requested
signal to_start_requested
signal quit_requested
signal menu_toggled(open: bool)  ## M4c-Feedback: Öffnen/Schließen pausiert zusätzlich.
signal bot_toggled  ## M6: Simulations-Bot umschalten (F9 parallel möglich).

## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION

const GAME_MENU_SCENE := preload("res://scenes/ui/game_menu.tscn")


## Statische Fabrik (Konvention Phase B): instanziert die .tscn-Szene.
static func create() -> GameMenu:
	return GAME_MENU_SCENE.instantiate() as GameMenu


@onready var _root: Control = %Root
@onready var _panel: PanelContainer = %Panel
@onready var _fullscreen_button: Button = %FullscreenButton
@onready var _buttons: Array[Button] = [
	%ControlsButton, %FullscreenButton, %BotButton,
	%ToStartButton, %QuitButton, %BackButton,
]


func setup() -> void:
	## setup() vor add_child() — strikt (Spec §5). Layer/visible stehen
	## zusätzlich in der Szene; bleibt als Vertrag erhalten (idempotent).
	layer = 42
	visible = false


func _ready() -> void:
	## Panel-Stil + Deco-Doppelrahmen (bleiben Code, Editor-Szene hält Struktur).
	var style := StyleBoxFlat.new()
	style.bg_color = ArtDeco.CARD_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.9)
	style.set_border_width_all(2)
	style.set_content_margin_all(22)
	_panel.add_theme_stylebox_override("panel", style)
	ArtDeco.add_double_frame(_panel, 5.0)  ## Messing-Doppellinie (Deco-Rahmen)

	for button in _buttons:
		ArtDeco.style_button(button, 15)
	%ControlsButton.pressed.connect(func(): controls_requested.emit())
	_fullscreen_button.pressed.connect(_toggle_fullscreen)
	%BotButton.pressed.connect(func(): bot_toggled.emit())  ## M6: Simulations-Bot
	%ToStartButton.pressed.connect(func(): _close(); to_start_requested.emit())
	%QuitButton.pressed.connect(func(): quit_requested.emit())
	%BackButton.pressed.connect(_close)
	_refresh_fullscreen_label()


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
