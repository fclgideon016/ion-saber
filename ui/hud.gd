class_name Hud
extends CanvasLayer
## signal menu_pressed — M4c: MENÜ-Button (Maus-Trigger fürs Spielmenü).
signal menu_pressed
## P2b1: Klick-Equipping — Klick auf Waffen-Kachel im Chip-Modus, Rechtsklick bricht ab.
signal weapon_tile_clicked(slot: int)
signal chip_mode_cancelled
## Pixel-Umbau (Design-Brief): schlanker KOPF-STREIFEN oben (Knoten/Sektor inkl.
## Debuff-Platzhalter, Spieltempo, Ressourcen) + unteres HUD (unteres 1/3,
## y=486..712): LINKS "Schiff & Crew" (Hülle/Schild/Energie/Moral + 5 FESTE
## Crew-Plätze ohne Drag & Drop, dazu die 9 additiven Stats kompakt), RECHTS
## "Waffen & Drohnen" (4 Waffen-Slots mit Nachlade-Status, 2 Drohnen-Slots).

## Unterer HUD-Bereich (Design-Vorgabe: unteres 1/3 = 240 px).
const HUD_TOP := 486.0
const HUD_H := 226.0

## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION
const PANEL_BG := ArtDeco.PANEL_BG
const RED := ArtDeco.DANGER

var battlefield: Battlefield
var player: PlayerShip

## Kopf-Streifen
var _node_label: Label
var _debuff_label: Label
var _speed_label: Label
var _credits_label: Label
var _timer_label: Label
var _emergency_label: Label
## Unteres HUD
var _hull_fill: ColorRect
var _shield_fill: ColorRect
var _energy_fill: ColorRect
var _morale_fill: ColorRect
var _hull_text: Label
var _shield_text: Label
var _slot_labels: Array = []
var _slot_fills: Array = []
var _stat_labels: Array = []
var _boss_panel: Panel
var _boss_name_label: Label
var _boss_hp_label: Label
var _boss_hull_fill: ColorRect
var _boss_shield_fill: ColorRect
var _boss_shield_bg: ColorRect
## Statische Tooltip-Flächen (deferred verdrahtet, M4d-Muster)
var _crew_rows: Array = []
var _drone_slots: Array = []

## Reihenfolge der 9 additiven Stats (Spec §2.8) — kompakt im linken Panel.
const STAT_ORDER: Array[StatType.Type] = [
	StatType.Type.DAMAGE,
	StatType.Type.CRIT_CHANCE,
	StatType.Type.CRIT_DAMAGE,
	StatType.Type.ATTACK_SPEED,
	StatType.Type.HULL,
	StatType.Type.SHIELD,
	StatType.Type.SHIELD_REGEN,
	StatType.Type.REFLECTOR,
	StatType.Type.HULL_REGEN,
]

## Kompakte Anzeige-Namen für die 2-spaltige Stats-Tabelle.
const STAT_SHORT := {
	StatType.Type.DAMAGE: "Schaden",
	StatType.Type.CRIT_CHANCE: "Krit-Chance",
	StatType.Type.CRIT_DAMAGE: "Krit-Schd.",
	StatType.Type.ATTACK_SPEED: "Tempo",
	StatType.Type.HULL: "Hülle",
	StatType.Type.SHIELD: "Schild",
	StatType.Type.SHIELD_REGEN: "S-Regen",
	StatType.Type.REFLECTOR: "Reflektor",
	StatType.Type.HULL_REGEN: "H-Regen",
}

