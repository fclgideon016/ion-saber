class_name ControlsView
extends CanvasLayer
## Steuerungs- und Tastenbelegungs-Ansicht (Spec §3): per Mausklick vom
## Startbildschirm und aus dem Spielmenü aufrufbar. Erklärt die reine
## Mausbedienung (Klicken, Hover, Drag-and-Drop) sowie die optionalen
## Tastatur-Shortcuts. Kein Spielzug erfordert die Tastatur.
## Editor-Umbau (M6a): Die Knotenstruktur lebt in scenes/ui/controls_view.tscn
## (DecoPanel/DecoButton = Zierrahmen im Editor sichtbar/konfigurierbar);
## dieses Skript hält nur noch Öffnen/Schließen + Verdrahtung.

## Bewusst load() statt preload — der Skript-Szenen-Kreislauf (Skript lädt die
## Szene, die dieses Skript attacht) wäre mit preload ein Zirkel-Referenz-Risiko.
const SCENE_PATH := "res://scenes/ui/controls_view.tscn"

@onready var _close_button: Button = %CloseButton


static func open(parent: Node) -> void:
	## Legt die Ansicht als Kind-CanvasLayer (Layer 45) über den Aufrufer.
	var view: ControlsView = load(SCENE_PATH).instantiate()
	view.layer = 45
	parent.add_child(view)


func _ready() -> void:
	# Klick auf den Hintergrund schließt die Ansicht.
	%Dim.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			queue_free())
	_close_button.pressed.connect(queue_free)
