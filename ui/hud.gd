class_name Hud
extends CanvasLayer
## signal menu_pressed — M4c: MENÜ-Button (Maus-Trigger fürs Spielmenü).
signal menu_pressed
## Geteilte HUD-Anordnung (Spec §3, HUD-Feedback): das 4:3-Kampffeld (960x720)
## sitzt zentriert bei x=160..1120 — Stats-HUD LINKS (x=8) mit den 9 additiven
## Stats in Live-Werten, Haupt-HUD RECHTS (x=1120) mit Status, Schiff,
## Ausrüstung und Aktionen. Beide Panels 152 px breit.

const PANEL_W := 152

const BRASS := Color(0.72, 0.63, 0.36)
const ION := Color(0.62, 0.85, 0.69)
const PANEL_BG := Color(0.06, 0.08, 0.06, 0.92)
const RED := Color(0.78, 0.36, 0.25)

var battlefield: Battlefield
var player: PlayerShip

var _node_label: Label
var _speed_label: Label
var _credits_label: Label
var _hull_fill: ColorRect
var _shield_fill: ColorRect
var _hull_text: Label
var _shield_text: Label
var _timer_label: Label
var _emergency_label: Label
var _slot_labels: Array = []
var _slot_fills: Array = []
var _stat_labels: Array = []
var _boss_panel: Panel
var _boss_name_label: Label
var _boss_hp_label: Label
var _boss_hull_fill: ColorRect
var _boss_shield_fill: ColorRect
var _boss_shield_bg: ColorRect

## Reihenfolge der 9 additiven Stats im rechten Stats-HUD (Spec §2.8).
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

## Kompakte Anzeige-Namen für die schmale 152-px-Säule (Lesbarkeits-Fix):
## vollwertige Begriffe laufen über den Panelrand bzw. werden abgeschnitten.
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

var _stat_rows: Array = []
var _weapon_tiles: Array = []


func _ready() -> void:
	layer = 10
	_build()
	## M4d: Tooltips erst DEFERRED verdrahten — Tooltip.instance existiert erst,
	## wenn main._ready die Tooltip-Schicht hinzugefügt hat (setup() vor add_child()).
	call_deferred("_attach_tooltips")


## M4d: Pause-sichere Tooltips an Waffen-Kacheln, Stats-Zeilen und Knoten-Label.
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
		"Werften nach Knoten 3/6/9/12/15 — Boss-Verband an Knoten %d." % RunState.NODES_PER_ZONE,
	])


func setup(p_battlefield: Battlefield, p_player: PlayerShip) -> void:
	## Nur Referenzen zuweisen — das UI selbst wird genau einmal in _ready gebaut.
	battlefield = p_battlefield
	player = p_player


func _build() -> void:
	_build_main_panel()
	_build_stats_panel()
	_build_boss_bar()


func _build_main_panel() -> void:
	## Haupt-HUD RECHTS (HUD-Feedback): Status, Schiff, Ausrüstung, Aktionen.
	var panel := Panel.new()
	panel.position = Vector2(1120, 20)
	panel.size = Vector2(PANEL_W, 680)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.7)
	style.set_border_width_all(2)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title := Label.new()
	title.text = "ION SABER"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_node_label = _label(box, 15)
	_node_label.mouse_filter = Control.MOUSE_FILTER_STOP  # Tooltip-Fläche (M4d)
	_speed_label = _label(box, 15)
	_credits_label = _label(box, 15)

	box.add_child(_spacer(6))
	_hull_text = _stat_header(box, "HÜLLE")
	_hull_fill = _bar(box, Color(0.45, 0.62, 0.47))
	_shield_text = _stat_header(box, "SCHILD")
	_shield_fill = _bar(box, Color(0.44, 0.65, 0.78))

	box.add_child(_spacer(6))
	_label_static(box, "WAFFEN", 12, true)
	for i in PlayerShip.MAX_SLOTS:
		var tile := PanelContainer.new()
		var tile_style := StyleBoxFlat.new()
		tile_style.bg_color = Color(0.09, 0.12, 0.09)
		tile_style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.4)
		tile_style.set_border_width_all(1)
		tile_style.set_content_margin_all(6)
		tile.add_theme_stylebox_override("panel", tile_style)
		_weapon_tiles.append(tile)
		var tile_box := VBoxContainer.new()
		tile_box.add_theme_constant_override("separation", 3)
		tile.add_child(tile_box)
		var name_label := Label.new()
		name_label.text = "— leer —"
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.add_theme_color_override("font_color", ION)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Lange Namen ("Schwerer Rail-Beschleuniger") sauber mit ... kürzen,
		# statt über den Kachelrand hinaus zu laufen.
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
		box.add_child(tile)
		_slot_labels.append(name_label)
		_slot_fills.append(fill)

	box.add_child(_spacer(6))
	_timer_label = _label(box, 15)
	_emergency_label = Label.new()
	_emergency_label.text = ""
	_emergency_label.add_theme_font_size_override("font_size", 12)
	_emergency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emergency_label.add_theme_color_override("font_color", RED)
	box.add_child(_emergency_label)

	box.add_child(_spacer(8))
	## M4c: Maus-Trigger fürs Spielmenü (Esc bleibt optional erhalten).
	var menu_button := Button.new()
	menu_button.text = "MENÜ (Esc)"
	menu_button.custom_minimum_size = Vector2(0, 36)
	menu_button.add_theme_font_size_override("font_size", 14)
	menu_button.pressed.connect(func(): menu_pressed.emit())
	box.add_child(menu_button)


