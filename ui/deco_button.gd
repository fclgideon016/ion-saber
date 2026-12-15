@tool
class_name DecoButton
extends Button
## Editor-Umbau (MR7): Art-Déco-Button als echter Szene-Knoten — die gestufte
## Doppelkontur (ArtDeco._draw_button_frame) ist dank @tool bereits im
## Godot-Editor sichtbar, nicht erst zur Laufzeit. Das Zeichnen bleibt
## zentral in ArtDeco (Palette/Motive aus einer Hand); die Meta-Guard in
## style_button() macht Doppel-Aufrufe zur Laufzeit harmlos.

@export var font_size := 15:
	set(value):
		font_size = value
		_apply_style()


func _ready() -> void:
	_apply_style()


func _apply_style() -> void:
	if not is_inside_tree():
		return
	ArtDeco.style_button(self, font_size)
