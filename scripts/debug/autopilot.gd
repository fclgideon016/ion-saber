class_name AutoPilot
extends Node

const POLICIES: Array[StringName] = [&"schaden", &"ueberleben", &"oekonomie", &"ausgewogen"]
const POLICY_LABELS := {&"schaden": "SCHADEN", &"ueberleben": "UEBERLEBEN", &"oekonomie": "OEKONOMIE", &"ausgewogen": "AUSGEWOGEN"}
const MAX_BUYS_PER_SHOP := 8
const TIME_SCALE := 4.0

const STAT_WEIGHTS := {
	&"schaden": {
		StatType.Type.DAMAGE: 1.0,
		StatType.Type.CRIT_CHANCE: 0.8,
		StatType.Type.CRIT_DAMAGE: 0.5,
		StatType.Type.ATTACK_SPEED: 0.8,
		StatType.Type.HULL: -0.1,
		StatType.Type.SHIELD: -0.1,
		StatType.Type.HULL_REGEN: 0.1,
		StatType.Type.SHIELD_REGEN: 0.0,
		StatType.Type.REFLECTOR: 0.0,
	},
	&"ueberleben": {
		StatType.Type.HULL: 1.2,
		StatType.Type.SHIELD: 1.0,
		StatType.Type.SHIELD_REGEN: 1.0,
		StatType.Type.HULL_REGEN: 1.0,
		StatType.Type.REFLECTOR: 0.6,
		StatType.Type.DAMAGE: 0.1,
		StatType.Type.CRIT_CHANCE: 0.0,
		StatType.Type.CRIT_DAMAGE: 0.0,
		StatType.Type.ATTACK_SPEED: 0.1,
	},
	&"oekonomie": {},
	&"ausgewogen": {
		StatType.Type.DAMAGE: 0.55,
		StatType.Type.CRIT_CHANCE: 0.4,
		StatType.Type.CRIT_DAMAGE: 0.25,
		StatType.Type.ATTACK_SPEED: 0.45,
		StatType.Type.HULL: 0.55,
		StatType.Type.SHIELD: 0.45,
		StatType.Type.SHIELD_REGEN: 0.5,
		StatType.Type.HULL_REGEN: 0.5,
		StatType.Type.REFLECTOR: 0.3,
	},
}

const EFFECT_WEIGHTS := {
	&"schaden": {&"bonus_projectiles": 6.0, &"double_shot": 8.0, &"explosion_on_kill": 4.0, &"crit_speed": 3.0, &"rage_on_low_hull": 4.0, &"shield_damage": 2.0, &"bonus_pierce": 3.0, &"explosion_radius": 2.0, &"wave_time_up": -2.0},
	&"ueberleben": {&"heal_on_kill": 6.0, &"shield_break_invuln": 4.0, &"wave_start_invuln": 3.0, &"slow_on_hit": 2.0, &"no_hull_regen": -10.0, &"enemy_speed_up": -6.0, &"enemy_hp_up": -8.0, &"wave_time_up": -2.0},
	&"oekonomie": {&"credits_damage": 10.0, &"credits_speed": 10.0, &"credit_mult": 8.0},
	&"ausgewogen": {&"bonus_projectiles": 3.0, &"explosion_on_kill": 2.0, &"heal_on_kill": 3.0, &"shield_break_invuln": 2.0, &"crit_speed": 1.5, &"slow_on_hit": 1.0, &"credits_damage": 2.0, &"credits_speed": 2.0, &"wave_time_up": -1.0},
}

const ARTIFACT_PREFS := {
	&"schaden": [&"blutpakt", &"zwillingsspulen", &"praezisionsmatrix", &"kettenreaktor", &"overdrive_kern"],
	&"ueberleben": [&"leviathan_rumpf", &"spiegelschild", &"vampir_syphon", &"phantom_protokoll"],
	&"oekonomie": [&"goldrausch"],
	&"ausgewogen": [],
}

static var active := false
static var run_counter := 0
static var policy: StringName = &"schaden"


static func is_active() -> bool:
	return active


static func policy_name() -> String:
	return String(POLICY_LABELS.get(policy, "SCHADEN"))


static func advance_policy() -> void:
	run_counter += 1
	policy = POLICIES[run_counter % POLICIES.size()]


var shop: Shop
var artifact_picker: ArtifactPicker
var _timer: Timer
var _pending: StringName = &""
var _failed: Array = []
var _buy_count := 0


func setup(shop_node: Shop, picker: ArtifactPicker) -> void:
	shop = shop_node
	artifact_picker = picker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_timer.timeout.connect(_on_timer)
	add_child(_timer)
	Events.wave_started.connect(_on_wave_started)
	Events.wave_ended.connect(_on_wave_ended)
	_apply_engine_settings()


func _exit_tree() -> void:
	_release_all()
	if not active:
		_reset_engine_settings()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_F9:
		_toggle()
		get_viewport().set_input_as_handled()


func _toggle() -> void:
	active = not active
	if active:
		_apply_engine_settings()
		if shop != null and (shop.visible or (artifact_picker != null and artifact_picker.visible)):
			_later(&"wave_end", 0.3)
	else:
		_reset_engine_settings()
		_release_all()
		_pending = &""
		_timer.stop()


