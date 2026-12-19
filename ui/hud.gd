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
## Editor-Umbau (M6b): Die komplette Knotenstruktur lebt in scenes/ui/hud.tscn
## (Panels mit editierbaren StyleBox-SubResources, DecoDivider/DecoButton);
## dieses Skript hält nur noch Logik, dynamische Befüllung und Tooltips.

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
@onready var _node_label: Label = %NodeLabel
@onready var _debuff_label: Label = %DebuffLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _credits_label: Label = %CreditsLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _emergency_label: Label = %EmergencyLabel
## Unteres HUD
@onready var _hull_fill: ColorRect = %HullFill
@onready var _shield_fill: ColorRect = %ShieldFill
@onready var _hull_text: Label = %HullText
@onready var _shield_text: Label = %ShieldText
@onready var _stats_grid: GridContainer = %StatsGrid
@onready var _crew_box: VBoxContainer = %CrewBox
@onready var _tile_grid: GridContainer = %TileGrid
var _slot_labels: Array = []
var _slot_fills: Array = []
var _slot_icons: Array = []
var _socket_rows: Array = []      ## HBox je Kachel — Sockel-/Chip-Reihe (M5)
var _socket_sig: Array = []       ## Signatur je Kachel — Rebuild nur bei Aenderung
var _stat_labels: Array = []
@onready var _boss_panel: Panel = %BossPanel
@onready var _boss_name_label: Label = %BossNameLabel
@onready var _boss_hp_label: Label = %BossHpLabel
@onready var _boss_shield_fill: ColorRect = %BossShieldFill
@onready var _boss_shield_bg: ColorRect = %BossShieldBg
@onready var _boss_hull_fill: ColorRect = %BossHullFill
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
@onready var _chip_banner: Panel = %ChipBanner
@onready var _chip_banner_label: Label = %ChipBannerLabel
var _chip_pending_name := ""
var _chip_flash_id := 0


func _ready() -> void:
	## Messing-Doppellinien (Deco-Rahmen) auf die Szenen-Panels zeichnen.
	ArtDeco.add_double_frame($HeadStrip, 3.0)
	ArtDeco.add_double_frame($ShipPanel, 4.0)
	ArtDeco.add_double_frame($CrewPanel, 4.0)
	ArtDeco.add_double_frame($WeaponsPanel, 4.0)
	## Dynamische Listen aus der Szene einsammeln (Reihenfolge = STAT_ORDER bzw. Slot-Index).
	for cell in _stats_grid.get_children():
		_stat_rows.append(cell)
		_stat_labels.append(cell.get_node("Value"))
	for i in _crew_box.get_child_count():
		var row: HBoxContainer = _crew_box.get_child(i)
		_crew_rows.append(row)
		## 5 feste Plätze — Texte aus CrewDB (Datenquelle, Phase 3: Boni).
		var entry: Dictionary = CrewDB.entry(i)
		row.get_node("Role").text = String(entry["role"])
		row.get_node("Name").text = String(entry["name"])
		row.get_node("Bonus").text = String(entry["bonus_text"])
	for i in _tile_grid.get_child_count():
		var tile: PanelContainer = _tile_grid.get_child(i)
		_weapon_tiles.append(tile)
		_tile_styles.append(tile.get_theme_stylebox("panel"))
		_slot_icons.append(tile.get_node("TileBox/Top/Icon"))
		_slot_labels.append(tile.get_node("TileBox/Top/TextCol/Name"))
		_slot_fills.append(tile.get_node("TileBox/Top/TextCol/BarBg/Fill"))
		_socket_rows.append(tile.get_node("TileBox/SocketsRow"))
		_socket_sig.append("")
		## P2b1: Kacheln sind klickbar (Chip-Equipping), sonst reine Anzeige.
		tile.gui_input.connect(_on_tile_gui_input.bind(i))
	%MenuButton.pressed.connect(func(): menu_pressed.emit())
	## M4d: Tooltips erst DEFERRED verdrahten — Tooltip.instance existiert erst,
	## wenn main._ready die Tooltip-Schicht hinzugefügt hat (setup() vor add_child()).
	call_deferred("_attach_tooltips")


## Nur Referenzen zuweisen — die Knotenstruktur kommt aus scenes/ui/hud.tscn.
func setup(p_battlefield: Battlefield, p_player: PlayerShip) -> void:
	battlefield = p_battlefield
	player = p_player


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
		"Zone 1: %d Knoten — Auto-Kampf gegen Gegner-Staffeln." % RunState.config.nodes_per_zone,
		"Werften nach Knoten 3/8/14 — Boss-Verband an Knoten %d." % RunState.config.nodes_per_zone,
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


func _process(_delta: float) -> void:
	if battlefield == null:
		return
	_node_label.text = "Knoten %d / %d" % [maxi(RunState.node_index, 1), RunState.config.nodes_per_zone]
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
	elif RunState.node_index > RunState.config.nodes_per_zone:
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


## --- Chip-Equipping (P2b1) -------------------------------------------------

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
				var info_text: String = chip.description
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
