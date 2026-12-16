class_name Hud
extends CanvasLayer
## signal menu_pressed — M4c: MENÜ-Button (Maus-Trigger fürs Spielmenü).
signal menu_pressed
## P2b1: Klick-Equipping — Klick auf Waffen-Kachel im Chip-Modus, Rechtsklick bricht ab.
signal weapon_tile_clicked(slot: int)
signal chip_mode_cancelled
## M5: Klick auf einen eingesteckten Chip (Sockel-Reihe an der Kachel) —
## Abnahme ins Inventar (Nutzerbeschluss: kostenlos, 6 Slots, im Spielmenue).
signal chip_remove_requested(slot_index: int, chip_index: int)
## Pixel-Umbau (Design-Brief): schlanker KOPF-STREIFEN oben (Knoten/Sektor inkl.
## Debuff-Platzhalter, Spieltempo, Ressourcen) + unteres HUD (unteres 1/3,
## y=486..712): LINKS "Schiff & Crew" (Hülle/Schild + 5 FESTE Crew-Plätze ohne
## Drag & Drop, dazu die 9 additiven Stats kompakt), RECHTS "Waffen" (4
## Waffen-Slots mit Nachlade-Status).
## Energie-/Moral-Balken und Drohnen-Slots auf Nutzerbeschluss ENTFERNT
## (Platzersparnis); Rückkehr in Phase 3 zusammen mit der Mechanik.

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
var _hull_text: Label
var _shield_text: Label
var _slot_labels: Array = []
var _slot_fills: Array = []
var _slot_icons: Array = []
var _socket_rows: Array = []      ## HBox je Kachel — Sockel-/Chip-Reihe (M5)
var _socket_sig: Array = []       ## Signatur je Kachel — Rebuild nur bei Aenderung
var _stat_labels: Array = []
var _boss_panel: Panel
var _boss_name_label: Label
var _boss_hp_label: Label
var _boss_hull_fill: ColorRect
var _boss_shield_fill: ColorRect
var _boss_shield_bg: ColorRect
## Statische Tooltip-Flächen (deferred verdrahtet, M4d-Muster)
var _crew_rows: Array = []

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

## Waffen-Icons (Pixel-Piktogramme aus tools/gen_sprites.py) je Waffen-ID —
## angezeigt in den Waffen-Kacheln (Nearest-Neighbor, Anzeige 2x = 40x28).
const WEAPON_ICONS := {
	&"bogen_emitter": preload("res://assets/sprites/weapon_bogen_emitter.png"),
	&"impuls_repeater": preload("res://assets/sprites/weapon_impuls_repeater.png"),
	&"phasen_lanze": preload("res://assets/sprites/weapon_phasen_lanze.png"),
	&"rail_beschleuniger": preload("res://assets/sprites/weapon_rail_beschleuniger.png"),
	&"siphon_pulsar": preload("res://assets/sprites/weapon_siphon_pulsar.png"),
	&"streusalven_werfer": preload("res://assets/sprites/weapon_streusalven_werfer.png"),
	&"taktischer_taktgeber": preload("res://assets/sprites/weapon_taktischer_taktgeber.png"),
}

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

