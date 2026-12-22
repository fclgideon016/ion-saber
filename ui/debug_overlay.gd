class_name DebugOverlay
extends CanvasLayer
## Debug-Overlay (M8e, F1): Entwicklungswerkzeug — jede .tscn-Ansicht direkt
## laden, Credits und Hülle setzen. Bewusst NICHT abgesichert gegen Missbrauch
## (kein Balancing-Werkzeug, sondern Inspector fürs Live-Spiel).
##
## Bedienung: F1 öffnet/schließt (Battle/main). Credits/Hülle setzen greift
## sofort (RunState bzw. PlayerShip). Ansicht laden hängt die gewählte Szene
## als Vorschau ÜBER das Spiel (Schließen-Button räumt auf).

const OVERLAY_LAYER := 60
## M9b-Fix: Main kann sich NICHT selbst als Vorschau laden — sonst läuft ein
## zweites Spiel im Spiel und dessen Main frisst F1 (Overlay wirkt
## "nicht schließbar"). Deshalb aus der Ansichtenliste ausgeschlossen.
const SELF_SCENE_PATH := "res://scenes/main/main.tscn"
## M9c-Fix: Vorschau-Szenen haben eigene CanvasLayers (HUD=10 … Tooltip=50),
## die UNTER dem Overlay (60) liegen — das Dim/Panel hat sie verdeckt.
## Alle CanvasLayers der Vorschau werden daher über das Overlay gehoben
## (Layer + 61, relative Reihenfolge bleibt erhalten).
const PREVIEW_LAYER_OFFSET := 61

var _player: PlayerShip = null
var _main: Node = null
var _preview: Node = null

@onready var _root: Control = %Root

@onready var _credits_box: SpinBox = %CreditsBox
@onready var _hull_box: SpinBox = %HullBox
@onready var _views_box: VBoxContainer = %ViewsBox
@onready var _preview_host: Node = %PreviewHost
@onready var _hint: Label = %Hint


func setup(main: Node) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	_main = main
	_player = main.get("player") as PlayerShip


func _ready() -> void:
	%CreditsSet.pressed.connect(_on_credits_set)
	%HullSet.pressed.connect(_on_hull_set)
	%CloseBtn.pressed.connect(_close_preview)
	%OverlayCloseBtn.pressed.connect(_on_overlay_close)
	%FogBtn.pressed.connect(_on_fog_toggle)
	%RerollBtn.pressed.connect(_on_map_reroll)
	%CloseBtn.disabled = true  # keine Vorschau offen
	_sync_fog_button()
	_build_view_buttons()


func toggle() -> void:
	## M9c-Zyklus: zu → offen; offen+Vorschau → zurück zum Panel;
	## offen ohne Vorschau → zu.
	if not visible:
		visible = true
		_sync_values()
		_build_view_buttons()
	elif _preview != null:
		_close_preview()
	else:
		visible = false


## M9b: schließt das GESAMTE Overlay (Vorschau inklusive) — F1-Äquivalent
## als klickbarer Button, falls F1 von einer geladenen Ansicht gefressen wird.
func _on_overlay_close() -> void:
	visible = false
	_close_preview()


## --- Sternenkarte (M10) Debug-Hooks -----------------------------------------

## Fog-of-War umschalten: ganz aufdecken bzw. Regel (STATION/REPAIR_YARD erst
## ab Distanz <= 2) wieder aktivieren.
func _on_fog_toggle() -> void:
	RunState.fog_off = not RunState.fog_off
	_sync_fog_button()
	_hint.text = "Fog-of-War %s" % ("AUS — ganze Karte aufgedeckt" if RunState.fog_off else "AN")
	_refresh_star_map()


func _sync_fog_button() -> void:
	%FogBtn.text = "Fog-of-War AN (Regel aktiv)" if RunState.fog_off \
			else "Ganze Karte aufdecken (Fog-of-War aus)"


