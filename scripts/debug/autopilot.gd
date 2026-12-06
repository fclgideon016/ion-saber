class_name AutoPilot
extends Node

const POLICIES: Array[StringName] = [&"tempo_krit", &"glas_kanone", &"projektile", &"explosion", &"frost", &"schild_tank", &"oekonomie"]
const POLICY_LABELS := {&"tempo_krit": "TEMPO-KRIT", &"glas_kanone": "GLAS-KANONE", &"projektile": "PROJEKTIL-FLUT", &"explosion": "EXPLOSION", &"frost": "FROST-KONTROLLE", &"schild_tank": "SCHILD-TANK", &"oekonomie": "OEKONOMIE"}
const RUNS_PER_POLICY := 5
const MAX_BUYS_PER_SHOP := 8
const TIME_SCALE := 4.0

const STAT_WEIGHTS := {
	&"tempo_krit": {
		StatType.Type.ATTACK_SPEED: 1.0,
		StatType.Type.CRIT_CHANCE: 1.0,
		StatType.Type.CRIT_DAMAGE: 0.6,
		StatType.Type.DAMAGE: 0.3,
	},
	&"glas_kanone": {
		StatType.Type.DAMAGE: 1.0,
		StatType.Type.CRIT_DAMAGE: 0.4,
		StatType.Type.ATTACK_SPEED: 0.3,
		StatType.Type.HULL: 0.2,
		StatType.Type.HULL_REGEN: 0.2,
	},
	&"projektile": {
		StatType.Type.ATTACK_SPEED: 0.5,
		StatType.Type.DAMAGE: 0.5,
		StatType.Type.CRIT_CHANCE: 0.3,
	},
	&"explosion": {
		StatType.Type.ATTACK_SPEED: 0.4,
		StatType.Type.DAMAGE: 0.4,
		StatType.Type.HULL_REGEN: 0.2,
	},
	&"frost": {
		StatType.Type.ATTACK_SPEED: 0.3,
		StatType.Type.DAMAGE: 0.3,
		StatType.Type.SHIELD: 0.3,
	},
	&"schild_tank": {
		StatType.Type.SHIELD: 1.0,
		StatType.Type.SHIELD_REGEN: 1.0,
		StatType.Type.REFLECTOR: 0.8,
		StatType.Type.HULL: 0.5,
		StatType.Type.HULL_REGEN: 0.4,
		StatType.Type.DAMAGE: 0.2,
	},
	&"oekonomie": {},
}

const EFFECT_WEIGHTS := {
	&"tempo_krit": {&"crit_speed": 10.0, &"bonus_projectiles": 4.0, &"double_shot": 6.0, &"bonus_pierce": 2.0},
	&"glas_kanone": {&"rage_on_low_hull": 10.0, &"crit_speed": 4.0, &"bonus_pierce": 4.0, &"explosion_on_kill": 3.0},
	&"projektile": {&"bonus_projectiles": 12.0, &"double_shot": 10.0, &"bonus_pierce": 6.0, &"explosion_on_kill": 4.0},
	&"explosion": {&"explosion_on_kill": 12.0, &"explosion_radius": 8.0, &"bonus_projectiles": 3.0},
	&"frost": {&"slow_on_hit": 12.0, &"shield_break_invuln": 4.0, &"wave_start_invuln": 3.0},
	&"schild_tank": {&"shield_damage": 8.0, &"shield_break_invuln": 8.0, &"heal_on_kill": 6.0, &"wave_start_invuln": 3.0},
	&"oekonomie": {&"credits_damage": 12.0, &"credits_speed": 12.0, &"credit_mult": 10.0},
}

const WEAPON_PREFS := {
	&"tempo_krit": {&"ion_saber": 6.0, &"plasma_lance": 2.0},
	&"glas_kanone": {&"plasma_lance": 6.0, &"ion_saber": 2.0},
	&"projektile": {&"ring_core": 6.0, &"arc_emitter": 5.0},
	&"explosion": {&"ring_core": 6.0, &"arc_emitter": 3.0},
	&"frost": {&"arc_emitter": 5.0, &"ring_core": 5.0},
	&"schild_tank": {&"ion_saber": 3.0, &"plasma_lance": 2.0, &"arc_emitter": 1.0, &"ring_core": 1.0},
}

