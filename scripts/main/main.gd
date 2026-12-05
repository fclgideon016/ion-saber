extends Node2D

enum State { WAVE, SHOP, GAME_OVER, VICTORY }

const MAX_WAVES := 15
const WAVE_DURATION := 25.0
const ENEMY_SCENE := preload("res://scenes/enemies/enemy.tscn")

const ARTIFACT_WAVES: Array[int] = [4, 8, 12]

const WAVE_MODIFIERS: Array[Dictionary] = [
	{"name": "SCHWARM", "desc": "Doppelter Spawn-Strom, 30 % weniger Credits", "spawn": 0.55, "credits": 0.7, "hp": 1.0, "speed": 1.0},
	{"name": "ELITE-EXPEDITION", "desc": "Weniger Gegner, +50 % Gegner-HP", "spawn": 1.7, "credits": 1.0, "hp": 1.5, "speed": 1.0},
	{"name": "TURBULENZEN", "desc": "Gegner 25 % schneller", "spawn": 1.0, "credits": 1.0, "hp": 1.0, "speed": 1.25},
	{"name": "GLÜCKSKASSE", "desc": "50 % mehr Credits, +15 % Gegner-HP", "spawn": 1.0, "credits": 1.5, "hp": 1.15, "speed": 1.0},
]

const WAVE_ENEMY_POOLS: Dictionary = {
	1: ["drone"],
	2: ["drone", "drone", "shooter"],
	3: ["drone", "shooter", "shooter", "cruiser"],
	4: ["drone", "drone", "shooter", "cruiser"],
	5: ["drone", "shooter", "shooter", "cruiser"],
	6: ["drone", "drone", "shooter", "shooter", "cruiser"],
	7: ["drone", "shooter", "shooter", "cruiser", "cruiser"],
	8: ["drone", "drone", "shooter", "shooter", "cruiser", "cruiser"],
	9: ["drone", "shooter", "shooter", "cruiser", "cruiser", "cruiser"],
	10: ["drone", "drone", "shooter", "shooter", "cruiser", "cruiser", "cruiser"],
	11: ["drone", "shooter", "shooter", "cruiser", "cruiser", "cruiser"],
	12: ["drone", "drone", "shooter", "shooter", "cruiser", "cruiser"],
	13: ["drone", "shooter", "shooter", "cruiser", "cruiser", "cruiser"],
	14: ["drone", "drone", "shooter", "shooter", "cruiser", "cruiser", "cruiser"],
	15: ["drone", "drone", "shooter", "shooter", "cruiser"],
}

var state: State = State.WAVE
var wave := 1
var wave_time_left := 0.0
var spawn_interval := 1.0
var spawn_timer := 0.0
var kills := 0
var run_time := 0.0
var credit_factor := 1.0
var wave_modifier: Dictionary = {}
var boss: Enemy = null
var _special_wave := false
var _wave_kills := 0
var _wave_income := 0
var _wave_damage_taken := 0.0
var _wave_spawns: Dictionary = {}
var _wave_elites := 0
var _wave_snapshots: Array = []
var artifact_picker: ArtifactPicker
var _wave_banner: Label
var _wave_mod_label: Label
var _wave_banner_box: VBoxContainer

const ARENA := Rect2(160, 0, 960, 720)

@onready var shop: Shop = $Shop
@onready var player: Player = $Player

var pause_overlay: PauseOverlay
var autopilot: AutoPilot
var _fps_min := 99999.0
var _fps_sum := 0.0
var _fps_count := 0


func _enter_tree() -> void:
	RunState.reset_run()
	var starter := ItemsDB.roll_random(1)
	if starter:
		RunState.add_item(starter)
	if AutoPilot.is_active():
		AutoPilot.advance_policy()


func _ready() -> void:
	randomize()
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_died.connect(_on_player_died)
	Events.player_damaged.connect(_on_player_damaged)
	shop.continue_pressed.connect(_on_shop_continue)
	artifact_picker = ArtifactPicker.new()
	artifact_picker.visible = false
	artifact_picker.artifact_chosen.connect(_on_artifact_chosen)
	add_child(artifact_picker)
	pause_overlay = PauseOverlay.new()
	add_child(pause_overlay)
	autopilot = AutoPilot.new()
	autopilot.setup(shop, artifact_picker)
	add_child(autopilot)
	_build_wave_banner()
	_start_wave(1)


