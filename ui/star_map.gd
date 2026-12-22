class_name StarMap
extends CanvasLayer
## Sternenkarte (M10, Nutzerbeschluss: ersetzt die lineare Knotenfolge):
## sichtbare Sektor-Karte mit freier Bewegung auf benachbarte Knoten.
##
## - Verbindungslinien je Graph-Kante (Line2D).
## - Erreichbare Ziele hervorgehoben, aktueller Knoten markiert (▸),
##   abgeschlossene Knoten mit ✓ (Events nicht erneut auslösbar, RunState).
## - Fog-of-War: STATION/REPAIR_YARD erst ab BFS-Distanz <= 2 identifiziert
##   (sonst "?") — Regel in MapSystem; Debug-Abschaltung über F1-Overlay.
## - Klicks melden node_selected an main.gd (Kampf/Werft/Reparatur/Wrack).

signal node_selected(node_index: int)

const NODE_SIZE := Vector2(150, 62)
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION
const MUTED := ArtDeco.MUTED
const PARCHMENT := ArtDeco.PARCHMENT
const DANGER := ArtDeco.DANGER
const CREDITS := ArtDeco.CREDITS

var _buttons: Dictionary = {}  ## int (node_index) -> Button

@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _lines: Node2D = %Lines
@onready var _nodes: Control = %Nodes
@onready var _legend: Label = %Legend


func _ready() -> void:
	visible = false


## Karte (neu) aufbauen und zeigen — nach Run-Start, nach jedem Knoten und
## nach dem Debug-Würfeln.
func open_map() -> void:
	_rebuild()
	visible = true


func close_map() -> void:
	visible = false


## Neu zeichnen (z. B. nach Fog-Toggle/Debug-Würfeln) — nur wenn sichtbar.
func refresh() -> void:
	if visible:
		_rebuild()


func _rebuild() -> void:
	for child in _lines.get_children():
		child.queue_free()
	for child in _nodes.get_children():
		child.queue_free()
	_buttons.clear()
	var sector := RunState.sector
	if sector == null:
		return
	_title.text = "STERNENKARTE — SEKTOR %d" % RunState.sector_number
	_subtitle.text = "Position: Knoten %d · Geschafft: %d Knoten · Credits: %d" % [
		RunState.node_index, RunState.nodes_cleared, RunState.credits]
	var dist := MapSystem.distances_from(sector, RunState.node_index)

	# Linien — je Kante einmal (a < b).
	var drawn := {}
	for nd in sector.nodes:
		for nb_index in nd.neighbors:
			var key := "%d-%d" % [mini(nd.node_index, nb_index), maxi(nd.node_index, nb_index)]
			if drawn.has(key):
				continue
			drawn[key] = true
			var other := sector.node(nb_index)
			if other == null:
				continue
			var line := Line2D.new()
			line.add_point(nd.map_position)
			line.add_point(other.map_position)
			line.width = 2.0
			line.default_color = Color(ArtDeco.BRASS_DIM.r, ArtDeco.BRASS_DIM.g, ArtDeco.BRASS_DIM.b, 0.55)
			_lines.add_child(line)

	# Knoten-Buttons.
	for nd in sector.nodes:
		var btn := Button.new()
		var revealed := MapSystem.is_revealed(nd, dist[nd.node_index - 1], RunState.fog_off)
		var reachable: bool = RunState.can_travel_to(nd.node_index)
		var cleared := RunState.is_node_cleared(nd.node_index)
		var current := nd.node_index == RunState.node_index
		btn.text = _node_text(nd, revealed, cleared, current)
		btn.custom_minimum_size = NODE_SIZE
		btn.position = nd.map_position - NODE_SIZE / 2.0
		btn.disabled = not reachable
		btn.add_theme_font_size_override("font_size", 14)
		var col := PARCHMENT
		if not revealed:
			col = MUTED
		elif cleared:
			col = MUTED
		elif nd.boss:
			col = DANGER
		elif nd.type == NodeMapData.TYPE_WRECK:
			col = CREDITS
		elif nd.type == NodeMapData.TYPE_STATION or nd.type == NodeMapData.TYPE_REPAIR_YARD:
			col = ArtDeco.SHIELD
		if current:
			col = ION
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_color_override("font_hover_color", ION)
		btn.add_theme_color_override("font_pressed_color", ION)
		btn.add_theme_color_override("font_disabled_color", col)
		btn.add_theme_color_override("font_focus_color", col)
		btn.pressed.connect(_emit_selection.bind(nd.node_index))
		_nodes.add_child(btn)
		_buttons[nd.node_index] = btn

	_legend.text = "KAMPF · WERFT (Station) · REPARATUR · WRACK (Loot/Hinterhalt) · BOSS — Bewegung nur auf verbundene Knoten"


func _emit_selection(target: int) -> void:
	node_selected.emit(target)


## Text eines Kartenknotens: Typ-Kürzel, Fog-of-War als "?", ✓/▸-Markierung.
func _node_text(nd: NodeMapData, revealed: bool, cleared: bool, current: bool) -> String:
	if not revealed:
		return "?  (%d)" % nd.node_index
	var label := "KAMPF"
	match nd.type:
		NodeMapData.TYPE_STATION:
			label = "WERFT"
		NodeMapData.TYPE_REPAIR_YARD:
			label = "REPARATUR"
		NodeMapData.TYPE_WRECK:
			label = "WRACK"
		_:
			label = "BOSS" if nd.boss else "KAMPF"
	var prefix := ""
	if current:
		prefix = "▸ "
	elif cleared:
		prefix = "✓ "
	return "%s%d %s" % [prefix, nd.node_index, label]


## Bot (M6/M10): erreichbaren — bevorzugt noch nicht abgeschlossenen — Nachbarn
## wählen; sind alle Nachbarn abgeschlossen, frei nach Zahlen würfeln.
func bot_choose() -> void:
	var sector := RunState.sector
	if sector == null or not visible:
		return
	var options := MapSystem.neighbors_of(sector, RunState.node_index)
	var candidates: Array[NodeMapData] = []
	for nd in options:
		if not RunState.is_node_cleared(nd.node_index):
			candidates.append(nd)
	if candidates.is_empty():
		candidates = options
	if candidates.is_empty():
		return
	node_selected.emit(candidates[randi() % candidates.size()].node_index)
