class_name Tooltip
extends CanvasLayer
## Pause-sichere Hover-Tooltips (Spec §3): Die UI pausiert nie (keine taktische
## Pause), daher sind die Tooltips event-getrieben über mouse_entered/exited —
## sie funktionieren damit über jedem Overlay. Für Nicht-Control-Objekte
## (Gegner im Kampffeld) dient ein Probe-Callable mit Maus-Polling.

static var instance: Tooltip = null

## Liefert {"title": String, "lines": Array} oder null — für dynamische Hover-Proben.
var probe: Callable = Callable()

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _visible_frame := 0
## True, solange der AKTUELLE Tooltip von der Probe (Gegner-Hover) stammt —
## sonst würde die Probe (null außerhalb von Gegnern) Control-Tooltips wegwerfen.
var _probe_shown := false


func _ready() -> void:
	instance = self
	layer = 50
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = ArtDeco.PANEL_BG
	style.border_color = Color(ArtDeco.BRASS.r, ArtDeco.BRASS.g, ArtDeco.BRASS.b, 0.9)
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	ArtDeco.add_double_frame(_panel, 3.0)  ## Deco-Rahmen auch im Tooltip
	_panel.visible = false
	_panel.z_index = 100
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 15)
	_title.add_theme_color_override("font_color", ArtDeco.BRASS)
	box.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.custom_minimum_size = Vector2(300, 0)
	_body.scroll_active = false
	box.add_child(_body)


func _process(_delta: float) -> void:
	var mouse := _panel.get_viewport().get_mouse_position()
	# Dynamische Probe (M4d: Gegner-Hover im Kampffeld) — öffnet UND schließt
	# ausschließlich selbst gestartete Tooltips (kein Konflikt mit Control-Hover).
	if probe.is_valid():
		var result = probe.call(mouse)
		if result is Dictionary:
			show_tooltip(result["title"], result["lines"])
			_probe_shown = true
		elif _probe_shown:
			hide_tooltip()
			_probe_shown = false
	if _panel.visible:
		# Folgt der Maus, geklemmt auf den Bildschirm.
		var pos := mouse + Vector2(18, 18)
		pos.x = minf(pos.x, 1280.0 - _panel.size.x - 8.0)
		pos.y = minf(pos.y, 720.0 - _panel.size.y - 8.0)
		_panel.position = pos
	_visible_frame += 1


func show_tooltip(title: String, lines: Array) -> void:
	_visible_frame = 0
	_panel.visible = true
	_title.text = title
	var bb := ""
	for line in lines:
		var text := String(line) if not (line is Dictionary) else String(line.get("text", ""))
		var color: Color = line.get("color", ArtDeco.PARCHMENT) if line is Dictionary else ArtDeco.PARCHMENT
		var hex := "%02x%02x%02x" % [int(color.r * 255.0), int(color.g * 255.0), int(color.b * 255.0)]
		bb += "[color=#%s]%s[/color]\n" % [hex, text]
	_body.text = bb


func hide_tooltip() -> void:
	_panel.visible = false


## Verknüpft ein Control mit statischen Tooltip-Zeilen.
func attach(control: Control, title: String, lines: Array) -> void:
	control.mouse_entered.connect(func():
		show_tooltip(title, lines)
		_probe_shown = false)
	control.mouse_exited.connect(func(): hide_tooltip())


## Verknüpft ein Control mit einem Zeilen-Lieferanten (dynamische Inhalte,
## z. B. Waffen-Slots, deren Tier sich durch Merges ändert).
func attach_provider(control: Control, provider: Callable) -> void:
	control.mouse_entered.connect(func():
		var data = provider.call()
		if data is Dictionary:
			show_tooltip(data["title"], data["lines"])
			_probe_shown = false)
	control.mouse_exited.connect(func(): hide_tooltip())


## Zeilen-Helfer für Waffen-Tooltips (Spec §2.3).
static func weapon_lines(weapon: WeaponData, tier: int) -> Array:
	var lines: Array = [
		{"text": "Tier %d · Schaden %.1f · %.2f/s" % [tier, weapon.damage(tier), 1.0 / weapon.cooldown(tier)], "color": ArtDeco.ION},
		{"text": "Sockel: %d" % weapon.socket_count(tier), "color": ArtDeco.MUTED},
	]
	if weapon.mechanic_text != "":
		lines.append({"text": weapon.mechanic_text, "color": ArtDeco.PARCHMENT})
	lines.append({"text": "# TODO(tags): Synergien folgen in Phase 2", "color": Color(ArtDeco.MUTED.r, ArtDeco.MUTED.g, ArtDeco.MUTED.b, 0.7)})
	return lines


## Zeilen-Helfer für Item-Tooltips (Spec §2.4).
static func item_lines(item: ItemData) -> Array:
	var lines: Array = [{"text": item.description, "color": ArtDeco.PARCHMENT}]
	lines.append({"text": "Max. %d Stapel" % item.max_stacks, "color": ArtDeco.MUTED})
	return lines