func _build_stats_panel() -> void:
	## Stats-HUD LINKS (HUD-Feedback): die 9 additiven Stats permanent sichtbar.
	var panel := Panel.new()
	panel.position = Vector2(8, 20)
	panel.size = Vector2(PANEL_W, 400)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.7)
	style.set_border_width_all(2)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	var title := Label.new()
	title.text = "STATS"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for stat in STAT_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		## Lesbarkeits-Fix: 13 px, Kurzname ohne Clipping, klare Tabelle
		## (Name links, Wert rechts), ganze Zeile als Tooltip-Fläche (M4d).
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		var name_label := Label.new()
		name_label.text = String(STAT_SHORT[stat])
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_color", Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var value_label := Label.new()
		value_label.text = "—"
		value_label.add_theme_font_size_override("font_size", 13)
		value_label.add_theme_color_override("font_color", Color(0.85, 0.87, 0.82))
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)
		_stat_labels.append(value_label)
		_stat_rows.append(row)


## Großer Art-Deco-Bossbalken (§3): erscheint nur, solange ein Boss aktiv ist —
## oben links IM 4:3-Kampffeld (globale Koordinaten: Feld beginnt bei x=160).
func _build_boss_bar() -> void:
	_boss_panel = Panel.new()
	_boss_panel.position = Vector2(176, 16)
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
	_boss_shield_fill.color = Color(0.44, 0.65, 0.78)
	_boss_shield_bg.add_child(_boss_shield_fill)

	var hull_bg := ColorRect.new()
	hull_bg.color = Color(0.05, 0.07, 0.05)
	hull_bg.custom_minimum_size = Vector2(0, 12)
	box.add_child(hull_bg)
	_boss_hull_fill = ColorRect.new()
	_boss_hull_fill.color = Color(0.45, 0.62, 0.47)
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


func _label(parent: Control, size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.85, 0.87, 0.82))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _stat_header(parent: Control, text: String) -> Label:
	## Zeilenkopf (HÜLLE/SCHILD): Name + Live-Zahl "aktuell / max" als
	## zentrierte Gruppe über dem Balken.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	_label_static(row, text, 12)
	var value := Label.new()
	value.text = "—"
	value.add_theme_font_size_override("font_size", 12)
	value.add_theme_color_override("font_color", Color(0.85, 0.87, 0.82))
	row.add_child(value)
	return value


func _label_static(parent: Control, text: String, size: int, centered: bool = false) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


func _bar(parent: Control, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.05)
	bg.custom_minimum_size = Vector2(0, 14)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = Vector2(0, 14)
	bg.add_child(fill)
	return fill


func _process(_delta: float) -> void:
	if battlefield == null:
		return
	_node_label.text = "Knoten %d / %d" % [maxi(RunState.node_index, 1), RunState.NODES_PER_ZONE]
	_speed_label.text = "Tempo: %dx" % int(RunState.speed)
	_credits_label.text = "Credits: %d" % RunState.credits
	if player != null:
		# HUD-Geometrie-Fix: Füllbreite relativ zur tatsächlichen Balken-Breite
		# (Balken-Hintergrund streckt sich containerabhängig — feste 124 px
		# liefen über die schmaleren Waffen-Kacheln hinaus bzw. blieben zu kurz).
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
