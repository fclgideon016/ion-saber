extends Control


func _ready() -> void:
	_build()


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.04, 0.06, 0.12)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "ION SABER"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.37, 0.84, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Sci-Fi-Roguelike-Shoot'em'up \u2014 Prototyp"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.7, 0.85))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 28)
	box.add_child(spacer)

	var start_button := Button.new()
	start_button.text = "Spiel starten"
	start_button.custom_minimum_size = Vector2(220, 44)
	start_button.pressed.connect(_on_start_pressed)
	box.add_child(start_button)

	var quit_button := Button.new()
	quit_button.text = "Beenden"
	quit_button.custom_minimum_size = Vector2(220, 44)
	quit_button.pressed.connect(func(): get_tree().quit())
	box.add_child(quit_button)

	var hint := Label.new()
	hint.text = "Steuerung: WASD oder Pfeiltasten \u2014 geschossen wird automatisch"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.45, 0.52, 0.65))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