func _apply_engine_settings() -> void:
	if active:
		Engine.time_scale = TIME_SCALE
		Engine.physics_ticks_per_second = int(60.0 * TIME_SCALE)


func _reset_engine_settings() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60


func _physics_process(_delta: float) -> void:
	if not active or get_tree().paused:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player._dead:
		_release_all()
		return
	var danger := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("projectiles"):
		var bullet := node as Projectile
		if bullet == null or bullet.from_player:
			continue
		var to_player := player.global_position - bullet.global_position
		var dist := to_player.length()
		if dist < 300.0 and to_player.normalized().dot(bullet.direction) > 0.55:
			danger += to_player / maxf(dist, 1.0) * (300.0 - dist)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy._dead:
			continue
		var to_enemy := player.global_position - enemy.global_position
		var dist := to_enemy.length()
		if dist < 150.0:
			danger += to_enemy / maxf(dist, 1.0) * (150.0 - dist) * 1.6
	var desired := (Vector2(640, 560) - player.global_position) * 0.35 + danger * 1.2
	if player.global_position.x < 260.0:
		desired.x += (260.0 - player.global_position.x) * 2.0
	elif player.global_position.x > 1020.0:
		desired.x -= (player.global_position.x - 1020.0) * 2.0
	if player.global_position.y < 220.0:
		desired.y += (220.0 - player.global_position.y) * 2.0
	elif player.global_position.y > 640.0:
		desired.y -= (player.global_position.y - 640.0) * 2.0
	_apply_move(desired)


func _apply_move(desired: Vector2) -> void:
	if desired.length() < 10.0:
		_release_all()
		return
	var dir := desired.normalized()
	var best := Vector2.ZERO
	var best_dot := -1.5
	for candidate in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(0.7071, -0.7071), Vector2(0.7071, 0.7071), Vector2(-0.7071, -0.7071), Vector2(-0.7071, 0.7071)]:
		var dot := dir.dot(candidate)
		if dot > best_dot:
			best_dot = dot
			best = candidate
	_release_all()
	if best.x < -0.3:
		Input.action_press("move_left")
	elif best.x > 0.3:
		Input.action_press("move_right")
	if best.y < -0.3:
		Input.action_press("move_up")
	elif best.y > 0.3:
		Input.action_press("move_down")


func _release_all() -> void:
	for action in ["move_up", "move_down", "move_left", "move_right"]:
		Input.action_release(action)


func _on_wave_started(_wave: int) -> void:
	_failed.clear()
	_buy_count = 0


func _on_wave_ended(_wave: int) -> void:
	if not active:
		return
	_later(&"wave_end", 0.3)


func _later(action: StringName, seconds: float) -> void:
	_pending = action
	_timer.start(seconds)


func _on_timer() -> void:
	var action := _pending
	_pending = &""
	match action:
		&"wave_end":
			_handle_wave_end()
		&"buy":
			_continue_buying()
		&"finish":
			_finish_shop()


func _handle_wave_end() -> void:
	if not active:
		return
	if artifact_picker != null and artifact_picker.visible:
		artifact_picker.bot_choose(ARTIFACT_PREFS.get(policy, []))
		_later(&"buy", 0.3)
	elif shop != null and shop.visible:
		_buy_sequence()


func _continue_buying() -> void:
	if active and shop != null and shop.visible:
		_buy_sequence()


func _buy_sequence() -> void:
	if not active or shop == null or not shop.visible:
		return
	if _buy_count >= MAX_BUYS_PER_SHOP:
		_later(&"finish", 0.4)
		return
	var best: Dictionary = {}
	var best_score := 0.0
	for entry in shop.get_offers():
		var button: Button = entry["button"]
		if _failed.has(button) or RunState.credits < int(entry["price"]):
			continue
		var score := _score_offer(entry["offer"])
		if score > best_score:
			best_score = score
			best = entry
	if best.is_empty():
		_later(&"finish", 0.4)
		return
	var buy_button: Button = best["button"]
	_buy_count += 1
	buy_button.pressed.emit()
	if not buy_button.has_meta("purchased"):
		_failed.append(buy_button)
	_later(&"buy", 0.2)


func _finish_shop() -> void:
	if active and shop != null and shop.visible:
		shop.bot_continue()


func _score_offer(offer: Resource) -> float:
	if offer is WeaponData:
		var weapon := offer as WeaponData
		match policy:
			&"schaden":
				return 4.0 + weapon.base_damage * 0.3
			&"ueberleben":
				return 1.5
			&"oekonomie":
				return 1.0 if weapon.price <= 15 else 0.0
			_:
				return 2.5
	if offer is ItemData:
		var item := offer as ItemData
		var weights: Dictionary = STAT_WEIGHTS.get(policy, {})
		var effect_weights: Dictionary = EFFECT_WEIGHTS.get(policy, {})
		var score := 0.0
		for mod in item.modifiers:
			var weight := float(weights.get(mod.stat, 0.0))
			var amount := mod.percent if mod.percent != 0.0 else mod.flat * 8.0
			score += amount * weight
		if item.effect_id != &"":
			score += float(effect_weights.get(item.effect_id, 0.0))
		if policy == &"oekonomie" and score <= 0.0 and item.price <= 12:
			score = 1.0
		return score
	return 0.0