func _process(delta: float) -> void:
	if state != State.WAVE:
		return
	run_time += delta
	var fps := Engine.get_frames_per_second()
	if fps > 1.0:
		_fps_min = minf(_fps_min, fps)
		_fps_sum += fps
		_fps_count += 1
	RunState.crit_buff_time = maxf(0.0, RunState.crit_buff_time - delta)
	if wave < MAX_WAVES:
		wave_time_left -= delta
		Events.wave_time_changed.emit(wave_time_left)
		if wave_time_left <= 0.0:
			_end_wave()
			return
	elif not is_instance_valid(boss) or boss._dead:
		_victory()
		return
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		_spawn_enemy()


func _start_wave(index: int) -> void:
	wave = index
	state = State.WAVE
	wave_time_left = WAVE_DURATION + RunState.get_effect_total(&"wave_time_up")
	wave_modifier = {}
	credit_factor = 1.0
	_special_wave = ARTIFACT_WAVES.has(index)
	if _special_wave:
		wave_modifier = WAVE_MODIFIERS.pick_random()
		credit_factor = float(wave_modifier.get("credits", 1.0))
	spawn_interval = maxf(0.35, 1.1 - 0.1 * float(index)) * float(wave_modifier.get("spawn", 1.0))
	if _special_wave:
		spawn_interval *= 0.85
	spawn_timer = 0.5
	boss = null
	_wave_kills = 0
	_wave_income = 0
	_wave_damage_taken = 0.0
	_wave_spawns = {}
	_wave_elites = 0
	_fps_min = 99999.0
	_fps_sum = 0.0
	_fps_count = 0
	shop.visible = false
	pause_overlay.combat_active = true
	for projectile in get_tree().get_nodes_in_group("projectiles"):
		projectile.queue_free()
	var start_invuln := RunState.get_effect_total(&"wave_start_invuln")
	if start_invuln > 0.0:
		player.set_invuln(start_invuln)
	_show_wave_banner(index)
	if index == MAX_WAVES:
		Events.wave_time_changed.emit(-1.0)
		_spawn_boss()
	Events.wave_started.emit(wave)


func _build_wave_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	_wave_banner_box = VBoxContainer.new()
	_wave_banner_box.add_theme_constant_override("separation", 8)
	center.add_child(_wave_banner_box)
	_wave_banner = Label.new()
	_wave_banner.text = ""
	_wave_banner.add_theme_font_size_override("font_size", 56)
	_wave_banner.add_theme_color_override("font_color", Color(0.37, 0.84, 1.0))
	_wave_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_wave_banner.add_theme_constant_override("outline_size", 8)
	_wave_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_box.add_child(_wave_banner)
	_wave_mod_label = Label.new()
	_wave_mod_label.text = ""
	_wave_mod_label.add_theme_font_size_override("font_size", 20)
	_wave_mod_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_wave_mod_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_wave_mod_label.add_theme_constant_override("outline_size", 6)
	_wave_mod_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_box.add_child(_wave_mod_label)
	_wave_banner_box.visible = false