## M5: Stat-Symbole (Pixel-Icons aus tools/gen_sprites.py) fuer die linke
## Stats-Tabelle — geometrische Art-Deco-Formen, Funktionsfarbe = Bedeutung.
const STAT_ICONS := {
	StatType.Type.DAMAGE: preload("res://assets/sprites/stat_schaden.png"),
	StatType.Type.CRIT_CHANCE: preload("res://assets/sprites/stat_krit_chance.png"),
	StatType.Type.CRIT_DAMAGE: preload("res://assets/sprites/stat_krit_schaden.png"),
	StatType.Type.ATTACK_SPEED: preload("res://assets/sprites/stat_tempo.png"),
	StatType.Type.HULL: preload("res://assets/sprites/stat_huelle.png"),
	StatType.Type.SHIELD: preload("res://assets/sprites/stat_schild.png"),
	StatType.Type.SHIELD_REGEN: preload("res://assets/sprites/stat_s_regen.png"),
	StatType.Type.REFLECTOR: preload("res://assets/sprites/stat_reflektor.png"),
	StatType.Type.HULL_REGEN: preload("res://assets/sprites/stat_h_regen.png"),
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
	_build_ship_panel()
	_build_crew_panel()
	_build_weapons_panel()


func _panel_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = border
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	return style


func _build_ship_panel() -> void:
	## LINKS (x=8..418): Huelle/Schild + 9 Stats mit Pixel-Symbolen (M5).
	var panel := Panel.new()
	panel.position = Vector2(8, HUD_TOP)
	panel.size = Vector2(410, HUD_H)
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

	var title := _strip_label("SCHIFF", BRASS, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(ArtDeco.deco_divider(160.0))

	## Huelle + Schild nebeneinander (kompakt, mit Live-Zahlen).
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 16)
	box.add_child(bars)
	var hull_col := VBoxContainer.new()
	hull_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hull_col.add_theme_constant_override("separation", 2)
	bars.add_child(hull_col)
	_hull_text = _mini_header(hull_col, "HÜLLE")
	_hull_fill = _bar(hull_col, ArtDeco.HULL, 10)
	var shield_col := VBoxContainer.new()
	shield_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_col.add_theme_constant_override("separation", 2)
	bars.add_child(shield_col)
	_shield_text = _mini_header(shield_col, "SCHILD")
	_shield_fill = _bar(shield_col, ArtDeco.SHIELD, 10)

	## Stats-Tabelle: 3 Spalten x 3 Zeilen, je Zelle Symbol + Name + Wert (M5).
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	for stat in STAT_ORDER:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 5)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(cell)
		var icon := TextureRect.new()
		icon.texture = STAT_ICONS[stat]
		icon.custom_minimum_size = Vector2(16, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cell.add_child(icon)
		var name_label := Label.new()
		name_label.text = String(STAT_SHORT[stat])
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.add_theme_color_override("font_color", Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(name_label)
		var value_label := Label.new()
		value_label.text = "—"
		value_label.add_theme_font_size_override("font_size", 11)
		value_label.add_theme_color_override("font_color", ArtDeco.PARCHMENT)
		cell.add_child(value_label)
		_stat_labels.append(value_label)
		_stat_rows.append(cell)


func _build_crew_panel() -> void:
	## MITTE (x=426..746): die 5 FESTEN Crew-Plaetze (kein Drag & Drop).
	var panel := Panel.new()
	panel.position = Vector2(426, HUD_TOP)
	panel.size = Vector2(320, HUD_H)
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

	var title := _strip_label("CREW", BRASS, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(ArtDeco.deco_divider(140.0))

	## 5 feste Plaetze — reine Anzeige (Nutzerbeschluss, Phase 3: Boni).
	var crew := VBoxContainer.new()
	crew.add_theme_constant_override("separation", 6)
	crew.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(crew)
	for i in CrewDB.count():
		var entry: Dictionary = CrewDB.entry(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		crew.add_child(row)
		_crew_rows.append(row)
		var role := _strip_label(String(entry["role"]), BRASS, 11)
		role.custom_minimum_size = Vector2(96, 0)
		row.add_child(role)
		var name_label := _strip_label(String(entry["name"]), ArtDeco.PARCHMENT, 11)
		name_label.custom_minimum_size = Vector2(64, 0)
		row.add_child(name_label)
		var bonus := _strip_label(String(entry["bonus_text"]), ArtDeco.MUTED, 11)
		row.add_child(bonus)


func _build_weapons_panel() -> void:
	## RECHTS (x=754..1272): 4 Waffen-Slots (Nachlade-Status) + Sockel-/Chip-
	## Reihe je Kachel (M5) — Chips anklicken = Abnahme ins Inventar.
	var panel := Panel.new()
	panel.position = Vector2(754, HUD_TOP)
	panel.size = Vector2(518, HUD_H)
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

	var title := _strip_label("WAFFEN", BRASS, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(ArtDeco.deco_divider(180.0))

	## 4 Waffen-Kacheln (2x2-Raster, volle Panelbreite) mit Nachlade-Balken —
	## klickbar im Chip-Modus (P2b1), Tooltips M4d.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	for i in PlayerShip.MAX_SLOTS:
		var tile := PanelContainer.new()
		var tile_style := StyleBoxFlat.new()
		tile_style.bg_color = Color(0.09, 0.12, 0.09)
		tile_style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.4)
		tile_style.set_border_width_all(1)
		tile_style.set_content_margin_all(6)
		tile.add_theme_stylebox_override("panel", tile_style)
		tile.custom_minimum_size = Vector2(0, 78)
		## EXPAND_FILL: GridContainer verteilt Extra-Breite nur an Spalten,
		## deren Kacheln expandieren — ohne das bleiben die Kacheln schmal.
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_weapon_tiles.append(tile)
		_tile_styles.append(tile_style)
		## P2b1: Kacheln sind klickbar (Chip-Equipping), sonst reine Anzeige.
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.gui_input.connect(_on_tile_gui_input.bind(i))
		var tile_box := VBoxContainer.new()
		tile_box.add_theme_constant_override("separation", 4)
		tile.add_child(tile_box)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		tile_box.add_child(top)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(40, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.visible = false
		top.add_child(icon)
		_slot_icons.append(icon)
		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_col.add_theme_constant_override("separation", 3)
		top.add_child(text_col)
		var name_label := Label.new()
		name_label.text = "— leer —"
		name_label.add_theme_font_size_override("font_size", 14)
		name_label.add_theme_color_override("font_color", ION)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Lange Namen sauber mit ... kürzen, statt über den Kachelrand zu laufen.
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.clip_text = true
		text_col.add_child(name_label)
		var bar_bg := ColorRect.new()
		bar_bg.color = Color(0.05, 0.07, 0.05)
		bar_bg.custom_minimum_size = Vector2(0, 5)
		text_col.add_child(bar_bg)
		var fill := ColorRect.new()
		fill.color = BRASS
		fill.size = Vector2(0, 5)
		bar_bg.add_child(fill)
		var sockets_row := HBoxContainer.new()
		sockets_row.add_theme_constant_override("separation", 4)
		tile_box.add_child(sockets_row)
		_socket_rows.append(sockets_row)
		_socket_sig.append("")
		grid.add_child(tile)
		_slot_labels.append(name_label)
		_slot_fills.append(fill)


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
		var infos := player.get_slot_info()
		for i in _slot_labels.size():
			var info: Dictionary = infos[i]
			var label: Label = _slot_labels[i]
			var fill: ColorRect = _slot_fills[i]
			var icon: TextureRect = _slot_icons[i]
			if info["tier"] == 0:
				label.text = "— leer —"
				label.add_theme_color_override("font_color", Color(0.5, 0.52, 0.48))
				fill.size.x = 0.0
				icon.visible = false
			else:
				label.text = "%s T%d" % [info["name"], info["tier"]]
				label.add_theme_color_override("font_color", ION)
				fill.size.x = maxf(fill.get_parent().size.x, 1.0) * float(info["frac"])
				icon.texture = WEAPON_ICONS.get(info["id"])
				icon.visible = icon.texture != null
			var sig := "%d:" % int(info["sockets"])
			for chip_id in info["chips"]:
				sig += "%s|" % String(chip_id)
			if _socket_sig[i] != sig:
				_socket_sig[i] = sig
				_rebuild_socket_row(i, int(info["sockets"]), info["chips"])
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


## M5: Sockel-Reihe einer Kachel neu aufbauen — leere Sockel als Rauten,
## belegte als Chip-Icon (klickbar = Abnahme ins Inventar, Nutzerbeschluss).
func _rebuild_socket_row(slot_index: int, sockets_total: int, chips: Array) -> void:
	var row: HBoxContainer = _socket_rows[slot_index]
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for s in sockets_total:
		if s < chips.size():
			var chip_id: StringName = chips[s]
			var chip_tr := TextureRect.new()
			chip_tr.texture = ArtDeco.CHIP_ICONS.get(chip_id)
			chip_tr.custom_minimum_size = Vector2(18, 18)
			chip_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			chip_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			chip_tr.mouse_filter = Control.MOUSE_FILTER_STOP
			chip_tr.gui_input.connect(_on_chip_gui_input.bind(slot_index, s))
			row.add_child(chip_tr)
			var chip: ChipData = ChipsDB.get_by_id(chip_id)
			if chip != null and Tooltip.instance != null:
				var title: String = chip.display_name
				var info_text: String = chip.mechanic_text
				Tooltip.instance.attach_provider(chip_tr, func():
					return {"title": title, "lines": [
						{"text": info_text, "color": ArtDeco.PARCHMENT},
						{"text": "Klick: Chip abnehmen (Inventar, kostenlos)", "color": ArtDeco.MUTED},
					]})
		else:
			var socket_tr := TextureRect.new()
			socket_tr.texture = ArtDeco.SOCKET_TEXTURE
			socket_tr.custom_minimum_size = Vector2(14, 14)
			socket_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			socket_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			socket_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(socket_tr)


## M5: Klick auf einen belegten Sockel — Signal an main (Abnahme ins Inventar).
func _on_chip_gui_input(event: InputEvent, slot_index: int, chip_index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		chip_remove_requested.emit(slot_index, chip_index)


## Oeffentliches Banner-Feedback (Inventar voll etc.).
func flash_message(msg: String, color: Color) -> void:
	_flash(msg, color)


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
