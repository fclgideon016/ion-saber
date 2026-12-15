@tool
class_name DecoDivider
extends Control
## Editor-Umbau (MR7): Ornament-Trenner als echter Szene-Knoten — im Editor
## platzier- und konfigurierbar (@tool = Live-Vorschau im 2D-Editor).
## Die Zeichnung bleibt zentral in ArtDeco (Palette/Motive aus einer Hand).

@export var length := 200.0:
	set(value):
		length = value
		_apply_size()
@export var horizontal := true:
	set(value):
		horizontal = value
		_apply_size()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_size()


func _apply_size() -> void:
	if horizontal:
		custom_minimum_size = Vector2(length, 10)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		custom_minimum_size = Vector2(10, length)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
	queue_redraw()


func _draw() -> void:
	ArtDeco._draw_divider(self, horizontal)