func _show_wave_banner(index: int) -> void:
	_wave_banner.text = "WELLE %d" % index
	_wave_mod_label.text = ""
	if index == MAX_WAVES:
		_wave_banner.text = "BOSS-WELLE"
		_wave_mod_label.text = "Besiege den Overlord!"
	elif _special_wave:
		_wave_banner.text = "ARTIFAKT-WELLE"
		_wave_mod_label.text = "%s — %s\nAm Ende winkt ein Artefakt!" % [wave_modifier.get("name"), wave_modifier.get("desc")]
	elif not wave_modifier.is_empty():
		_wave_mod_label.text = "%s — %s" % [wave_modifier.get("name"), wave_modifier.get("desc")]
	_wave_banner_box.visible = true
	_wave_banner.modulate = Color(1, 1, 1, 1)
	_wave_mod_label.modulate = Color(1, 1, 1, 1)
	var tween := create_tween()
	tween.tween_interval(1.1)
	tween.tween_property(_wave_banner, "modulate:a", 0.0, 0.7)
	tween.parallel().tween_property(_wave_mod_label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(func(): _wave_banner_box.visible = false)


func _end_wave() -> void:
	state = State.SHOP
	pause_overlay.combat_active = false
	if get_tree().paused:
		get_tree().paused = false
	_record_wave_snapshot(false)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	Events.wave_ended.emit(wave)
	get_tree().paused = true
	player.heal_full()
	if _special_wave:
		artifact_picker.open(wave)
	else:
		shop.open(wave)


func _on_artifact_chosen(artifact: ArtifactData) -> void:
	RunState.add_artifact(artifact)
	shop.open(wave)


func _victory() -> void:
	_record_wave_snapshot(false)
	_show_end_screen(true)


func _spawn_boss() -> void:
	boss = _spawn_enemy(&"boss")


func _spawn_enemy(forced_id: StringName = &"") -> Enemy:
	var pool: Array = WAVE_ENEMY_POOLS.get(wave, ["drone"])
	if wave == MAX_WAVES:
		pool = ["drone", "shooter"]
	var id: String = String(forced_id) if forced_id != &"" else String(pool.pick_random())
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	var hp_scale := 1.0 + 0.2 * float(wave - 1)
	if not wave_modifier.is_empty():
		hp_scale *= float(wave_modifier.get("hp", 1.0))
	hp_scale *= 1.0 + RunState.get_effect_total(&"enemy_hp_up")
	var elite_chance := 0.3 if _special_wave else 0.12
	var is_elite := forced_id == &"" and wave >= 4 and randf() < elite_chance
	var speed_scale := float(wave_modifier.get("speed", 1.0)) * (1.0 + RunState.get_effect_total(&"enemy_speed_up"))
	enemy.setup(EnemiesDB.get_by_id(id), hp_scale, speed_scale, is_elite)
	add_child(enemy)
	enemy.global_position = Vector2(randf_range(ARENA.position.x + 48, ARENA.end.x - 48), -48)
	_wave_spawns[id] = int(_wave_spawns.get(id, 0)) + 1
	if is_elite:
		_wave_elites += 1
	return enemy


func _on_enemy_killed(position: Vector2, credits: int) -> void:
	kills += 1
	_wave_kills += 1
	var income := credits
	if wave > 4:
		income = maxi(1, roundi(float(income) / (1.0 + 0.30 * float(wave - 4))))
	income = maxi(1, roundi(float(income) * credit_factor * (1.0 + RunState.get_effect_total(&"credit_mult"))))
	_wave_income += income
	RunState.add_credits(income)
	var stacks := RunState.get_effect_total(&"explosion_on_kill")
	if stacks > 0.0:
		_explode(position, 90.0, 4.0 * stacks)


func _explode(center: Vector2, radius: float, damage: float) -> void:
	radius *= 1.0 + RunState.get_effect_total(&"explosion_radius")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Enemy and not enemy._dead:
			if enemy.global_position.distance_to(center) <= radius + enemy.data.size:
				enemy.take_damage(damage)


func _on_shop_continue() -> void:
	get_tree().paused = false
	_start_wave(wave + 1)


func _on_player_damaged(amount: float) -> void:
	if state == State.WAVE:
		_wave_damage_taken += amount


func _on_player_died() -> void:
	RunState.run_active = false
	_record_wave_snapshot(true)
	_show_end_screen(false)


func _show_end_screen(victory: bool) -> void:
	state = State.VICTORY if victory else State.GAME_OVER
	pause_overlay.combat_active = false
	if pause_overlay.visible:
		pause_overlay.visible = false
	get_tree().paused = true
	_write_playtest_log(victory)

	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "SIEG! Overlord besiegt." if victory else "GAME OVER"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var summary := Label.new()
	summary.text = "Spielzeit: %d:%02d   ·   Abschüsse: %d   ·   Credits: %d" % [int(run_time / 60.0), int(run_time) % 60, kills, RunState.credits]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(summary)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 48)
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(columns)

	var stats_text := "STATS\n"
	for stat in StatType.ALL:
		stats_text += "%s: %s\n" % [StatType.DISPLAY_NAMES.get(stat, "??"), _format_stat_value(stat)]
	var stats_label := Label.new()
	stats_label.text = stats_text
	stats_label.add_theme_font_size_override("font_size", 14)
	columns.add_child(stats_label)

	var item_counts: Dictionary = {}
	for item in RunState.owned_items:
		item_counts[item] = int(item_counts.get(item, 0)) + 1
	var items_text := "ITEMS\n"
	if item_counts.is_empty():
		items_text += "Keine"
	else:
		for item in item_counts:
			items_text += "%s ×%d\n" % [item.display_name, item_counts[item]]
	var items_label := Label.new()
	items_label.text = items_text
	items_label.add_theme_font_size_override("font_size", 14)
	columns.add_child(items_label)

	var artifacts_text := "ARTEFAKTE\n"
	if RunState.owned_artifacts.is_empty():
		artifacts_text += "Keine"
	else:
		for artifact in RunState.owned_artifacts:
			artifacts_text += "%s\n" % artifact.display_name
	var artifacts_label := Label.new()
	artifacts_label.text = artifacts_text
	artifacts_label.add_theme_font_size_override("font_size", 14)
	columns.add_child(artifacts_label)

	var restart := Button.new()
	restart.text = "Neuer Run"
	restart.pressed.connect(_restart)
	box.add_child(restart)

	if AutoPilot.is_active():
		var bot_timer := get_tree().create_timer(1.2, true, false, true)
		bot_timer.timeout.connect(func():
			if AutoPilot.is_active():
				get_tree().paused = false
				get_tree().reload_current_scene()
		)