const ARTIFACT_PREFS := {
	&"tempo_krit": [&"praezisionsmatrix", &"overdrive_kern", &"zwillingsspulen"],
	&"glas_kanone": [&"blutpakt", &"overdrive_kern", &"zwillingsspulen"],
	&"projektile": [&"zwillingsspulen", &"kettenreaktor", &"blutpakt"],
	&"explosion": [&"kettenreaktor", &"zeitsplitter"],
	&"frost": [&"kryo_ampulle", &"leviathan_rumpf", &"zeitsplitter"],
	&"schild_tank": [&"spiegelschild", &"vampir_syphon", &"leviathan_rumpf", &"phantom_protokoll"],
	&"oekonomie": [&"goldrausch"],
}

const FILLER_STAT_WEIGHTS := {
	StatType.Type.DAMAGE: 0.55,
	StatType.Type.CRIT_CHANCE: 0.4,
	StatType.Type.CRIT_DAMAGE: 0.25,
	StatType.Type.ATTACK_SPEED: 0.45,
	StatType.Type.HULL: 0.55,
	StatType.Type.SHIELD: 0.45,
	StatType.Type.SHIELD_REGEN: 0.5,
	StatType.Type.HULL_REGEN: 0.5,
	StatType.Type.REFLECTOR: 0.3,
}

const FILLER_EFFECT_WEIGHTS := {&"bonus_projectiles": 3.0, &"explosion_on_kill": 2.0, &"heal_on_kill": 3.0, &"shield_break_invuln": 2.0, &"crit_speed": 1.5, &"slow_on_hit": 1.0, &"credits_damage": 2.0, &"credits_speed": 2.0}

static var active := false
static var run_counter := 0
static var policy: StringName = &"tempo_krit"


static func is_active() -> bool:
	return active


static func policy_name() -> String:
	return String(POLICY_LABELS.get(policy, policy))


static func advance_policy() -> void:
	run_counter += 1
	policy = POLICIES[int(run_counter / float(RUNS_PER_POLICY)) % POLICIES.size()]


static func filler_active() -> bool:
	var run_in_block := run_counter % RUNS_PER_POLICY
	return run_in_block >= RUNS_PER_POLICY - 2


var shop: Shop
var artifact_picker: ArtifactPicker
var _main: Node2D
var _timer: Timer
var _pending: StringName = &""
var _failed: Array = []
var _buy_count := 0
var _current_wave := 0
var _retry_count := 0
var _decision_log: Array = []
var _session_logged := false


