class_name ArtifactPicker
extends CanvasLayer
## Artefakt-Picker (P2c, Spec §2.4): 1 aus 3 nach den Knoten 5 und 11
## (Nutzerbeschluss), verkettet NACH dem Chip-Picker derselben Knoten —
## dokumentierte §8-Abweichung (ursprünglich 5 + 9, kollidierte mit der Werft).
## Keine Credits-Ausweichoption: Artefakte sind einmalige Build-Entscheidungen.
## Komplett code-erzeugt (Spec §1), setup()-los — show_picker() vorher rufen.

signal artifact_selected(artifact_id: StringName)

## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION
const PANEL_BG := ArtDeco.PANEL_BG
const CARD_BG := ArtDeco.CARD_BG

var _title: Label
var _cards_box: HBoxContainer
var _cards: Array = []          ## Buttons mit Meta {"id"}
var _node_index := 0


func _ready() -> void:
	layer = 33
	visible = false
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.03, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	_title = Label.new()
	_title.text = "ARTEFAKT-FUND"
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", BRASS)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	box.add_child(ArtDeco.deco_divider(200.0))  ## Ornament-Trenner unter dem Titel

	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 14)
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_cards_box)

	var hint := Label.new()
	hint.text = "Artefakt wählen — es gilt für den gesamten Run (Trade-offs inklusive)."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", ArtDeco.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


## Öffnet den Picker mit bis zu 3 noch nicht besessenen Artefakten.
func show_picker(node_index: int, offers: Array) -> void:
	_node_index = node_index
	_clear_cards()
	_title.text = "ARTEFAKT-FUND — KNOTEN %d" % node_index
	for artifact in offers:
		_make_card(artifact.display_name, artifact.description, String(artifact.id))
	visible = true


## Angebote für Bot/Diagnose: [StringName, ...]
func get_offer_ids() -> Array:
	var ids: Array = []
	for card in _cards:
		ids.append(StringName(card.get_meta("id")))
	return ids


## M6-Bot: bevorzugtes Artefakt der Strategie, sonst Zufall aus dem Angebot.
func bot_choose(preferred: Array = []) -> bool:
	if not visible:
		return false
	var ids := get_offer_ids()
	if ids.is_empty():
		return false
	## Wie _on_card (manueller Klick): Picker schließen, BEVOR das Signal
	## feuert — sonst bleibt er sichtbar und der Bot wählt im Watchdog-Takt
	## erneut statt den Run fortzusetzen.
	visible = false
	for pref in preferred:
		if String(pref) in ids:
			artifact_selected.emit(StringName(pref))
			return true
	artifact_selected.emit(ids[randi() % ids.size()])
	return true


func _clear_cards() -> void:
	for card in _cards:
		card.queue_free()
	_cards = []


func _make_card(title_text: String, desc: String, id: String) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(260, 168)
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.7)
	style.set_border_width_all(2)
	style.set_content_margin_all(12)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.border_color = ION
	button.add_theme_stylebox_override("hover", hover)
	ArtDeco.add_double_frame(button, 4.0)  ## Deco-Rahmen wie Werft-Karten
	button.pressed.connect(_on_card.bind(id))
	button.set_meta("id", id)
	_cards.append(button)

	var tile_box := VBoxContainer.new()
	tile_box.add_theme_constant_override("separation", 8)
	tile_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile_box.offset_left = 12
	tile_box.offset_top = 12
	tile_box.offset_right = -12
	tile_box.offset_bottom = -12
	button.add_child(tile_box)

	var name_label := Label.new()
	name_label.text = title_text
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", ION)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile_box.add_child(name_label)

	var desc_label := Label.new()
	desc_label.text = desc
	desc_label.add_theme_font_size_override("font_size", 12)
	desc_label.add_theme_color_override("font_color", ArtDeco.PARCHMENT)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile_box.add_child(desc_label)

	_cards_box.add_child(button)


func _on_card(id: String) -> void:
	visible = false
	artifact_selected.emit(StringName(id))
