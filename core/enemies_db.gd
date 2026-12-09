class_name EnemiesDB
extends RefCounted
## Gegner-Datenbank (Spec §2.1): 5 Gegnertypen der Zone 1 und die 6 festen
## Gegnergruppen der 16-Knoten-Testzone. static var + _build().

static var _enemies: Array[EnemyData] = []
static var _groups: Array[Dictionary] = []

## Lineare Testzone Phase 1: Knoten (1-basiert) -> Gruppenname.
## Früh/Mitte/Spät-Phasen laut Spec-Tabelle; Wiederholungen verteilen die
## 6 Gruppen auf 16 Knoten, Overlord-Verband fest auf Knoten 16.
## 16-Knoten-Testzone (Messreihe-2-Follow-up): Eskalation mit leichteren
## Zwischen-Knoten, Werften nach 3/6/9/12/15, Boss an 16.
const LINEAR_ZONE := {
	1: &"patrouille_a",
	2: &"schwarm_spaeher",
	3: &"patrouille_a",
	4: &"schild_konvoi",
	5: &"schwerer_stosstrupp",
	6: &"schild_konvoi",
	7: &"schwarm_spaeher",
	8: &"vanguard_flottille",
	9: &"schwerer_stosstrupp",
	10: &"schild_konvoi",
	11: &"vanguard_flottille",
	12: &"schwerer_stosstrupp",
	13: &"vanguard_flottille",
	14: &"schwerer_stosstrupp",
	15: &"vanguard_flottille",
	16: &"overlord_verband",
}


static func get_all() -> Array[EnemyData]:
	if _enemies.is_empty():
		_build()
	return _enemies


static func get_by_id(id: StringName) -> EnemyData:
	for enemy in get_all():
		if enemy.id == id:
			return enemy
	push_error("EnemiesDB: unbekannte Gegner-ID %s" % id)
	return null


## composition: Array aus Dictionaries {"id": StringName, "count": int}.
static func get_group(group_id: StringName) -> Dictionary:
	_build_groups()
	for group in _groups:
		if group["id"] == group_id:
			return group
	push_error("EnemiesDB: unbekannte Gruppe %s" % group_id)
	return {}


## Feste Gegnergruppe eines linearen Knotens (Spec §2.1, 16-Knoten-Testzone).
static func get_group_for_node(node_index: int) -> Dictionary:
	return get_group(LINEAR_ZONE.get(node_index, &"patrouille_a"))


static func _build_groups() -> void:
	if not _groups.is_empty():
		return
	_groups = [
		{
			"id": &"patrouille_a",
			"name": "Patrouille A",
			"composition": [{"id": &"schrott_drohne", "count": 3}, {"id": &"korsaren_fregatte", "count": 1}],
		},
		{
			"id": &"schwarm_spaeher",
			"name": "Schwarm-Späher",
			"composition": [{"id": &"schrott_drohne", "count": 5}],
		},
		{
			"id": &"schild_konvoi",
			"name": "Schild-Konvoi",
			"composition": [
				{"id": &"schild_korvette", "count": 1},
				{"id": &"korsaren_fregatte", "count": 1},
				{"id": &"schrott_drohne", "count": 2},
			],
		},
		{
			"id": &"schwerer_stosstrupp",
			"name": "Schwerer Stoßtrupp",
			"composition": [{"id": &"artillerie_kreuzer", "count": 1}, {"id": &"schrott_drohne", "count": 3}],
		},
		{
			"id": &"vanguard_flottille",
			"name": "Vanguard-Flottille",
			"composition": [
				{"id": &"artillerie_kreuzer", "count": 1},
				{"id": &"korsaren_fregatte", "count": 2},
				{"id": &"schrott_drohne", "count": 2},
			],
		},
		{
			"id": &"overlord_verband",
			"name": "Overlord-Verband",
			"composition": [
				{"id": &"overlord_kreuzer", "count": 1},
				{"id": &"schild_korvette", "count": 1},
				{"id": &"schrott_drohne", "count": 2},
			],
		},
	]


static func _build() -> void:
	_enemies = [
		_make(&"schrott_drohne", "Schrott-Drohne", 22.0, 0.0, 5.0, 1.1, &"single", 1, 4),
		_make(&"korsaren_fregatte", "Korsaren-Fregatte", 48.0, 15.0, 9.0, 1.6, &"fan", 3, 8),
		_make(&"schild_korvette", "Schild-Korvette", 40.0, 35.0, 6.0, 2.0, &"single", 1, 9),
		_make(&"artillerie_kreuzer", "Artillerie-Kreuzer", 65.0, 10.0, 16.0, 2.8, &"single", 1, 12),
		## TODO(balancing): Messreihe 1 — Overlord gewinnt das End-1v1 oft
		## (Niederlagen mit 42/43 Kills: alle Begleiter tot, Boss überlebt).
		## Boss-DPS −20 % (Schaden 14 → 11,2), Endgegner-Check bleibt.
		_make(&"overlord_kreuzer", "Overlord-Kreuzer", 180.0, 50.0, 11.2, 2.2, &"boss_salvo", 12, 60, true),
	]


static func _make(
	id: StringName, display_name: String, hull: float, shield: float, damage: float,
	interval: float, pattern: StringName, projectiles: int, credits: int,
	is_boss: bool = false
) -> EnemyData:
	var enemy := EnemyData.new()
	enemy.id = id
	enemy.display_name = display_name
	enemy.hull = hull
	enemy.shield = shield
	enemy.damage = damage
	enemy.attack_interval = interval
	enemy.pattern = pattern
	enemy.projectiles = projectiles
	enemy.credits = credits
	enemy.is_boss = is_boss
	return enemy