func setup(shop_node: Shop, picker: ArtifactPicker) -> void:
	shop = shop_node
	artifact_picker = picker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main = get_parent() as Node2D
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
		if dist < 170.0 and to_player.normalized().dot(bullet.direction) > 0.6:
			var perp := Vector2(-bullet.direction.y, bullet.direction.x)
			if perp.dot(to_player) < 0.0:
				perp = -perp
			danger += perp * (170.0 - dist) * 2.0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy._dead:
			continue
		var to_enemy := player.global_position - enemy.global_position
		var dist := to_enemy.length()
		if dist < 120.0:
			danger += to_enemy / maxf(dist, 1.0) * (120.0 - dist) * 1.2
	var target := Vector2(640, 560)
	var nearest: Enemy = null
	var nearest_dist := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy._dead:
			continue
		var d := player.global_position.distance_to(enemy.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = enemy
	if nearest != null:
		target = Vector2(nearest.global_position.x, clampf(nearest.global_position.y + 240.0, 420.0, 640.0))
	var desired: Vector2
	var boss: Enemy = null
	if _main != null:
		var boss_value: Variant = _main.get("boss")
		if is_instance_valid(boss_value):
			boss = boss_value as Enemy
	if boss != null and not boss._dead:
		desired = (Vector2(boss.global_position.x, 540.0) - player.global_position) * 0.8 + danger * 1.4
	else:
		desired = (target - player.global_position) * 0.5 + danger * 1.0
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


func _on_wave_started(wave: int) -> void:
	_current_wave = wave
	_failed.clear()
	_buy_count = 0
	_retry_count = 0
	_session_logged = false


func _on_wave_ended(_wave: int) -> void:
	if not active:
		return
	_later(&"wave_end", 0.3)


func _later(action: StringName, seconds: float) -> void:
	_pending = action
	_timer.start(seconds)


func schedule_restart() -> void:
	if active:
		_later(&"restart", 1.2)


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
		&"restart":
			get_tree().paused = false
			get_tree().reload_current_scene()


func _handle_wave_end() -> void:
	if not active:
		return
	if artifact_picker != null and artifact_picker.visible:
		var artifact_offers := artifact_picker.get_offer_ids()
		var chosen: StringName = artifact_picker.bot_choose(ARTIFACT_PREFS.get(policy, []))
		_decision_log.append({
			"wave": _current_wave,
			"kind": "artifact",
			"policy": policy_name(),
			"filler": filler_active(),
			"offers": artifact_offers,
			"chosen": String(chosen),
			"ok": chosen != &"",
		})
		if chosen == &"":
			_retry_count += 1
			if _retry_count <= 10:
				_later(&"wave_end", 0.5)
			return
		_retry_count = 0
		_later(&"buy", 0.3)
	elif shop != null and shop.visible:
		_retry_count = 0
		_buy_sequence()
	else:
		_retry_count += 1
		if _retry_count <= 20:
			_later(&"wave_end", 0.5)


func _continue_buying() -> void:
	if not active:
		return
	if shop != null and shop.visible:
		_retry_count = 0
		_buy_sequence()
	elif artifact_picker != null and artifact_picker.visible:
		_later(&"wave_end", 0.3)
	else:
		_retry_count += 1
		if _retry_count <= 20:
			_later(&"wave_end", 0.5)


func _buy_sequence() -> void:
	if not active or shop == null or not shop.visible:
		return
	_log_session_offers()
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
	if not _decision_log.is_empty():
		(_decision_log.back() as Dictionary)["buys"].append({
			"id": String((best["offer"] as Resource).id),
			"price": int(best["price"]),
			"ok": buy_button.has_meta("purchased"),
		})
	_later(&"buy", 0.2)


func _log_session_offers() -> void:
	if _session_logged or shop == null:
		return
	_session_logged = true
	var offers: Array = []
	for entry in shop.get_offers():
		var offer: Resource = entry["offer"]
		offers.append({
			"id": String(offer.id),
			"kind": "weapon" if offer is WeaponData else "item",
			"price": int(entry["price"]),
			"score": snappedf(_score_offer(offer), 0.1),
		})
	_decision_log.append({
		"wave": _current_wave,
		"kind": "shop",
		"policy": policy_name(),
		"filler": filler_active(),
		"offers": offers,
		"buys": [],
	})


func drain_decisions() -> Array:
	var drained := _decision_log
	_decision_log = []
	return drained


func _finish_shop() -> void:
	if active and shop != null and shop.visible:
		shop.bot_continue()


func _score_offer(offer: Resource) -> float:
	var score := _strategy_score(offer)
	if filler_active():
		score = maxf(score, _generic_score(offer) * 0.3)
	return score


func _strategy_score(offer: Resource) -> float:
	if offer is WeaponData:
		var weapon := offer as WeaponData
		if policy == &"oekonomie":
			return 1.0 if weapon.price <= 15 else 0.0
		var weapon_prefs: Dictionary = WEAPON_PREFS.get(policy, {})
		return float(weapon_prefs.get(weapon.id, 0.0))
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
		return score
	return 0.0


func _generic_score(offer: Resource) -> float:
	if offer is WeaponData:
		var weapon := offer as WeaponData
		return 1.5 + weapon.base_damage * 0.3
	if offer is ItemData:
		var item := offer as ItemData
		var score := 0.0
		for mod in item.modifiers:
			var weight := float(FILLER_STAT_WEIGHTS.get(mod.stat, 0.0))
			var amount := mod.percent if mod.percent != 0.0 else mod.flat * 8.0
			score += amount * weight
		if item.effect_id != &"":
			score += float(FILLER_EFFECT_WEIGHTS.get(item.effect_id, 0.0))
		return score
	return 0.0
