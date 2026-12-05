extends Node2D

enum State { WAVE, SHOP, GAME_OVER, VICTORY }

const MAX_WAVES := 10
const WAVE_DURATION := 25.0
const ENEMY_SCENE := preload("res://scenes/enemies/enemy.tscn")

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
}

var state: State = State.WAVE
var wave := 1
var wave_time_left := 0.0
var spawn_interval := 1.0
var spawn_timer := 0.0
var kills := 0

const ARENA := Rect2(160, 0, 960, 720)

@onready var shop: Shop = $Shop
@onready var player: Player = $Player

var pause_overlay: PauseOverlay


func _enter_tree() -> void:
	RunState.reset_run()


func _ready() -> void:
	randomize()
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_died.connect(_on_player_died)
	shop.continue_pressed.connect(_on_shop_continue)
	pause_overlay = PauseOverlay.new()
	add_child(pause_overlay)
	_start_wave(1)


func _process(delta: float) -> void:
	if state != State.WAVE:
		return
	wave_time_left -= delta
	Events.wave_time_changed.emit(wave_time_left)
	if wave_time_left <= 0.0:
		_end_wave()
		return
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		_spawn_enemy()


func _start_wave(index: int) -> void:
	wave = index
	state = State.WAVE
	wave_time_left = WAVE_DURATION
	spawn_interval = maxf(0.35, 1.1 - 0.1 * float(index))
	spawn_timer = 0.5
	shop.visible = false
	pause_overlay.combat_active = true
	Events.wave_started.emit(wave)


func _end_wave() -> void:
	state = State.SHOP
	pause_overlay.combat_active = false
	if get_tree().paused:
		get_tree().paused = false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	Events.wave_ended.emit(wave)
	if wave >= MAX_WAVES:
		_show_end_screen(true)
		return
	get_tree().paused = true
	player.heal_full()
	var interest := int(floor(float(RunState.credits) * RunState.INTEREST_RATE))
	if interest > 0:
		RunState.add_credits(interest)
	shop.open(wave)


func _spawn_enemy() -> void:
	var pool: Array = WAVE_ENEMY_POOLS.get(wave, ["drone"])
	var enemy := ENEMY_SCENE.instantiate()
	add_child(enemy)
	enemy.global_position = Vector2(randf_range(ARENA.position.x + 48, ARENA.end.x - 48), -48)
	enemy.setup(EnemiesDB.get_by_id(StringName(pool.pick_random())), 1.0 + 0.15 * float(wave - 1))


func _on_enemy_killed(position: Vector2, credits: int) -> void:
	kills += 1
	RunState.add_credits(credits)
	var stacks := RunState.get_effect_total(&"explosion_on_kill")
	if stacks > 0.0:
		_explode(position, 90.0, 4.0 * stacks)


func _explode(center: Vector2, radius: float, damage: float) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Enemy and not enemy._dead:
			if enemy.global_position.distance_to(center) <= radius + enemy.data.size:
				enemy.take_damage(damage)


func _on_shop_continue() -> void:
	get_tree().paused = false
	_start_wave(wave + 1)


func _on_player_died() -> void:
	RunState.run_active = false
	_show_end_screen(false)


func _show_end_screen(victory: bool) -> void:
	state = State.VICTORY if victory else State.GAME_OVER
	pause_overlay.combat_active = false
	if pause_overlay.visible:
		pause_overlay.visible = false
	get_tree().paused = true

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
	title.text = "SIEG! Alle Wellen überlebt." if victory else "GAME OVER"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var summary := Label.new()
	summary.text = "Abschüsse: %d\nCredits: %d" % [kills, RunState.credits]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(summary)

	var restart := Button.new()
	restart.text = "Neuer Run"
	restart.pressed.connect(_restart)
	box.add_child(restart)


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.0, 0.0, 0.0))
	draw_rect(ARENA, Color(0.03, 0.04, 0.07))
	draw_rect(ARENA, Color(0.25, 0.35, 0.5), false, 2.0)
