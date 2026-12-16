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
## M5 (Nutzerbeschluss): Klick auf einen belegten Inventar-Slot — der Chip
## wird zur Auswahl gestellt (Chip-Modus im HUD) und in eine Waffe umgesockelt.
signal inventory_chip_clicked(index: int)

const GAME_MENU_SCENE := preload("res://scenes/ui/game_menu.tscn")


## Statische Fabrik (Konvention Phase B): instanziert die .tscn-Szene.
static func create() -> GameMenu:
	return GAME_MENU_SCENE.instantiate() as GameMenu


@onready var _fullscreen_button: Button = %FullscreenButton
@onready var _inventory_box: HBoxContainer = %InventoryBox
@onready var _inventory_hint: Label = %InventoryHint


func setup() -> void:
	## setup() vor add_child() — strikt (Spec §5). Layer/visible stehen
	## zusätzlich in der Szene; bleibt als Vertrag erhalten (idempotent).
	layer = 42
	visible = false


func _ready() -> void:
	## Panel-Stil + Deco-Doppelrahmen zeichnet DecoPanel (ui/deco_panel.gd,
	## @tool) direkt im Editor und zur Laufzeit; die Zierrahmen der Buttons
	## zeichnet DecoButton — hier nur noch Verdrahtung.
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


## M5: Inventar-Slots (6) neu zeichnen — belegt = Chip-Icon (klickbar, Tooltip),
## leer = Raute. Rebuild statt Update, damit Tooltips nicht mehrfach haengen.
func refresh_inventory(ids: Array) -> void:
	if _inventory_box == null:
		return
	for c in _inventory_box.get_children():
		_inventory_box.remove_child(c)
		c.queue_free()
	for i in RunState.CHIP_INVENTORY_MAX:
		var slot := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.09, 0.12, 0.09)
		style.border_color = Color(ArtDeco.BRASS.r, ArtDeco.BRASS.g, ArtDeco.BRASS.b, 0.4)
		style.set_border_width_all(1)
		style.set_content_margin_all(6)
		slot.add_theme_stylebox_override("panel", style)
		slot.custom_minimum_size = Vector2(44, 44)
		_inventory_box.add_child(slot)
		var icon := TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if i < ids.size():
			var chip_id: StringName = ids[i]
			icon.texture = ArtDeco.CHIP_ICONS.get(chip_id)
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			var index := i
			slot.gui_input.connect(func(event: InputEvent):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					inventory_chip_clicked.emit(index))
			var chip: ChipData = ChipsDB.get_by_id(chip_id)
			if chip != null and Tooltip.instance != null:
				var title: String = chip.display_name
				var info_text: String = chip.mechanic_text
				Tooltip.instance.attach_provider(slot, func():
					return {"title": title, "lines": [
						{"text": info_text, "color": ArtDeco.PARCHMENT},
						{"text": "Klick: Chip in eine Waffe einsetzen (freier Sockel nötig)", "color": ArtDeco.MUTED},
					]})
		else:
			icon.texture = ArtDeco.SOCKET_TEXTURE
			icon.custom_minimum_size = Vector2(28, 28)
			icon.modulate = Color(1, 1, 1, 0.4)
		slot.add_child(icon)


## M5: Hinweis-Zeile unter dem Inventar (Feedback beim Umsockeln — das
## Chip-Banner des HUD liegt unter dem Menue und waere hier unsichtbar).
func set_inventory_hint(msg: String, color: Color) -> void:
	if _inventory_hint != null:
		_inventory_hint.text = msg
		_inventory_hint.add_theme_color_override("font_color", color)
