class_name ChipPicker
extends CanvasLayer
## Chip-Picker (P2b1, Spec §2.4): 1 aus 3 Chips nach den Knoten 2/5/8/11/14 —
## gedrosselte Picks sind eine dokumentierte §8-Abweichung. Sind alle Waffen-
## Sockel voll, wird die dritte Karte zur Credits-Ausweichoption (fester Betrag,
## TODO(balancing) in main.CHIP_CREDITS_FALLBACK). Komplett code-erzeugt
## (Spec §1), setup()-los (nur statics) — show_picker() vor dem Anzeigen rufen.

signal chip_selected(chip_id: StringName)
signal credits_selected(amount: int)

## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION
const PANEL_BG := ArtDeco.PANEL_BG
const CARD_BG := ArtDeco.CARD_BG

var _title: Label
var _cards_box: HBoxContainer
var _cards: Array = []          ## Buttons mit Meta {"kind", "id"/"amount"}
var _credits_amount := 0
var _node_index := 0


func _ready() -> void:
	layer = 32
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
	_title.text = "CHIP-FUND"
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
	hint.text = "Chip wählen — er wird per Klick auf eine Waffen-Kachel eingesetzt (Rechtsklick bricht ab)."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", ArtDeco.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


## Öffnet den Picker: 3 Chip-Angebote; credits_amount > 0 ersetzt die dritte
## Karte durch die Credits-Ausweichoption (alle Sockel voll).
func show_picker(node_index: int, offers: Array, credits_amount: int) -> void:
	_node_index = node_index
	_credits_amount = credits_amount
	_clear_cards()
	_title.text = "CHIP-FUND — KNOTEN %d" % node_index
	for chip in offers:
		_make_card(
			chip.display_name,
			chip.description,
			{"kind": &"chip", "id": String(chip.id)}
		)
	if credits_amount > 0:
		_make_card(
			"+%d Credits" % credits_amount,
			"Alle Waffen-Sockel sind voll — nimm stattdessen Credits.",
			{"kind": &"credits", "amount": credits_amount}
		)
	visible = true


## Angebote für Bot/Diagnose: [{kind, id/amount}, ...]
func get_offers() -> Array:
	var metas: Array = []
	for card in _cards:
		metas.append(card.get_meta("offer"))
	return metas


## M6-Bot: freier Sockel → bevorzugter Chip der Policy, sonst Zufall aus dem
## Angebot; Credits-Karte nur bei vollen Sockeln (P2b3-Präferenzen je Policy).
func bot_choose(can_chip: bool, preferred: Array = []) -> bool:
	if not visible:
		return false
	var chip_ids: Array = []
	for meta in get_offers():
		if meta["kind"] == &"chip":
			chip_ids.append(String(meta["id"]))
	if can_chip and not chip_ids.is_empty():
		## Wie _on_card: Picker schließen, BEVOR das Signal feuert — sonst bleibt
		## er sichtbar, der Bot wählt im Watchdog-Takt erneut und socketiert nie.
		visible = false
		## Erst die Präferenz-Rangfolge der Strategie, sonst zufälliger Chip.
		for pref in preferred:
			if String(pref) in chip_ids:
				chip_selected.emit(StringName(pref))
				return true
		chip_selected.emit(StringName(chip_ids[randi() % chip_ids.size()]))
		return true
	for meta in get_offers():
		if meta["kind"] == &"credits":
			visible = false
			credits_selected.emit(int(meta["amount"]))
			return true
	return false


func _clear_cards() -> void:
	for card in _cards:
		card.queue_free()
	_cards = []


func _make_card(title_text: String, desc: String, meta: Dictionary) -> void:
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
	button.pressed.connect(_on_card.bind(meta))
	button.set_meta("offer", meta)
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


func _on_card(meta: Dictionary) -> void:
	visible = false
	if meta["kind"] == &"chip":
		chip_selected.emit(StringName(meta["id"]))
	else:
		credits_selected.emit(int(meta["amount"]))
