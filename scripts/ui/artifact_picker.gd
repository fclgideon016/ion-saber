class_name ArtifactPicker
extends CanvasLayer

signal artifact_chosen(artifact: ArtifactData)

const CARD_COLOR := Color(1.0, 0.36, 0.62)

var _cards: Array = []


func open(wave: int) -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	_build(wave)


func _build(wave: int) -> void:
	for child in get_children():
		child.queue_free()
	_cards.clear()

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var title := Label.new()
	title.text = "ARTIFAKT-WELLE %d überlebt!" % wave
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", CARD_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Wähle eines von 3 Artefakten:"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)

	var owned_ids: Array = []
	for owned in RunState.owned_artifacts:
		owned_ids.append(owned.id)
	for artifact in ArtifactsDB.roll_offers(3, owned_ids):
		row.add_child(_make_card(artifact))


func _make_card(artifact: ArtifactData) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(240, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.12)
	style.border_color = CARD_COLOR
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	var name_label := Label.new()
	name_label.text = artifact.display_name
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", CARD_COLOR)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)

	var desc_label := Label.new()
	desc_label.text = artifact.description
	desc_label.add_theme_font_size_override("font_size", 13)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(212, 0)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(desc_label)

	var button := Button.new()
	button.text = "Nehmen"
	button.pressed.connect(func(): _choose(artifact))
	box.add_child(button)
	_cards.append({"button": button, "artifact": artifact})
	return card


func get_offer_ids() -> Array:
	var ids: Array = []
	for entry in _cards:
		ids.append((entry["artifact"] as ArtifactData).id)
	return ids


func bot_choose(preferred: Array) -> StringName:
	if _cards.is_empty():
		return &""
	var candidates: Array = []
	for entry in _cards:
		if preferred.has((entry["artifact"] as ArtifactData).id):
			candidates.append(entry)
	if candidates.is_empty():
		candidates = _cards
	var picked: Dictionary = candidates.pick_random()
	(picked["button"] as Button).pressed.emit()
	return (picked["artifact"] as ArtifactData).id


func _choose(artifact: ArtifactData) -> void:
	visible = false
	artifact_chosen.emit(artifact)