## Tooltip-Texte zu den 9 Stats (M4d): kurze Wirkungs-Erklärung je Stat.
const STAT_INFO := {
	StatType.Type.DAMAGE: "Grundschaden aller Waffen — Basiswert, auf den Tier- und Prozent-Boni multiplikativ wirken.",
	StatType.Type.CRIT_CHANCE: "Chance pro Treffer auf einen kritischen Treffer (Cap 99 %).",
	StatType.Type.CRIT_DAMAGE: "Zusätzlicher Schadensbonus eines kritischen Treffers (Basis +50 %).",
	StatType.Type.ATTACK_SPEED: "Erhöht die Feuer-Geschwindigkeit aller Waffen (kürzt die Abklingzeiten).",
	StatType.Type.HULL: "Maximale Hülle des Spielerschiffs — fällt sie auf 0, endet der Run.",
	StatType.Type.SHIELD: "Maximales Schild — absorbiert Schaden VOR der Hülle und lädt zwischen Kämpfen kostenlos voll.",
	StatType.Type.SHIELD_REGEN: "Schild-Punkte pro Sekunde während des Kampfes.",
	StatType.Type.REFLECTOR: "Anteil erlittenen Schadens, der beim Treffer an die Quelle zurückgespiegelt wird.",
	StatType.Type.HULL_REGEN: "Hüllen-Punkte pro Sekunde — nur durch Items; Hülle wird ansonsten NUR in der Werft repariert.",
}

## Energie/Moral (Design-Brief): Struktur+UI OHNE EFFEKT (Nutzerbeschluss) —
## statische 100 %-Anzeigen, Mechanik-Anbindung in Phase 3.
const PLACEHOLDER_VALUE := 1.0

var _stat_rows: Array = []
var _weapon_tiles: Array = []
var _tile_styles: Array = []       ## StyleBox je Kachel — Highlight im Chip-Modus
## P2b1: Chip-Equipping-Modus (Banner + Kachel-Klicks), gesetzt von main.
var chip_mode := false
var _chip_banner: Panel
var _chip_banner_label: Label
var _chip_pending_name := ""
var _chip_flash_id := 0


func _ready() -> void:
	layer = 10
	_build()
	## M4d: Tooltips erst DEFERRED verdrahten — Tooltip.instance existiert erst,
	## wenn main._ready die Tooltip-Schicht hinzugefügt hat (setup() vor add_child()).
	call_deferred("_attach_tooltips")


## M4d: Pause-sichere Tooltips an Waffen-Kacheln, Stats-/Crew-Zeilen, Debuff.
func _attach_tooltips() -> void:
	if Tooltip.instance == null:
		return
	for i in _weapon_tiles.size():
		var idx: int = i
		Tooltip.instance.attach_provider(_weapon_tiles[idx], func():
			if player == null:
				return null
			return player.get_slot_tooltip(idx))
	for i in _stat_rows.size():
		var stat: StatType.Type = STAT_ORDER[i]
		Tooltip.instance.attach(_stat_rows[i], String(STAT_SHORT[stat]), [STAT_INFO[stat]])
	Tooltip.instance.attach(_node_label, "Knoten", [
		"Zone 1: %d Knoten — Auto-Kampf gegen Gegner-Staffeln." % RunState.NODES_PER_ZONE,
		"Werften nach Knoten 3/8/14 — Boss-Verband an Knoten %d." % RunState.NODES_PER_ZONE,
	])
	## Knoten-Debuffs (Design-Brief): Platzhalter — Mechanik in Phase 3
	## (Sternenkarte mit Knoten-Debuffs wie Ionensturm).
	Tooltip.instance.attach(_debuff_label, "Knoten-Debuff", [
		"Knoten-Debuffs (z. B. Ionensturm) folgen in Phase 3.",
		"Anbindung: Sternenkarte/Run-Navigation.",
	])
	for i in _crew_rows.size():
		var entry: Dictionary = CrewDB.entry(i)
		Tooltip.instance.attach(_crew_rows[i], "%s — %s" % [String(entry["role"]), String(entry["name"])], [
			"Fester Crew-Platz %d/5 — kein Drag & Drop (No-Go)." % (i + 1),
			"Passiver Bonus: %s (Neutral-Wert, Mechanik in Phase 3)." % String(entry["bonus_text"]),
		])
	for i in _drone_slots.size():
		Tooltip.instance.attach(_drone_slots[i], "Drohnen-Slot %d" % (i + 1), [
			"Drohnen-Bays folgen in Phase 3 — Struktur+UI ohne Effekt.",
		])