func _record_wave_snapshot(died: bool) -> void:
	var stats := {}
	for stat in StatType.ALL:
		stats[String(StatType.Type.find_key(stat))] = snappedf(RunState.get_stat(stat), 0.1)
	var item_counts: Dictionary = {}
	for item in RunState.owned_items:
		var key := String(item.id)
		item_counts[key] = int(item_counts.get(key, 0)) + 1
	var weapons: Array = []
	for weapon in RunState.owned_weapons:
		weapons.append({"id": String(weapon.id), "tier": weapon.tier})
	_wave_snapshots.append({
		"wave": wave,
		"run_time": snappedf(run_time, 0.1),
		"special": _special_wave,
		"modifier": String(wave_modifier.get("name", "")),
		"enemy_hp_scale": snappedf(1.0 + 0.2 * float(wave - 1), 0.1),
		"kills": _wave_kills,
		"income": _wave_income,
		"damage_taken": snappedf(_wave_damage_taken, 0.1),
		"spawns": _wave_spawns.duplicate(),
		"elites": _wave_elites,
		"hull": snappedf(player.hull, 0.1),
		"shield": snappedf(player.shield, 0.1),
		"credits": RunState.credits,
		"stats": stats,
		"items": item_counts,
		"weapons": weapons,
		"died": died,
		"fps_min": roundi(_fps_min) if _fps_count > 0 else 0,
		"fps_avg": roundi(_fps_sum / maxf(_fps_count, 1.0)),
		"purchases": autopilot.drain_decisions(),
	})


func _write_playtest_log(victory: bool) -> void:
	var entry := {
		"time": Time.get_datetime_string_from_system(),
		"victory": victory,
		"wave_reached": wave,
		"run_time": snappedf(run_time, 0.1),
		"kills": kills,
		"credits": RunState.credits,
		"last_modifier": String(wave_modifier.get("name", "")),
		"stats": {},
		"items": [],
		"artifacts": [],
		"weapons": [],
		"waves": _wave_snapshots,
		"bot": AutoPilot.is_active(),
		"policy": AutoPilot.policy_name(),
		"filler": AutoPilot.filler_active(),
		"time_scale": Engine.time_scale,
	}
	for stat in StatType.ALL:
		entry["stats"][String(StatType.Type.find_key(stat))] = snappedf(RunState.get_stat(stat), 0.1)
	var item_counts: Dictionary = {}
	for item in RunState.owned_items:
		var key := String(item.id)
		item_counts[key] = int(item_counts.get(key, 0)) + 1
	for id in item_counts:
		entry["items"].append({"id": id, "count": item_counts[id]})
	for artifact in RunState.owned_artifacts:
		entry["artifacts"].append(String(artifact.id))
	for weapon in RunState.owned_weapons:
		entry["weapons"].append({
			"id": String(weapon.id),
			"tier": weapon.tier,
			"damage": snappedf(weapon.base_damage, 0.1),
			"cooldown": snappedf(weapon.cooldown, 0.01),
			"projectiles": weapon.projectile_count,
			"pierce": weapon.pierce,
		})
	var path := "user://playtest_log.jsonl"
	var existing := ""
	var reader := FileAccess.open(path, FileAccess.READ)
	if reader:
		existing = reader.get_as_text()
		reader.close()
	var writer := FileAccess.open(path, FileAccess.WRITE)
	if writer:
		writer.store_string(existing + JSON.stringify(entry) + "\n")
		writer.close()


func _format_stat_value(stat: int) -> String:
	if StatType.IS_PERCENT.get(stat, false):
		return "%d %%" % roundi(RunState.get_stat(stat))
	match stat:
		StatType.Type.HULL_REGEN, StatType.Type.SHIELD_REGEN:
			return "%.1f/s" % RunState.get_stat(stat)
		_:
			return "%d" % roundi(RunState.get_stat(stat))


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.0, 0.0, 0.0))
	draw_rect(ARENA, Color(0.03, 0.04, 0.07))
	draw_rect(ARENA, Color(0.25, 0.35, 0.5), false, 2.0)
