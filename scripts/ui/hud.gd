class_name Hud
extends CanvasLayer

const MAX_WAVES := 3

var _hull_bar: ProgressBar
var _shield_bar: ProgressBar
var _hp_label: Label
var _gold_label: Label
var _wave_label: Label
var _timer_label: Label
var _items_box: HBoxContainer
var _weapons_box: HBoxContainer


func _ready() -> void:
	layer = 10
	_build()
	Events.gold_changed.connect(func(_gold): _refresh_gold())
	Events.player_hp_changed.connect(_on_player_hp)
	Events.wave_started.connect(_on_wave_started)
	Events.wave_time_changed.connect(_on_wave_time)
	Events.item_purchased.connect(_refresh_rows)

	var player: Node = get_tree().get_first_node_in_group("player")
	if player is Player:
		_on_player_hp(
			player.hull,
			RunState.get_stat(StatType.Type.HULL),
			player.shield,
			RunState.get_stat(StatType.Type.SHIELD)
		)
	_refresh_gold()
	_refresh_rows()


func _build() -> void:
	_hull_bar = ProgressBar.new()
	_hull_bar.position = Vector2(16, 16)
	_hull_bar.size = Vector2(220, 18)
	_hull_bar.show_percentage = false
	_hull_bar.modulate = Color(0.45, 1.0, 0.55)
	add_child(_hull_bar)

	_shield_bar = ProgressBar.new()
	_shield_bar.position = Vector2(16, 38)
	_shield_bar.size = Vector2(220, 10)
	_shield_bar.show_percentage = false
	_shield_bar.modulate = Color(0.35, 0.8, 1.0)
	add_child(_shield_bar)

	_hp_label = Label.new()
	_hp_label.position = Vector2(16, 52)
	_hp_label.add_theme_font_size_override("font_size", 11)
	add_child(_hp_label)

	_wave_label = Label.new()
	_wave_label.position = Vector2(310, 14)
	_wave_label.add_theme_font_size_override("font_size", 18)
	add_child(_wave_label)

	_timer_label = Label.new()
	_timer_label.position = Vector2(322, 40)
	_timer_label.add_theme_font_size_override("font_size", 14)
	add_child(_timer_label)

	_gold_label = Label.new()
	_gold_label.position = Vector2(600, 14)
	_gold_label.add_theme_font_size_override("font_size", 16)
	add_child(_gold_label)

	_items_box = HBoxContainer.new()
	_items_box.position = Vector2(16, 672)
	_items_box.add_theme_constant_override("separation", 6)
	add_child(_items_box)

	_weapons_box = HBoxContainer.new()
	_weapons_box.position = Vector2(560, 666)
	_weapons_box.add_theme_constant_override("separation", 6)
	add_child(_weapons_box)


func _on_player_hp(hull: float, max_hull: float, shield: float, max_shield: float) -> void:
	_hull_bar.max_value = maxf(max_hull, 1.0)
	_hull_bar.value = hull
	_shield_bar.max_value = maxf(max_shield, 1.0)
	_shield_bar.value = shield
	_shield_bar.visible = max_shield > 0.0
	_hp_label.text = "Hülle %d/%d  |  Schild %d/%d" % [ceili(hull), roundi(max_hull), ceili(shield), roundi(max_shield)]


func _on_wave_started(wave: int) -> void:
	_wave_label.text = "Welle %d/%d" % [wave, MAX_WAVES]


func _on_wave_time(time_left: float) -> void:
	_timer_label.text = "%.1f s" % maxf(time_left, 0.0)


func _refresh_gold() -> void:
	_gold_label.text = "%d G" % RunState.gold


func _refresh_rows() -> void:
	_refresh_items()
	_refresh_weapons()


func _refresh_items() -> void:
	for child in _items_box.get_children():
		child.queue_free()
	var counts: Dictionary = {}
	for item in RunState.owned_items:
		counts[item] = int(counts.get(item, 0)) + 1
	for item in counts:
		var swatch := PanelContainer.new()
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.tooltip_text = item.display_name
		var style := StyleBoxFlat.new()
		style.bg_color = item.icon_color
		style.set_corner_radius_all(5)
		swatch.add_theme_stylebox_override("panel", style)
		var count_label := Label.new()
		count_label.text = str(counts[item])
		swatch.add_child(count_label)
		_items_box.add_child(swatch)


func _refresh_weapons() -> void:
	for child in _weapons_box.get_children():
		child.queue_free()
	for slot in RunState.WEAPON_SLOTS:
		var slot_panel := PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(30, 30)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(5)
		if slot < RunState.owned_weapons.size():
			var weapon: WeaponData = RunState.owned_weapons[slot]
			style.bg_color = weapon.color
			style.border_color = Color(0.9, 0.95, 1.0)
			style.set_border_width_all(1)
			slot_panel.tooltip_text = "%s (Tier %d)" % [weapon.display_name, weapon.tier]
			slot_panel.add_theme_stylebox_override("panel", style)
			var tier_label := Label.new()
			tier_label.text = str(weapon.tier)
			tier_label.add_theme_font_size_override("font_size", 13)
			slot_panel.add_child(tier_label)
		else:
			style.bg_color = Color(0.15, 0.17, 0.22)
			slot_panel.add_theme_stylebox_override("panel", style)
		_weapons_box.add_child(slot_panel)
