class_name Hud
extends CanvasLayer

const MAX_WAVES := 15
const ARENA_LEFT := 160.0

var _hull_bar: ProgressBar
var _shield_bar: ProgressBar
var _hp_label: Label
var _credits_label: Label
var _wave_label: Label
var _timer_label: Label
var _items_grid: GridContainer
var _weapons_box: VBoxContainer
var _stat_labels: Dictionary = {}
var _effects_box: VBoxContainer
var _tooltip_panel: PanelContainer
var _tooltip_label: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Events.credits_changed.connect(func(_credits):
		_refresh_credits()
		_refresh_stats())
	Events.player_hp_changed.connect(_on_player_hp)
	Events.wave_started.connect(_on_wave_started)
	Events.wave_time_changed.connect(_on_wave_time)
	Events.item_purchased.connect(_refresh_rows)
	Events.stats_changed.connect(_refresh_stats)

	var player: Node = get_tree().get_first_node_in_group("player")
	if player is Player:
		_on_player_hp(
			player.hull,
			RunState.get_stat(StatType.Type.HULL),
			player.shield,
			RunState.get_stat(StatType.Type.SHIELD)
		)
	_refresh_credits()
	_refresh_rows()
	_refresh_stats()


func _build() -> void:
	_build_left_panel()
	_build_right_panel()
	_build_tooltip()


func _build_left_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(0, 0)
	panel.size = Vector2(ARENA_LEFT, 720)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.13)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_hull_bar = ProgressBar.new()
	_hull_bar.position = Vector2(12, 14)
	_hull_bar.size = Vector2(136, 16)
	_hull_bar.custom_minimum_size = Vector2(0, 16)
	_hull_bar.show_percentage = false
	_hull_bar.modulate = Color(0.45, 1.0, 0.55)
	add_child(_hull_bar)

	_shield_bar = ProgressBar.new()
	_shield_bar.position = Vector2(12, 48)
	_shield_bar.size = Vector2(136, 12)
	_shield_bar.custom_minimum_size = Vector2(0, 12)
	_shield_bar.show_percentage = false
	_shield_bar.modulate = Color(0.35, 0.8, 1.0)
	add_child(_shield_bar)

	_hp_label = Label.new()
	_hp_label.position = Vector2(12, 76)
	_hp_label.add_theme_font_size_override("font_size", 12)
	add_child(_hp_label)

	var stats_title := Label.new()
	stats_title.text = "STATS"
	stats_title.position = Vector2(12, 120)
	stats_title.add_theme_font_size_override("font_size", 15)
	add_child(stats_title)

	var stats_box := VBoxContainer.new()
	stats_box.position = Vector2(12, 144)
	stats_box.add_theme_constant_override("separation", 4)
	add_child(stats_box)

	for stat in StatType.ALL:
		var row_label := Label.new()
		row_label.add_theme_font_size_override("font_size", 13)
		stats_box.add_child(row_label)
		_stat_labels[stat] = row_label

	var effects_title := Label.new()
	effects_title.text = "SPEZIAL"
	effects_title.position = Vector2(12, 376)
	effects_title.add_theme_font_size_override("font_size", 15)
	add_child(effects_title)

	_effects_box = VBoxContainer.new()
	_effects_box.position = Vector2(12, 398)
	_effects_box.add_theme_constant_override("separation", 3)
	add_child(_effects_box)


