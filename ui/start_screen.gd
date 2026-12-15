class_name StartScreen
extends CanvasLayer
## Startbildschirm (Spec §3): eigener Art-Deco-Bildschirm zum Initiieren des
## Runs per Mausklick — Hauptmenü (Run starten / Steuerung / Beenden) und
## Waffenwahl 1 aus 7 mit pause-sicheren Tooltips. RunState.reset_run()
## übernimmt der Aufrufer (main) beim Run-Start.
##
## Editor-Umbau (MR7): Die statische Struktur liegt in
## res://scenes/ui/start_screen.tscn (im Editor anpassbar). Dieses Skript
## verdrahtet nur noch: Art-Déco-Styles (Laufzeit-Zeichnung), Signale und die
## datengetriebenen Waffen-Karten. setup() entfällt — _ready nutzt @onready.

signal run_started(weapon_id: StringName)

const START_SCENE := preload("res://scenes/ui/start_screen.tscn")

@onready var _menu_root: Control = %MenuRoot
@onready var _weapon_root: Control = %WeaponRoot
@onready var _weapon_grid: GridContainer = %WeaponGrid


## Editor-Umbau (MR7): statt .new() instanziert main die Szene — diese Fabrik
## hält die Konvention (setup() vor add_child() — hier gibt es kein setup()).
static func create() -> StartScreen:
	return START_SCENE.instantiate() as StartScreen


func _ready() -> void:
	## Art-Déco-Styling der Szenen-Buttons (Zeichnung bleibt Laufzeit-Code).
	for button: Button in [%StartButton, %ControlsButton, %QuitButton]:
		ArtDeco.style_button(button, 16)
	ArtDeco.style_button(%BackButton, 13)
	## Verdrahtung (gleiche Pfade wie vor dem Umbau).
	%StartButton.pressed.connect(_show_weapons)
	%ControlsButton.pressed.connect(func(): ControlsView.open(self))
	%QuitButton.pressed.connect(func(): get_tree().quit())
	%BackButton.pressed.connect(_show_menu)
	## Waffen-Karten: datengetrieben (WeaponsDB) — bleiben Code.
	for weapon in WeaponsDB.get_all():
		var weapon_id: StringName = weapon.id
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", ArtDeco.card_style())
		ArtDeco.add_double_frame(panel, 4.0)  ## Messing-Doppellinie (Deco-Rahmen)
		Tooltip.instance.attach(panel, weapon.display_name, Tooltip.weapon_lines(weapon, 1))
		var button := Button.new()
		button.text = "%s\nTier I · %d Schaden · %.2f/s" % [weapon.display_name, int(weapon.base_damage), weapon.shots_per_second]
		button.custom_minimum_size = Vector2(300, 60)
		ArtDeco.style_button(button, 14)
		button.pressed.connect(func(): run_started.emit(weapon_id))
		panel.add_child(button)
		_weapon_grid.add_child(panel)
	_weapon_root.visible = false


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
