extends Node

enum WeaponResult { ADDED, MERGED, FULL }

const WEAPON_SLOTS := 3
const STARTING_CREDITS := 10
const MAX_ITEM_STACKS := 5

var player_base_stats: Dictionary = {
	StatType.Type.DAMAGE: 10.0,
	StatType.Type.CRIT_CHANCE: 5.0,
	StatType.Type.CRIT_DAMAGE: 50.0,
	StatType.Type.ATTACK_SPEED: 0.0,
	StatType.Type.HULL: 20.0,
	StatType.Type.SHIELD: 20.0,
	StatType.Type.SHIELD_REGEN: 0.0,
	StatType.Type.REFLECTOR: 0.0,
	StatType.Type.HULL_REGEN: 0.5,
}

var credits: int = 0
var crit_buff_time: float = 0.0
var wave: int = 0
var run_active: bool = false
var stats: Stats
var owned_items: Array[ItemData] = []
var owned_weapons: Array[WeaponData] = []
var owned_artifacts: Array[ArtifactData] = []
var effect_stacks: Dictionary = {}


func reset_run() -> void:
	credits = STARTING_CREDITS
	wave = 0
	run_active = true
	crit_buff_time = 0.0
	owned_items.clear()
	owned_artifacts.clear()
	owned_weapons.clear()
	owned_weapons.append(WeaponsDB.get_starting())
	rebuild()
	Events.credits_changed.emit(credits)


func rebuild() -> void:
	stats = Stats.new(player_base_stats)
	effect_stacks.clear()
	for item in owned_items:
		for mod in item.modifiers:
			stats.add_modifier(mod)
		if item.effect_id != &"":
			effect_stacks[item.effect_id] = float(effect_stacks.get(item.effect_id, 0.0)) + item.effect_value
	for artifact in owned_artifacts:
		for mod in artifact.modifiers:
			stats.add_modifier(mod)
		for effect_id in artifact.effects:
			effect_stacks[effect_id] = float(effect_stacks.get(effect_id, 0.0)) + float(artifact.effects[effect_id])
	Events.stats_changed.emit()


func add_item(item: ItemData) -> void:
	owned_items.append(item)
	rebuild()
	Events.item_purchased.emit()


func add_artifact(artifact: ArtifactData) -> void:
	owned_artifacts.append(artifact)
	rebuild()


func item_stacks(id: StringName) -> int:
	var count := 0
	for item in owned_items:
		if item.id == id:
			count += 1
	return count


func merges_with_owned(data: WeaponData) -> bool:
	for weapon in owned_weapons:
		if weapon.id == data.id and weapon.tier == data.tier and weapon.tier < 4:
			return true
	return false


func can_buy_weapon(data: WeaponData) -> bool:
	if owned_weapons.size() < WEAPON_SLOTS:
		return true
	return merges_with_owned(data)


func add_weapon(data: WeaponData) -> int:
	for index in owned_weapons.size():
		var weapon := owned_weapons[index]
		if weapon.id == data.id and weapon.tier == data.tier and weapon.tier < 4:
			owned_weapons[index] = WeaponsDB.upgrade(weapon)
			Events.item_purchased.emit()
			return WeaponResult.MERGED
	if owned_weapons.size() >= WEAPON_SLOTS:
		return WeaponResult.FULL
	owned_weapons.append(data)
	Events.item_purchased.emit()
	return WeaponResult.ADDED


func get_stat(stat: int) -> float:
	if stats == null:
		return 0.0
	var value := stats.get_value(stat)
	match stat:
		StatType.Type.DAMAGE:
			value += _credit_bonus(&"credits_damage", 20)
			value += _rage_bonus()
			value += _shield_blade_bonus()
		StatType.Type.ATTACK_SPEED:
			value += _credit_bonus(&"credits_speed", 30)
			value += _crit_speed_bonus()
	return value


func _credit_bonus(effect_id: StringName, credits_per_step: int) -> float:
	if credits <= 0:
		return 0.0
	var steps := floorf(float(credits) / float(credits_per_step))
	return get_effect_total(effect_id) * minf(steps, 8.0)


func _rage_bonus() -> float:
	var rage := get_effect_total(&"rage_on_low_hull")
	if rage <= 0.0:
		return 0.0
	var player := _player_node()
	if player == null:
		return 0.0
	var max_hull := maxf(stats.get_value(StatType.Type.HULL), 1.0)
	if player.hull < max_hull * 0.5:
		return 30.0 * rage
	return 0.0


func _shield_blade_bonus() -> float:
	var blade := get_effect_total(&"shield_damage")
	if blade <= 0.0:
		return 0.0
	var player := _player_node()
	if player == null or player.shield <= 0.0:
		return 0.0
	return 15.0 * blade


func _crit_speed_bonus() -> float:
	if crit_buff_time <= 0.0:
		return 0.0
	return 10.0 * get_effect_total(&"crit_speed")


func _player_node() -> Player:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("player") as Player


func get_stat_int(stat: int) -> int:
	if stats == null:
		return 0
	return int(round(get_stat(stat)))


func get_effect_total(effect_id: StringName) -> float:
	return float(effect_stacks.get(effect_id, 0.0))


func add_credits(amount: int) -> void:
	credits += amount
	Events.credits_changed.emit(credits)


func try_spend(amount: int) -> bool:
	if credits < amount:
		return false
	credits -= amount
	Events.credits_changed.emit(credits)
	return true