func setup(p_battlefield: Battlefield, p_player: PlayerShip) -> void:
	## Nur Referenzen zuweisen — das UI selbst wird genau einmal in _ready gebaut.
	battlefield = p_battlefield
	player = p_player


func _build() -> void:
	_build_head_strip()
	_build_bottom_hud()
	_build_boss_bar()
	_build_chip_banner()


## --- Kopf-Streifen (schlank, oben): Knoten/Debuff/Tempo/Ressourcen ----------
func _build_head_strip() -> void:
	var strip := Panel.new()
	strip.position = Vector2(0, 0)
	strip.size = Vector2(1280, 34)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.7)
	style.set_border_width_all(2)
	style.set_content_margin_all(4)
	strip.add_theme_stylebox_override("panel", style)
	add_child(strip)
	ArtDeco.add_double_frame(strip, 3.0)  ## Messing-Doppellinie (Deco-Rahmen)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -8
	row.offset_top = 4
	row.offset_bottom = -4
	strip.add_child(row)

	row.add_child(_strip_label("ION SABER", BRASS, 14))
	_node_label = _strip_label("Knoten —", ArtDeco.PARCHMENT, 13)
	_node_label.mouse_filter = Control.MOUSE_FILTER_STOP  # Tooltip-Fläche (M4d)
	row.add_child(_node_label)
	_debuff_label = _strip_label("Debuff: —", ArtDeco.MUTED, 13)
	_debuff_label.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(_debuff_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	_timer_label = _strip_label("Bereit", ArtDeco.PARCHMENT, 13)
	row.add_child(_timer_label)
	_emergency_label = _strip_label("", RED, 13)
	row.add_child(_emergency_label)
	_speed_label = _strip_label("Tempo: 1x", ION, 13)
	row.add_child(_speed_label)
	_credits_label = _strip_label("Credits: 0", ArtDeco.CREDITS, 13)
	row.add_child(_credits_label)

	var menu_button := Button.new()
	menu_button.text = "MENÜ (Esc)"
	menu_button.custom_minimum_size = Vector2(110, 24)
	ArtDeco.style_button(menu_button, 12)
	menu_button.pressed.connect(func(): menu_pressed.emit())
	row.add_child(menu_button)


func _strip_label(text: String, color: Color, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## --- Unteres HUD (1/3): links Schiff & Crew, rechts Waffen & Drohnen --------
func _build_bottom_hud() -> void:
	_build_ship_crew_panel()
	_build_weapons_panel()


func _panel_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = border
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	return style


func _build_ship_crew_panel() -> void:
	## LINKS (x=8..620): Schiffswerte + 5 feste Crew-Plätze + kompakte Stats.
	var panel := Panel.new()
	panel.position = Vector2(8, HUD_TOP)
	panel.size = Vector2(620, HUD_H)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(BRASS.r, BRASS.g, BRASS.b, 0.7)))
	add_child(panel)
	ArtDeco.add_double_frame(panel, 4.0)  ## Messing-Doppellinie (Deco-Rahmen)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_top = 6
	box.offset_right = -8
	box.offset_bottom = -6
	panel.add_child(box)

	var title := _strip_label("SCHIFF & CREW", BRASS, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(ArtDeco.deco_divider(180.0))

	## Schiffswerte + Crew nebeneinander.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	box.add_child(columns)

	## Spalte 1: Hülle / Schild / Energie / Moral.
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 2)
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(bars)
	_hull_text = _mini_header(bars, "HÜLLE")
	_hull_fill = _bar(bars, ArtDeco.HULL, 10)
	_shield_text = _mini_header(bars, "SCHILD")
	_shield_fill = _bar(bars, ArtDeco.SHIELD, 10)
	_mini_header(bars, "ENERGIE")
	_energy_fill = _bar(bars, ArtDeco.ION, 10)
	_mini_header(bars, "MORAL")
	_morale_fill = _bar(bars, ArtDeco.CRIT, 10)

	## Spalte 2: 5 FESTE Crew-Plätze (kein Drag & Drop — reine Anzeige).
	var crew := VBoxContainer.new()
	crew.add_theme_constant_override("separation", 3)
	crew.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(crew)
	for i in CrewDB.count():
		var entry: Dictionary = CrewDB.entry(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		crew.add_child(row)
		_crew_rows.append(row)
		var role := _strip_label(String(entry["role"]), BRASS, 11)
		role.custom_minimum_size = Vector2(98, 0)
		row.add_child(role)
		var name_label := _strip_label(String(entry["name"]), ArtDeco.PARCHMENT, 11)
		name_label.custom_minimum_size = Vector2(70, 0)
		row.add_child(name_label)
		var bonus := _strip_label(String(entry["bonus_text"]), ArtDeco.MUTED, 11)
		row.add_child(bonus)

	## Kompakte 2-spaltige Stats-Tabelle (Tooltips erhalten, M4d).
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 0)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	for stat in STAT_ORDER:
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 6)
		row2.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(row2)
		var name_label := Label.new()
		name_label.text = String(STAT_SHORT[stat])
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.add_theme_color_override("font_color", Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(name_label)
		var value_label := Label.new()
		value_label.text = "—"
		value_label.add_theme_font_size_override("font_size", 11)
		value_label.add_theme_color_override("font_color", ArtDeco.PARCHMENT)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row2.add_child(value_label)
		_stat_labels.append(value_label)
		_stat_rows.append(row2)


func _build_weapons_panel() -> void:
	## RECHTS (x=644..1272): Waffen-Slots (Nachlade-Status) + Drohnen-Slots.
	var panel := Panel.new()
	panel.position = Vector2(644, HUD_TOP)
	panel.size = Vector2(628, HUD_H)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(BRASS.r, BRASS.g, BRASS.b, 0.7)))
	add_child(panel)
	ArtDeco.add_double_frame(panel, 4.0)  ## Messing-Doppellinie (Deco-Rahmen)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_top = 6
	box.offset_right = -8
	box.offset_bottom = -6
	panel.add_child(box)

	var title := _strip_label("WAFFEN & DROHNEN", BRASS, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(ArtDeco.deco_divider(180.0))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	box.add_child(columns)

	## 4 Waffen-Kacheln (2x2-Raster) mit Nachlade-Balken — klickbar im
	## Chip-Modus (P2b1), Tooltips M4d.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(grid)
	for i in PlayerShip.MAX_SLOTS:
		var tile := PanelContainer.new()
		var tile_style := StyleBoxFlat.new()
		tile_style.bg_color = Color(0.09, 0.12, 0.09)
		tile_style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.4)
		tile_style.set_border_width_all(1)
		tile_style.set_content_margin_all(6)
		tile.add_theme_stylebox_override("panel", tile_style)
		_weapon_tiles.append(tile)
		_tile_styles.append(tile_style)
		## P2b1: Kacheln sind klickbar (Chip-Equipping), sonst reine Anzeige.
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.gui_input.connect(_on_tile_gui_input.bind(i))
		var tile_box := VBoxContainer.new()
		tile_box.add_theme_constant_override("separation", 3)
		tile.add_child(tile_box)
		var name_label := Label.new()
		name_label.text = "— leer —"
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.add_theme_color_override("font_color", ION)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Lange Namen sauber mit ... kürzen, statt über den Kachelrand zu laufen.
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.clip_text = true
		tile_box.add_child(name_label)
		var bar_bg := ColorRect.new()
		bar_bg.color = Color(0.05, 0.07, 0.05)
		bar_bg.custom_minimum_size = Vector2(0, 5)
		tile_box.add_child(bar_bg)
		var fill := ColorRect.new()
		fill.color = BRASS
		fill.size = Vector2(0, 5)
		bar_bg.add_child(fill)
		grid.add_child(tile)
		_slot_labels.append(name_label)
		_slot_fills.append(fill)

	## Drohnen-Slots (Design-Brief): 2 feste Slots, Struktur+UI ohne Effekt
	## (Nutzerbeschluss) — Drohnen-Mechanik in Phase 3.
	var drones := VBoxContainer.new()
	drones.add_theme_constant_override("separation", 6)
	drones.custom_minimum_size = Vector2(175, 0)
	columns.add_child(drones)
	var drone_title := _strip_label("DROHNEN", Color(BRASS.r, BRASS.g, BRASS.b, 0.8), 11)
	drone_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drones.add_child(drone_title)
	for d in 2:
		var slot := PanelContainer.new()
		var slot_style := StyleBoxFlat.new()
		slot_style.bg_color = Color(0.09, 0.12, 0.09)
		slot_style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.4)
		slot_style.set_border_width_all(1)
		slot_style.set_content_margin_all(6)
		slot.add_theme_stylebox_override("panel", slot_style)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		drones.add_child(slot)
		_drone_slots.append(slot)
		var slot_box := HBoxContainer.new()
		slot_box.add_theme_constant_override("separation", 8)
		slot.add_child(slot_box)
		var icon := TextureRect.new()
		icon.texture = preload("res://assets/sprites/drone_icon.png")
		icon.custom_minimum_size = Vector2(24, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot_box.add_child(icon)
		var text := VBoxContainer.new()
		slot_box.add_child(text)
		var name_label := Label.new()
		name_label.text = "Drohne %d" % (d + 1)
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.add_theme_color_override("font_color", ArtDeco.PARCHMENT)
		text.add_child(name_label)
		var state := Label.new()
		state.text = "— leer (Phase 3) —"
		state.add_theme_font_size_override("font_size", 10)
		state.add_theme_color_override("font_color", ArtDeco.MUTED)
		text.add_child(state)


## Kompakter Zeilenkopf (Name + Live-Zahl) über einem Mini-Balken.
func _mini_header(parent: Control, text: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var head := Label.new()
	head.text = text
	head.add_theme_font_size_override("font_size", 11)
	head.add_theme_color_override("font_color", Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
	row.add_child(head)
	var value := Label.new()
	value.text = "—"
	value.add_theme_font_size_override("font_size", 11)
	value.add_theme_color_override("font_color", ArtDeco.PARCHMENT)
	row.add_child(value)
	return value


func _bar(parent: Control, color: Color, height: int) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.05)
	bg.custom_minimum_size = Vector2(0, height)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = Vector2(0, height)
	bg.add_child(fill)
	return fill


## Großer Art-Deco-Bossbalken (§3): erscheint nur, solange ein Boss aktiv ist —
## oben links unter dem Kopf-Streifen.
func _build_boss_bar() -> void:
	_boss_panel = Panel.new()
	_boss_panel.position = Vector2(176, 44)
	_boss_panel.size = Vector2(440, 58)
	_boss_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = Color(RED.r, RED.g, RED.b, 0.8)
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	_boss_panel.add_theme_stylebox_override("panel", style)
	add_child(_boss_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	_boss_name_label = Label.new()
	_boss_name_label.add_theme_font_size_override("font_size", 14)
	_boss_name_label.add_theme_color_override("font_color", RED)
	_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_boss_name_label)
	_boss_hp_label = Label.new()
	_boss_hp_label.add_theme_font_size_override("font_size", 14)
	_boss_hp_label.add_theme_color_override("font_color", Color(0.85, 0.87, 0.82))
	head.add_child(_boss_hp_label)

	_boss_shield_bg = ColorRect.new()
	_boss_shield_bg.color = Color(0.05, 0.07, 0.05)
	_boss_shield_bg.custom_minimum_size = Vector2(0, 6)
	box.add_child(_boss_shield_bg)
	_boss_shield_fill = ColorRect.new()
	_boss_shield_fill.color = ArtDeco.SHIELD
	_boss_shield_bg.add_child(_boss_shield_fill)

	var hull_bg := ColorRect.new()
	hull_bg.color = Color(0.05, 0.07, 0.05)
	hull_bg.custom_minimum_size = Vector2(0, 12)
	box.add_child(hull_bg)
	_boss_hull_fill = ColorRect.new()
	_boss_hull_fill.color = ArtDeco.HULL
	hull_bg.add_child(_boss_hull_fill)


func _update_boss_bar() -> void:
	var boss := battlefield.boss
	var show := boss != null and is_instance_valid(boss) and not boss.dead and battlefield.battle_active
	_boss_panel.visible = show
	if not show:
		return
	_boss_name_label.text = String(boss.data.display_name)
	_boss_hp_label.text = "%d / %d" % [int(round(boss.hull)), int(round(boss.max_hull))]
	var inner_w := _boss_panel.size.x - 20.0  # Panelbreite - 2x8 Rand - 2x2 Rahmen
	_boss_shield_bg.visible = boss.max_shield > 0.0
	if boss.max_shield > 0.0:
		_boss_shield_fill.size.x = inner_w * clampf(boss.shield / boss.max_shield, 0.0, 1.0)
	_boss_hull_fill.size.x = inner_w * clampf(boss.hull / boss.max_hull, 0.0, 1.0)


## Live-Wert eines Stats, formatiert nach seiner Einheit (Spec §2.8).
func _stat_text(stat: StatType.Type) -> String:
	var value := RunState.get_stat(stat)
	match stat:
		StatType.Type.SHIELD_REGEN, StatType.Type.HULL_REGEN:
			return "%.1f /s" % value
		StatType.Type.HULL, StatType.Type.SHIELD:
			return "%d" % int(round(value))
		_:
			return "%d %%" % int(round(value))


func _process(_delta: float) -> void:
	if battlefield == null:
		return
	_node_label.text = "Knoten %d / %d" % [maxi(RunState.node_index, 1), RunState.NODES_PER_ZONE]
	_speed_label.text = "Tempo: %dx" % int(RunState.speed)
	_credits_label.text = "Credits: %d" % RunState.credits
	if player != null:
		# Füllbreite relativ zur tatsächlichen Balken-Breite (containerabhängig).
		var bar_w: float = maxf(_hull_fill.get_parent().size.x, 1.0)
		_hull_fill.size.x = bar_w * clampf(player.hull / maxf(player.max_hull, 1.0), 0.0, 1.0)
		_shield_fill.size.x = bar_w * clampf(player.shield / maxf(player.max_shield, 1.0), 0.0, 1.0)
		_hull_text.text = "%d / %d" % [int(round(player.hull)), int(round(player.max_hull))]
		_shield_text.text = "%d / %d" % [int(round(player.shield)), int(round(player.max_shield))]
		## Energie/Moral: Struktur+UI ohne Effekt — statisch voll (Phase 3).
		_energy_fill.size.x = bar_w * PLACEHOLDER_VALUE
		_morale_fill.size.x = bar_w * PLACEHOLDER_VALUE
		var infos := player.get_slot_info()
		for i in _slot_labels.size():
			var info: Dictionary = infos[i]
			var label: Label = _slot_labels[i]
			var fill: ColorRect = _slot_fills[i]
			if info["tier"] == 0:
				label.text = "— leer —"
				label.add_theme_color_override("font_color", Color(0.5, 0.52, 0.48))
				fill.size.x = 0.0
			else:
				label.text = "%s T%d" % [info["name"], info["tier"]]
				label.add_theme_color_override("font_color", ION)
				fill.size.x = maxf(fill.get_parent().size.x, 1.0) * float(info["frac"])
	if battlefield.battle_active:
		_timer_label.text = "Kampf: %.0f s" % battlefield.battle_time
	elif RunState.node_index > RunState.NODES_PER_ZONE:
		_timer_label.text = "Zone gesichert"
	else:
		_timer_label.text = "Bereit"
	if battlefield.emergency_active:
		_emergency_label.text = "NOTFALL +%d%%" % int((battlefield.emergency_mult - 1.0) * 100.0)
		_emergency_label.visible = fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.6
	else:
		_emergency_label.visible = false
	for i in _stat_labels.size():
		var label: Label = _stat_labels[i]
		label.text = _stat_text(STAT_ORDER[i])
	_update_boss_bar()


## --- Chip-Equipping (P2b1) -------------------------------------------------

## Banner über dem Kampffeld: leitet den Klick-Equipping-Modus an.
func _build_chip_banner() -> void:
	_chip_banner = Panel.new()
	_chip_banner.position = Vector2(380, 50)
	_chip_banner.size = Vector2(520, 46)
	_chip_banner.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = Color(ION.r, ION.g, ION.b, 0.8)
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	_chip_banner.add_theme_stylebox_override("panel", style)
	add_child(_chip_banner)
	_chip_banner_label = Label.new()
	_chip_banner_label.add_theme_font_size_override("font_size", 14)
	_chip_banner_label.add_theme_color_override("font_color", ION)
	_chip_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chip_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chip_banner_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chip_banner.add_child(_chip_banner_label)


## Chip-Modus betreten (nach Chip-Wahl im Picker): Banner + freie Sockel
## hervorheben (Randfarbe ION statt gedämpftem Messing — kein Glow, Spec §3).
func enter_chip_mode(chip_name: String) -> void:
	chip_mode = true
	_chip_pending_name = chip_name
	_chip_banner_label.text = "CHIP BESTÜCKEN: %s — Waffen-Kachel anklicken · Rechtsklick = Abbrechen" % chip_name
	_chip_banner_label.add_theme_color_override("font_color", ION)
	_chip_banner.visible = true
	_refresh_tile_highlights()


## Chip-Modus verlassen (eingesteckt, abgebrochen oder Run-Ende).
func exit_chip_mode() -> void:
	chip_mode = false
	_chip_pending_name = ""
	_chip_banner.visible = false
	for i in _tile_styles.size():
		var style: StyleBoxFlat = _tile_styles[i]
		style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.4)


func _refresh_tile_highlights() -> void:
	for i in _weapon_tiles.size():
		var style: StyleBoxFlat = _tile_styles[i]
		var free: bool = player != null and player.slot_has_free_socket(i)
		style.border_color = ION if free else Color(BRASS.r, BRASS.g, BRASS.b, 0.4)


## Klick auf Waffen-Kachel: Linksklick wählt den Slot (nur im Chip-Modus),
## Rechtsklick bricht das Equipping ab (fixierter P2b1-Beschluss).
func _on_tile_gui_input(event: InputEvent, slot: int) -> void:
	if not chip_mode or not (event is InputEventMouseButton) or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		weapon_tile_clicked.emit(slot)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		chip_mode_cancelled.emit()


## Feedback bei ungültiger Kachel: Auswahl bleibt bestehen (fixierter Beschluss).
func flash_socket_reject(slot: int) -> void:
	if player == null:
		return
	var infos := player.get_slot_info()
	var empty: bool = slot < 0 or slot >= infos.size() or int(infos[slot]["tier"]) == 0
	if empty:
		_flash("LEERER SLOT — keine Waffe zum Bestücken", RED)
	else:
		_flash("SOCKEL VOLL — Kachel mit freiem Sockel wählen", RED)


## Kurzzeit-Feedback im Banner (ignoriert time_scale — auch bei 4x lesbar).
func _flash(msg: String, color: Color) -> void:
	_chip_flash_id += 1
	var id := _chip_flash_id
	_chip_banner_label.text = msg
	_chip_banner_label.add_theme_color_override("font_color", color)
	var timer := get_tree().create_timer(1.4, true, false, true)
	timer.timeout.connect(func():
		if id == _chip_flash_id and chip_mode:
			_chip_banner_label.text = "CHIP BESTÜCKEN: %s — Waffen-Kachel anklicken · Rechtsklick = Abbrechen" % _chip_pending_name
			_chip_banner_label.add_theme_color_override("font_color", ION))
