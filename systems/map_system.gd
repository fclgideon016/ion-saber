class_name MapSystem
extends RefCounted
## Karten-System (M8d/M10): Auskünfte über die Sternenkarte — zustandslos,
## Datenbasis data/maps/sector_*.tres (SectorMapData, M10).
##
## Regelwerk (Nutzerbeschluss M10):
## - Bewegung frei auf benachbarte Knoten (Schrittdistanz == 1 im Graph).
## - STATION/REPAIR_YARD nur sichtbar/identifiziert bei Distanz <= 2 (BFS),
##   sonst unbekannter Marker — außer Fog-of-War ist im Debug ausgeschaltet.
## - Abgeschlossene Knoten lösen ihre Events nicht erneut aus (RunState).
##
## Bewusst KEIN Autoload: Run-Zustand (Position, besucht, Fog) lebt in RunState.

## --- Sektor-Laden (M10) ------------------------------------------------------

const MAPS_DIR := "res://data/maps"
## Distanz, ab der STATION/REPAIR_YARD identifiziert werden (Nutzerbeschluss).
const REVEAL_DISTANCE := 2

static var _cache: Dictionary = {}  ## int (sector_index) -> SectorMapData


static func clear_cache() -> void:
	_cache.clear()


## Sektor-Preset laden (sector_1.tres, sector_2.tres). Unbekannte Nummern
## fallen auf Sektor 1 zurück (Endlosschleife über Presets).
static func load_sector(sector_index: int) -> SectorMapData:
	var key := maxi(sector_index, 1)
	if _cache.has(key):
		return _cache[key]
	var path := "%s/sector_%d.tres" % [MAPS_DIR, key]
	if not ResourceLoader.exists(path):
		path = "%s/sector_1.tres" % MAPS_DIR
	var sector := load(path) as SectorMapData
	if sector == null:
		push_error("MapSystem: Sektor nicht ladbar: %s" % path)
		sector = SectorMapData.new()
	_cache[key] = sector
	return sector


## --- Graph-Abfragen (M10) ----------------------------------------------------

## Schrittdistanz (BFS) von from_index zu jedem Knoten — Array[0] = Knoten 1.
## Nicht erreichbar = -1.
static func distances_from(sector: SectorMapData, from_index: int) -> Array[int]:
	var n := sector.node_count()
	var dist: Array[int] = []
	dist.resize(n)
	for i in n:
		dist[i] = -1
	if n == 0:
		return dist
	var start := clampi(from_index, 1, n) - 1
	dist[start] = 0
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		for nb in sector.nodes[cur].neighbors:
			var j := clampi(nb, 1, n) - 1
			if dist[j] == -1:
				dist[j] = dist[cur] + 1
				queue.append(j)
	return dist


## Sind zwei Knoten direkt benachbart (Bewegungsregel: Schrittdistanz 1)?
static func is_adjacent(sector: SectorMapData, a: int, b: int) -> bool:
	var na := sector.node(a)
	return na != null and na.neighbors.has(b)


## Nachbarn eines Knotens als NodeMapData-Liste (sortiert nach node_index).
static func neighbors_of(sector: SectorMapData, index: int) -> Array[NodeMapData]:
	var out: Array[NodeMapData] = []
	var n := sector.node(index)
	if n == null:
		return out
	for nb_index in n.neighbors:
		var nb := sector.node(nb_index)
		if nb != null:
			out.append(nb)
	out.sort_custom(func(a, b): return a.node_index < b.node_index)
	return out


## Sichtbarkeitsregel (M10): STATION/REPAIR_YARD erst identifiziert ab
## Schrittdistanz <= REVEAL_DISTANCE (sonst unbekannter Marker). BATTLE/WRECK/
## Boss sind immer sichtbar. fog_off (Debug) deckt alles auf.
static func is_revealed(node: NodeMapData, step_distance: int, fog_off: bool) -> bool:
	if fog_off:
		return true
	if node.type == NodeMapData.TYPE_STATION or node.type == NodeMapData.TYPE_REPAIR_YARD:
		return step_distance >= 0 and step_distance <= REVEAL_DISTANCE
	return true


## --- Sektor-Würfelgenerator (M10, Debug-Hook "Neuen Sektor würfeln") ---------