## Neuen 15-Knoten-Sektor würfeln (MapSystem.generate_sector): ersetzt den
## aktuellen Sektor, Position zurück auf Knoten 1, Abschlüsse geleert.
func _on_map_reroll() -> void:
	RunState.sector = MapSystem.generate_sector(RunState.sector_number)
	RunState.node_index = 1
	RunState.node_cleared = {}
	_hint.text = "Neuer 15-Knoten-Sektor gewürfelt (Position: Knoten 1)"
	_refresh_star_map()


func _refresh_star_map() -> void:
	if _main != null and _main.get("star_map") != null:
		_main.star_map.refresh()


func _sync_values() -> void:
	_credits_box.value = RunState.credits
	if _player != null and is_instance_valid(_player):
		_hull_box.max_value = _player.max_hull
		_hull_box.value = _player.hull


func _on_credits_set() -> void:
	RunState.credits = int(_credits_box.value)
	Events.credits_changed.emit(RunState.credits)
	_hint.text = "Credits gesetzt: %d" % RunState.credits


func _on_hull_set() -> void:
	if _player == null or not is_instance_valid(_player):
		_hint.text = "Kein Spieler-Schiff (Run nicht gestartet)"
		return
	_player.hull = clampf(_hull_box.value, 0.0, _player.max_hull)
	_hint.text = "Hülle gesetzt: %d / %d" % [int(_player.hull), int(_player.max_hull)]


## Alle .tscn unter res://scenes/ als Ladepunkte anbieten (alphabetisch).
func _build_view_buttons() -> void:
	for child in _views_box.get_children():
		child.queue_free()
	var paths := _scan_scenes("res://scenes")
	for p in paths:
		if p == scene_file_path:
			continue  # M9c: Overlay-Szene selbst nicht als Vorschau (Rekursion)
		var btn := Button.new()
		btn.text = p.get_file().replace(".tscn", "")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_open_view.bind(p))
		_views_box.add_child(btn)


func _scan_scenes(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		var full := dir_path + "/" + fname
		if dir.current_is_dir():
			out.append_array(_scan_scenes(full))
		elif fname.ends_with(".tscn") and full != SELF_SCENE_PATH:
			out.append(full)
		fname = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out


## Alle CanvasLayers der Vorschau über das Overlay heben (relative
## Reihenfolge bleibt: Offset addieren, nicht überschreiben).
func _raise_preview_layers(node: Node) -> void:
	if node is CanvasLayer:
		(node as CanvasLayer).layer += PREVIEW_LAYER_OFFSET
	for child in node.get_children():
		_raise_preview_layers(child)


## Alle CanvasLayers der Vorschau zurücksetzen (Layer - Offset).
func _lower_preview_layers(node: Node) -> void:
	if node is CanvasLayer:
		(node as CanvasLayer).layer -= PREVIEW_LAYER_OFFSET
	for child in node.get_children():
		_lower_preview_layers(child)


func _open_view(path: String) -> void:
	_close_preview()
	var scene := load(path) as PackedScene
	if scene == null:
		_hint.text = "Szene nicht ladbar: %s" % path
		return
	_preview = scene.instantiate()
	## Szenen mit setup()-Konvention: Spieler übergeben (setup() vor add_child()).
	if _preview.has_method("setup") and _player != null and is_instance_valid(_player):
		_preview.setup(_player)
	_raise_preview_layers(_preview)
	_preview_host.add_child(_preview)
	## Overlay-UI ausblenden, damit die Vorschau frei sichtbar ist;
	## F1 schließt die Vorschau und bringt das Panel zurück.
	_root.visible = false
	_hint.text = "Vorschau: %s — F1 zurück zum Debug-Panel" % path.get_file()


func _close_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_lower_preview_layers(_preview)
		_preview.queue_free()
	_preview = null
	_root.visible = true
	%CloseBtn.disabled = true