func _build_tooltip() -> void:
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.visible = false
	_tooltip_panel.z_index = 20
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.09, 0.96)
	style.border_color = Color(0.4, 0.85, 1.0, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	_tooltip_panel.add_theme_stylebox_override("panel", style)
	_tooltip_label = Label.new()
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("font_size", 12)
	_tooltip_panel.add_child(_tooltip_label)
	add_child(_tooltip_panel)


func _process(_delta: float) -> void:
	_poll_tooltip()
	_update_stat_texts()


func _poll_tooltip() -> void:
	var mouse := get_viewport().get_mouse_position()
	var source: Control = null
	for container: Control in [_items_grid, _weapons_box]:
		if container == null:
			continue
		for child in container.get_children():
			if child is Control and not child.is_queued_for_deletion() and child.has_meta("tooltip_text"):
				if (child as Control).get_global_rect().has_point(mouse):
					source = child
					break
		if source:
			break
	if source:
		_show_tooltip(String(source.get_meta("tooltip_text")), source)
	else:
		_hide_tooltip()


func _update_stat_texts() -> void:
	if _stat_labels.is_empty():
		return
	for stat in StatType.ALL:
		var label: Label = _stat_labels[stat]
		label.text = _format_stat(stat)


func _show_tooltip(text: String, source: Control) -> void:
	if not is_instance_valid(_tooltip_panel) or not is_instance_valid(_tooltip_label):
		return
	_tooltip_label.text = text
	_tooltip_panel.visible = true
	var panel_size := _tooltip_panel.get_combined_minimum_size()
	_tooltip_panel.size = panel_size
	var source_rect := source.get_global_rect()
	var y := clampf(source_rect.position.y, 8.0, maxf(8.0, 720.0 - panel_size.y - 8.0))
	var x := source_rect.position.x - panel_size.x - 10.0
	if x < 8.0:
		x = source_rect.end.x + 10.0
	_tooltip_panel.position = Vector2(x, y)


func _hide_tooltip() -> void:
	if is_instance_valid(_tooltip_panel):
		_tooltip_panel.visible = false


func _build_right_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(1120, 0)
	panel.size = Vector2(160, 720)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.13)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_credits_label = Label.new()
	_credits_label.position = Vector2(1128, 12)
	_credits_label.add_theme_font_size_override("font_size", 18)
	add_child(_credits_label)

	_wave_label = Label.new()
	_wave_label.position = Vector2(1128, 44)
	_wave_label.add_theme_font_size_override("font_size", 15)
	add_child(_wave_label)

	_timer_label = Label.new()
	_timer_label.position = Vector2(1128, 64)
	_timer_label.add_theme_font_size_override("font_size", 22)
	add_child(_timer_label)

	var items_title := Label.new()
	items_title.text = "ITEMS"
	items_title.position = Vector2(1128, 96)
	items_title.add_theme_font_size_override("font_size", 15)
	add_child(items_title)

	_items_grid = GridContainer.new()
	_items_grid.columns = 3
	_items_grid.position = Vector2(1128, 118)
	_items_grid.add_theme_constant_override("h_separation", 6)
	_items_grid.add_theme_constant_override("v_separation", 6)
	add_child(_items_grid)

	var weapons_title := Label.new()
	weapons_title.text = "WAFFEN"
	weapons_title.position = Vector2(1128, 556)
	weapons_title.add_theme_font_size_override("font_size", 15)
	add_child(weapons_title)

	_weapons_box = VBoxContainer.new()
	_weapons_box.position = Vector2(1128, 576)
	_weapons_box.add_theme_constant_override("separation", 5)
	add_child(_weapons_box)


func _on_player_hp(hull: float, max_hull: float, shield: float, max_shield: float) -> void:
	_hull_bar.max_value = maxf(max_hull, 1.0)
	_hull_bar.value = hull
	_shield_bar.max_value = maxf(max_shield, 1.0)
	_shield_bar.value = shield
	_shield_bar.visible = max_shield > 0.0
	_hp_label.text = "H\u00fclle %d/%d\nSchild %d/%d" % [ceili(hull), roundi(max_hull), ceili(shield), roundi(max_shield)]


func _on_wave_started(wave: int) -> void:
	_wave_label.text = "Welle %d/%d" % [wave, MAX_WAVES]


func _on_wave_time(time_left: float) -> void:
	if time_left < 0.0:
		_timer_label.text = "BOSS"
		return
	_timer_label.text = "%d s" % ceili(maxf(time_left, 0.0))


func _refresh_credits() -> void:
	_credits_label.text = "%d CR" % RunState.credits


func _refresh_stats() -> void:
	_update_stat_texts()
	_refresh_effects()


func _refresh_effects() -> void:
	for child in _effects_box.get_children():
		child.queue_free()
	for effect_id in RunState.effect_stacks:
		var total := float(RunState.effect_stacks[effect_id])
		if total <= 0.0:
			continue
		var line := _effect_line(effect_id, total)
		if line == "":
			continue
		var label := Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", StatType.SPECIAL_COLOR)
		_effects_box.add_child(label)


func _effect_line(id: StringName, total: float) -> String:
	match id:
		&"heal_on_kill":
			return "+%d Hülle/Abschuss" % int(total)
		&"explosion_on_kill":
			return "Explosionen bei Abschuss (×%d)" % int(total)
		&"shield_break_invuln":
			return "%.1fs unverwundbar bei Schildbruch" % total
		&"slow_on_hit":
			return "Treffer verlangsamen (×%d)" % int(total)
		&"rage_on_low_hull":
			return "+%d%% Schaden unter 50%% Hülle" % int(30.0 * total)
		&"crit_speed":
			return "+%d%% Tempo bei Krit" % int(10.0 * total)
		&"shield_damage":
			return "+%d%% Schaden bei intaktem Schild" % int(15.0 * total)
		&"bonus_pierce":
			return "+%d Durchschlag" % (int(total) + 1)
		&"bonus_projectiles":
			return "+%d Projektile" % int(total)
		&"double_shot":
			return "Zweitsalve für alle Waffen"
		&"no_hull_regen":
			return "Hüllenregen deaktiviert"
		&"enemy_speed_up":
			return "+%d%% Gegnertempo" % int(100.0 * total)
		&"credit_mult":
			return "+%d%% Credits" % int(100.0 * total)
		&"wave_time_up":
			return "+%d s Wellenzeit" % int(total)
		&"explosion_radius":
			return "+%d%% Explosionsradius" % int(100.0 * total)
		&"slow_power":
			return "Verlangsamung verstärkt (65 %)"
		&"wave_start_invuln":
			return "%.1fs Unverwundbarkeit bei Wellenstart" % total
		&"credits_damage":
			var steps_d := floorf(float(RunState.credits) / 20.0)
			return "+%d%% Schaden aus Credits (live)" % int(total * minf(steps_d, 8.0))
		&"credits_speed":
			var steps_s := floorf(float(RunState.credits) / 30.0)
			return "+%d%% Tempo aus Credits (live)" % int(total * minf(steps_s, 8.0))
	return ""


