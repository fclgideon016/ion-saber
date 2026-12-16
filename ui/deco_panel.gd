@tool
class_name DecoPanel
extends PanelContainer
## Editor-Umbau (MR7): Art-Déco-Panel als echter Szene-Knoten — StyleBox und
## Deco-Doppelrahmen sind dank @tool bereits im Godot-Editor sichtbar. Das
## Zeichnen bleibt zentral in ArtDeco (Meta-Guard macht Doppel-Aufrufe
## harmlos). Hinweis: frame_inset wird beim attach gebunden — Änderungen im
## Inspector greifen nach dem Neuladen der Szene.

@export var bg_color: Color = ArtDeco.CARD_BG:
	set(value):
		bg_color = value
		_apply_style()
@export var frame_inset := 5.0:
	set(value):
		frame_inset = value
		_apply_style()
@export var content_margin := 22.0:
	set(value):
		content_margin = value
		_apply_style()
@export var border_width := 2:
	set(value):
		border_width = value
		_apply_style()


func _ready() -> void:
	_apply_style()


func _apply_style() -> void:
	if not is_inside_tree():
		return
	var style := ArtDeco.panel_style(
		bg_color,
		Color(ArtDeco.BRASS.r, ArtDeco.BRASS.g, ArtDeco.BRASS.b, 0.9),
		border_width
	)
	style.set_content_margin_all(content_margin)
	add_theme_stylebox_override("panel", style)
	ArtDeco.add_double_frame(self, frame_inset)