## Würfelt einen neuen 15-Knoten-Sektor: zusammenhängender Graph (Spannbaum +
## Zusatzkanten), Boss an Knoten 15, 2 Stationen, 2 Reparaturhöfe, 3 Wracks,
## Rest Kämpfe; Chip-/Artefakt-Folgen auf Kampf-Knoten verteilt. Der Start-
## knoten (1) und der Boss bleiben immer Kampf-Knoten. seed < 0 = zufällig.
static func generate_sector(sector_index: int, seed: int = -1) -> SectorMapData:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed if seed >= 0 else int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
	var n := 15

	# Positionen: 5x3-Raster mit Jitter (Sternenkarten-Look, im Bereich 1280x720).
	var positions: Array[Vector2] = []
	for i in n:
		var col := i % 5
		var row := i / 5
		var base := Vector2(150 + col * 235, 170 + row * 210)
		positions.append(base + Vector2(rng.randf_range(-45, 45), rng.randf_range(-40, 40)))

	# Nachbarschaft: Spannbaum (jeder Knoten hängt an einem früheren) + 5
	# Zusatzkanten für Schleifen.
	var neighbor_sets: Array[Dictionary] = []
	for i in n:
		neighbor_sets.append({})
	for i in range(1, n):
		var parent := rng.randi_range(0, i - 1)
		neighbor_sets[i][parent] = true
		neighbor_sets[parent][i] = true
	var extra := 5
	var guard := 0
	while extra > 0 and guard < 200:
		guard += 1
		var a := rng.randi_range(0, n - 2)
		var b := rng.randi_range(a + 1, n - 1)
		if neighbor_sets[a].has(b):
			continue
		neighbor_sets[a][b] = true
		neighbor_sets[b][a] = true
		extra -= 1

	# Typen verteilen: Indizes 1..13 (0-basiert) kommen in den Pool; 1-basiert
	# 2..14 — Start (1) und Boss (15) bleiben Kampf.
	var pool: Array[int] = []
	for i in range(1, 14):
		pool.append(i)
	var types: Array[StringName] = []
	for i in n:
		types.append(NodeMapData.TYPE_BATTLE)
	for t in [NodeMapData.TYPE_STATION, NodeMapData.TYPE_STATION,
			NodeMapData.TYPE_REPAIR_YARD, NodeMapData.TYPE_REPAIR_YARD,
			NodeMapData.TYPE_WRECK, NodeMapData.TYPE_WRECK, NodeMapData.TYPE_WRECK]:
		var pick := rng.randi_range(0, pool.size() - 1)
		types[pool[pick]] = t
		pool.remove_at(pick)

	# Chip-/Artefakt-Folgen: 3 zufällige Kampf-Knoten bekommen chip_after,
	# einer davon zusätzlich artifact_after (verkettet wie P2c).
	var battle_pool: Array[int] = []
	for i in range(1, 14):
		if types[i] == NodeMapData.TYPE_BATTLE:
			battle_pool.append(i)
	var chip_nodes: Array[int] = []
	for c in 3:
		if battle_pool.is_empty():
			break
		var pick := rng.randi_range(0, battle_pool.size() - 1)
		chip_nodes.append(battle_pool[pick])
		battle_pool.remove_at(pick)
	var artifact_node := -1
	if not chip_nodes.is_empty():
		artifact_node = chip_nodes[rng.randi_range(0, chip_nodes.size() - 1)]

	# Zusammenbauen.
	var sector := SectorMapData.new()
	sector.sector_index = sector_index
	for i in n:
		var nd := NodeMapData.new()
		nd.node_index = i + 1
		nd.type = types[i]
		nd.boss = (i == n - 1)
		var nbs: Array[int] = []
		for nb in neighbor_sets[i].keys():
			nbs.append(nb + 1)
		nbs.sort()
		nd.neighbors = nbs
		nd.map_position = positions[i]
		nd.chip_after = i in chip_nodes
		nd.artifact_after = (i == artifact_node)
		if nd.type == NodeMapData.TYPE_WRECK:
			# Gewichte leicht variieren (0.3..0.7 Loot-Anteil).
			var loot := rng.randf_range(0.3, 0.7)
			nd.wreck_loot_weight = snappedf(loot, 0.05)
			nd.wreck_combat_weight = snappedf(1.0 - loot, 0.05)
		sector.nodes.append(nd)
	return sector


## --- Veraltete Abfragen der linearen Zone (M8c) ------------------------------
## M10: Von der Sternenkarte abgelöst — bleiben bis zum Aufräumen (M10c)
## für gamelog.gd bestehen und werden DANN entfernt.

## Knoten-Event eines Knotens — null, wenn keins existiert (normaler Kampf).
static func event_for(node_index: int) -> NodeEventData:
	return NodeEventsDB.event_for(node_index)


## Öffnet sich nach diesem Knoten die Werft (Nutzerbeschluss: 3/8/14)?
static func is_shipyard_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.shipyard_after


## Folgt nach diesem Knoten der Chip-Picker (P2b1: 2/5/8/11/14)?
static func is_chip_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.chip_after


## Folgt nach dem Chip-Picker der Artefakt-Picker (P2c: 5/11)?
static func is_artifact_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.artifact_after


## Ist der Knoten der Zonen-Boss (&"boss" im Knoten-Event)?
static func is_boss_node(node_index: int) -> bool:
	var ev := NodeEventsDB.event_for(node_index)
	return ev != null and ev.kind == &"boss"


## Lesbarer Knotentyp für Logs (Kampf + Werft-Zusatz).
static func node_type(node_index: int) -> String:
	if is_boss_node(node_index):
		return "boss"
	if is_shipyard_node(node_index):
		return "kampf+werft"
	return "kampf"