func _format_stat(stat: int) -> String:
	var stat_name: String = StatType.DISPLAY_NAMES.get(stat, "???")
	if stat == StatType.Type.CRIT_CHANCE or stat == StatType.Type.CRIT_DAMAGE:
		return "%s: %d%%" % [stat_name, roundi(RunState.get_stat(stat))]
	if StatType.IS_PERCENT.get(stat, false):
		return "%s: %+d%%" % [stat_name, roundi(RunState.get_stat(stat))]
	match stat:
		StatType.Type.HULL_REGEN, StatType.Type.SHIELD_REGEN:
			return "%s: %.1f/s" % [stat_name, RunState.get_stat(stat)]
		_:
			return "%s: %d" % [stat_name, roundi(RunState.get_stat(stat))]


func _refresh_rows() -> void:
	_refresh_items()
	_refresh_weapons()


func _refresh_items() -> void:
	_hide_tooltip()
	for child in _items_grid.get_children():
		child.queue_free()
	var counts: Dictionary = {}
	for item in RunState.owned_items:
		counts[item] = int(counts.get(item, 0)) + 1
	for item in counts:
		_items_grid.add_child(_make_item_tile(item, counts[item]))


func _make_item_tile(item: ItemData, count: int) -> Panel:
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2(40, 40)
	var lines: Array[String] = ["%s \u00d7%d" % [item.display_name, count]]
	for mod in item.modifiers:
		lines.append(StatType.format_modifier(mod))
	if item.effect_description != "":
		lines.append(item.effect_description)
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.set_meta("tooltip_text", "\n".join(lines))
	var color := _item_color(item)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.22)
	style.set_corner_radius_all(6)
	style.border_color = color
	style.set_border_width_all(1)
	tile.add_theme_stylebox_override("panel", style)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/items/%s.svg" % item.id)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 4
	icon.offset_top = 4
	icon.offset_right = -4
	icon.offset_bottom = -4
	tile.add_child(icon)

	var count_label := Label.new()
	count_label.text = str(count)
	count_label.add_theme_font_size_override("font_size", 11)
	count_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	count_label.add_theme_constant_override("outline_size", 4)
	count_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	count_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	count_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tile.add_child(count_label)
	return tile


func _item_color(item: ItemData) -> Color:
	if item.modifiers.is_empty():
		return StatType.SPECIAL_COLOR
	return StatType.COLORS.get(item.modifiers[0].stat, StatType.SPECIAL_COLOR)


func _refresh_weapons() -> void:
	_hide_tooltip()
	for child in _weapons_box.get_children():
		child.queue_free()
	for slot in RunState.WEAPON_SLOTS:
		var slot_text := ""
		var slot_color := Color(0.15, 0.17, 0.22)
		var slot_tooltip := "Leerer Slot"
		if slot < RunState.owned_weapons.size():
			var weapon: WeaponData = RunState.owned_weapons[slot]
			slot_text = str(weapon.tier)
			slot_color = weapon.color
			slot_tooltip = "%s (Tier %d)" % [weapon.display_name, weapon.tier]
		var swatch := _make_swatch(slot_color, slot_text, slot_tooltip)
		swatch.custom_minimum_size = Vector2(40, 40)
		_weapons_box.add_child(swatch)


func _make_swatch(color: Color, text: String, tooltip: String) -> PanelContainer:
	var swatch := PanelContainer.new()
	swatch.custom_minimum_size = Vector2(30, 30)
	swatch.mouse_filter = Control.MOUSE_FILTER_STOP
	swatch.set_meta("tooltip_text", tooltip)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	if text != "":
		style.border_color = Color(0.9, 0.95, 1.0)
		style.set_border_width_all(1)
	swatch.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	swatch.add_child(label)
	return swatch
