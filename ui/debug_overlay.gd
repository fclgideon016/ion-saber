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

var _player: PlayerShip = null
var _preview: Node = null

@onready var _credits_box: SpinBox = %CreditsBox
@onready var _hull_box: SpinBox = %HullBox
@onready var _views_box: VBoxContainer = %ViewsBox
@onready var _preview_host: Node = %PreviewHost
@onready var _hint: Label = %Hint


func setup(main: Node) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	_player = main.get("player") as PlayerShip


func _ready() -> void:
	%CreditsSet.pressed.connect(_on_credits_set)
	%HullSet.pressed.connect(_on_hull_set)
	%CloseBtn.pressed.connect(_close_preview)
	%OverlayCloseBtn.pressed.connect(_on_overlay_close)
	%CloseBtn.disabled = true  # keine Vorschau offen
	_build_view_buttons()


func toggle() -> void:
	visible = not visible
	if visible:
		_sync_values()
		_build_view_buttons()
	else:
		_close_preview()  # M9b: Overlay zu = Vorschau auch aufräumen


## M9b: schließt das GESAMTE Overlay (Vorschau inklusive) — F1-Äquivalent
## als klickbarer Button, falls F1 von einer geladenen Ansicht gefressen wird.
func _on_overlay_close() -> void:
	visible = false
	_close_preview()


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
	_preview_host.add_child(_preview)
	%CloseBtn.disabled = false
	_hint.text = "Ansicht geladen: %s (Vorschau schließen / Overlay schließen)" % path.get_file()


func _close_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
	%CloseBtn.disabled = true
