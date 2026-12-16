class_name ArtDeco
extends RefCounted
## Zentrales Art-Déco-Theme (Stil-Umbau): Palette, Rahmenstile und
## geometrische Zeichenhelfer an EINEM Ort — alle Screens und Kampfdarstellungen
## bedienen sich ausschließlich hier, damit der Stil projektweit konsistent
## bleibt. Rein VISUELL: keine Mechanik, kein Balancing, keine Daten.
##
## Stil-Regeln: scharfe Vektor-/Polygon-Formen, starke Symmetrie, harte
## Hell-Dunkel-Kontraste, keine Blur/Glow-Shader — Tiefe kommt aus
## mehrschichtigen Flächen, harten Schattierungen und feinen Messing-Linien.

## ---- Palette ---------------------------------------------------------------
const BG_DEEP := Color("0d1410")        ## tiefes Dunkelgrün (Grundfläche)
const GUNMETAL := Color("232a2e")       ## dunkles Gunmetal (Rümpfe, Panels)
const SLATE := Color("39424a")          ## mattes Schiefergrau (Decks, Flächen)
const BRASS := Color("c8a856")          ## poliertes Messing (Rahmen, Akzente)

## M5: Chip-Icons je Chip-ID (Pixel-Piktogramme aus tools/gen_sprites.py) —
## fuer Waffen-Kacheln (Sockel-Reihe) und Inventar-Slots im Spielmenue.
const CHIP_ICONS := {
	&"brecher_chip": preload("res://assets/sprites/chip_brecher.png"),
	&"kaskaden_chip": preload("res://assets/sprites/chip_kaskaden.png"),
	&"krit_chip": preload("res://assets/sprites/chip_krit.png"),
	&"kryo_chip": preload("res://assets/sprites/chip_kryo.png"),
	&"resonanz_chip": preload("res://assets/sprites/chip_resonanz.png"),
	&"saug_chip": preload("res://assets/sprites/chip_saug.png"),
	&"splitter_chip": preload("res://assets/sprites/chip_splitter.png"),
	&"turbo_chip": preload("res://assets/sprites/chip_turbo.png"),
}
## Leerer Sockel (Raute) fuer die Sockel-Reihe an den Kacheln.
const SOCKET_TEXTURE := preload("res://assets/sprites/socket_icon.png")
const BRASS_DIM := Color("9e7e38")      ## verblasstes Messing (Sekundärlinien)
const PARCHMENT := Color("d9ddd2")      ## helle Schrift/Fläche
const PANEL_BG := Color(0.086, 0.114, 0.106, 0.94)  ## Panel-Grundfläche
const CARD_BG := Color(0.11, 0.145, 0.135, 0.98)    ## Karten-Grundfläche
const DIM := Color(0.02, 0.035, 0.025, 0.92)        ## Verdunkelungs-Overlays

## Funktionsfarben (kontraststark auf den dunklen Flächen):
const HULL := Color("79b184")           ## Hülle (Grün)
const SHIELD := Color("6fb6d8")         ## Schild (Cyan-Blau)
const ION := Color("8fe6a3")            ## Energie-/Ionenschaden
const KINETIC := Color("d88a5a")        ## kinetischer Schaden
const CRIT := Color("ffd97a")           ## Krit-Treffer
const CREDITS := Color("e8c76a")        ## Credits (Gold)
const DANGER := Color("d95f45")         ## Warnungen/Niederlage
const MUTED := Color("9aa098")          ## sekundäre Schrift

## ---- Rahmen- & Panelstile ---------------------------------------------------

static func panel_style(bg: Color = PANEL_BG, border: Color = BRASS_DIM, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(12)
	return style


static func card_style(border: Color = Color(BRASS.r, BRASS.g, BRASS.b, 0.7)) -> StyleBoxFlat:
	var style := panel_style(CARD_BG, border, 1)
	style.set_content_margin_all(10)
	return style


## Messing-Doppellinie mit gestuften Ecken (Art-Déco-Rahmenwerk):
## Außenlinie dunkles Messing/Gunmetal, klarer Abstand, innen feinere hellere
## Gold-Linie — an den Ecken über Treppenstufen (Ziggurat-Absätze) verbunden,
## Eck-Medallions (kleine Rauten) auf den Stufen-Knicken. Zusätzlich
## Flächenschichtung: der Bereich zwischen Panel-Rand und Innenlinie wird
## leicht heller gefüllt (Rahmenband), das Innenfeld bleibt dunkel.
## Gezeichnet wird per panel.draw-Signal AUF dem Panel selbst — damit liegt
## der Rahmen immer UNTER dem Content und überlebt jedes Resize sauber.
## Das Panel braucht Platz >= 12 px Rand. Typ Control: Panel UND
## PanelContainer (z. B. Werft-Karten) nutzen denselben Rahmen.
static func add_double_frame(panel: Control, inset: float = 3.0) -> void:
	if panel.has_meta("deco_frame"):
		return  ## Rahmen ist pro Panel nur 1x attached
	panel.set_meta("deco_frame", true)
	panel.draw.connect(_draw_deco_frame.bind(panel, inset))


static func _draw_deco_frame(panel: Control, inset: float) -> void:
	var rect := Rect2(Vector2.ZERO, panel.size).grow(-inset)
	if rect.size.x < 16.0 or rect.size.y < 16.0:
		return  ## zu klein für Ornamentik — schlicht weglassen
	var s := _step_size(rect, inset + 2.0)
	var outer := _stepped_outline(rect, s)
	var inner_rect := rect.grow(-(s + 3.0))
	var inner := _stepped_outline(inner_rect, s * 0.6)
	## Flächenschichtung: helleres Rahmenband, dunkles Innenfeld.
	var bg := Color(0, 0, 0, 0)
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		sb = panel.get_theme_stylebox("normal") as StyleBoxFlat  ## Button-Karten
	if sb != null:
		bg = sb.bg_color
		var band := bg.lightened(0.10)
		panel.draw_colored_polygon(outer, band)
		panel.draw_colored_polygon(inner, bg)
	## Außenlinie (dunkel, kräftig) + Innenlinie (fein, hell).
	var closed_outer := outer.duplicate()
	closed_outer.append(outer[0])
	panel.draw_polyline(closed_outer, Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.9), 2.0)
	var closed_inner := inner.duplicate()
	closed_inner.append(inner[0])
	panel.draw_polyline(closed_inner, Color(BRASS.r, BRASS.g, BRASS.b, 0.75), 1.0)
	## Eck-Medallions (kleine Rauten) auf den Stufen-Knicken.
	for sign_x in [1.0, -1.0]:
		for sign_y in [1.0, -1.0]:
			var c := rect.get_center()
			var elbow := Vector2(
				c.x + sign_x * (rect.size.x * 0.5 - s * 0.6),
				c.y + sign_y * (rect.size.y * 0.5 - s * 0.6),
			)
			_medallion(panel, elbow, 2.2)


## Stufenbreite klemmen: 4 Stufen müssen in die kürzeste Seite passen.
static func _step_size(rect: Rect2, wanted: float) -> float:
	var max_s := minf(rect.size.x, rect.size.y) / 6.0
	return clampf(wanted, 2.0, max_s)


## Geschlossene Kontur eines Rechtecks mit Treppenstufen an allen 4 Ecken
## (Ziggurat-Absatz: 2 Stufen je Ecke, Schrittweite s).
static func _stepped_outline(rect: Rect2, s: float) -> PackedVector2Array:
	var x := rect.position.x
	var y := rect.position.y
	var r := rect.end
	return PackedVector2Array([
		## Oberkante (nach TL-Stufe) — im Uhrzeigersinn.
		Vector2(x + 2 * s, y), Vector2(r.x - 2 * s, y),
		## TR-Stufe.
		Vector2(r.x - 2 * s, y + s), Vector2(r.x - s, y + s),
		Vector2(r.x - s, y + 2 * s), Vector2(r.x, y + 2 * s),
		## Rechte Kante + BR-Stufe.
		Vector2(r.x, r.y - 2 * s), Vector2(r.x - s, r.y - 2 * s),
		Vector2(r.x - s, r.y - s), Vector2(r.x - 2 * s, r.y - s),
		Vector2(r.x - 2 * s, r.y),
		## Unterkante + BL-Stufe.
		Vector2(x + 2 * s, r.y), Vector2(x + 2 * s, r.y - s),
		Vector2(x + s, r.y - s), Vector2(x + s, r.y - 2 * s),
		Vector2(x, r.y - 2 * s),
		## Linke Kante hoch + TL-Stufe (Schluss zum Startpunkt).
		Vector2(x, y + 2 * s), Vector2(x + s, y + 2 * s),
		Vector2(x + s, y + s), Vector2(x + 2 * s, y + s),
	])


## Geometrischer Ornament-Trenner: Linie — Rauten-Medallion mit kurzen
## Strahlen — Linie, Dreiecks-Abschlüsse an den Enden. Für VBox-/HBox-
## Container (SIZE_SHRINK_CENTER, feste Dicke).
static func deco_divider(length: float, horizontal: bool = true) -> Control:
	var div := Control.new()
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horizontal:
		div.custom_minimum_size = Vector2(length, 10)
		div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		div.custom_minimum_size = Vector2(10, length)
		div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div.draw.connect(_draw_divider.bind(div, horizontal))
	return div


static func _draw_divider(div: Control, horizontal: bool) -> void:
	var half := (div.size.x if horizontal else div.size.y) * 0.5
	var c := Vector2(half, div.size.y * 0.5) if horizontal else Vector2(div.size.x * 0.5, half)
	var dim := Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.85)
	var bright := Color(BRASS.r, BRASS.g, BRASS.b, 0.9)
	var line_a := 6.0
	var line_b := half - 8.0
	if line_b > line_a:
		if horizontal:
			div.draw_line(Vector2(line_a, c.y), Vector2(line_b, c.y), dim, 1.0)
			div.draw_line(Vector2(div.size.x - line_b, c.y), Vector2(div.size.x - line_a, c.y), dim, 1.0)
		else:
			div.draw_line(Vector2(c.x, line_a), Vector2(c.x, line_b), dim, 1.0)
			div.draw_line(Vector2(c.x, div.size.y - line_b), Vector2(c.x, div.size.y - line_a), dim, 1.0)
	## Dreiecks-Abschlüsse an den Enden (nach außen spitz).
	if horizontal:
		div.draw_colored_polygon(PackedVector2Array([
			Vector2(0, c.y - 3), Vector2(0, c.y + 3), Vector2(5, c.y),
		]), dim)
		div.draw_colored_polygon(PackedVector2Array([
			Vector2(div.size.x, c.y - 3), Vector2(div.size.x, c.y + 3), Vector2(div.size.x - 5, c.y),
		]), dim)
	## Medallion + kurze Diagonal-Strahlen (Sunburst-Andeutung).
	_medallion(div, c, 3.2, bright)
	for i in 4:
		var dir := Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i))
		div.draw_line(c + dir * 4.5, c + dir * 7.5, Color(BRASS.r, BRASS.g, BRASS.b, 0.55), 1.0)


## Einheitlicher Button im Art-Déco-Look: StyleBox liefert nur die
## Flächenschichtung (Zustands-Hintergründe), die gestufte Messing-Doppel-
## kontur zeichnet ein zustandsabhängiger Rahmen (normal/hover/pressed/
## disabled — harte Kontraste, keine weichen Übergänge).
static func style_button(button: Button, font_size: int = 14) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", BRASS)
	button.add_theme_color_override("font_pressed_color", BRASS_DIM)
	button.add_theme_color_override("font_disabled_color", MUTED)
	var normal := panel_style(Color(0.12, 0.155, 0.145), Color(0, 0, 0, 0), 0)
	var hover := panel_style(Color(0.16, 0.2, 0.185), Color(0, 0, 0, 0), 0)
	var pressed := panel_style(Color(0.07, 0.09, 0.085), Color(0, 0, 0, 0), 0)
	var disabled := panel_style(Color(0.09, 0.11, 0.105), Color(0, 0, 0, 0), 0)
	for entry in [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", disabled], ["focus", StyleBoxEmpty.new()]]:
		button.add_theme_stylebox_override(entry[0], entry[1])
	if not button.has_meta("deco_frame"):
		button.set_meta("deco_frame", true)
		button.draw.connect(_draw_button_frame.bind(button))


## Gestufte Doppelkontur des Buttons, Farben je Zustand (bei jedem Redraw
## frisch gelesen — Hover/Pressed/Disabled triggern selbst Redraws).
static func _draw_button_frame(button: Button) -> void:
	var rect := Rect2(Vector2.ZERO, button.size).grow(-2.0)
	if rect.size.x < 12.0 or rect.size.y < 12.0:
		return
	var outer_col := Color(BRASS.r, BRASS.g, BRASS.b, 0.55)
	if button.disabled:
		outer_col = Color(MUTED.r, MUTED.g, MUTED.b, 0.35)
	elif button.is_pressed():
		outer_col = BRASS_DIM
	elif button.is_hovered():
		outer_col = BRASS
	var s := _step_size(rect, 2.5)
	var outer := _stepped_outline(rect, s)
	var inner := _stepped_outline(rect.grow(-3.0), s * 0.6)
	var closed := outer.duplicate()
	closed.append(outer[0])
	button.draw_polyline(closed, outer_col, 1.5)
	var closed_in := inner.duplicate()
	closed_in.append(inner[0])
	button.draw_polyline(closed_in, Color(outer_col.r, outer_col.g, outer_col.b, outer_col.a * 0.55), 1.0)


## ---- Zeichenhelfer (Kampf) --------------------------------------------------

## Geschlossene Silhouette aus EINER Symmetrie-Hälfte. mirror_x=true spiegelt
## an der vertikalen Achse (Spieler: Bug oben), sonst an der horizontalen
## (Gegner: Bug links). Erster/letzter Punkt müssen auf der Achse liegen.
static func _full_outline(half_points: Array, mirror_x: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in half_points:
		pts.append(p)
	for i in range(half_points.size() - 2, 0, -1):
		var p: Vector2 = half_points[i]
		pts.append(Vector2(-p.x, p.y) if mirror_x else Vector2(p.x, -p.y))
	return pts


## Hilfs-Polygone: Versatz / Skalierung / gespiegelte Konturhälfte.
static func _poly_offset(pts: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + off)
	return out


static func _poly_scale(pts: PackedVector2Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p * s)
	return out


static func _mirror_half(half_points: Array, mirror_x: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in half_points:
		var v: Vector2 = p
		out.append(Vector2(-v.x, v.y) if mirror_x else Vector2(v.x, -v.y))
	return out


## Gestufter Deco-Rumpf mit Flächenschichtung (Volumen ohne Blur/Glow):
## 1) dunkler Grund (bleibt als Schattenkante unten/rechts sichtbar, weil die
## Basis versetzt gezeichnet wird), 2) Gunmetal-Basis, 3) Schiefer-Deck,
## 4) hellerer Kern, 5) Messing-Doppelkontur, 6) harte Licht-/Schattenkante
## je Rumpfseite (Lichtquelle oben links).
static func _deco_hull(ci: CanvasItem, half_points: Array, mirror_x: bool,
		deck_scale: float = 0.52, core_scale: float = 0.30) -> void:
	var outline := _full_outline(half_points, mirror_x)
	var lift := Vector2(-0.9, -0.9) if mirror_x else Vector2(0.0, -0.9)
	ci.draw_colored_polygon(outline, GUNMETAL.darkened(0.42))
	ci.draw_colored_polygon(_poly_offset(outline, lift), GUNMETAL)
	ci.draw_colored_polygon(_poly_scale(outline, deck_scale), SLATE)
	if core_scale > 0.0:
		ci.draw_colored_polygon(_poly_scale(outline, core_scale), SLATE.lightened(0.10))
	var closed := outline.duplicate()
	closed.append(outline[0])
	ci.draw_polyline(closed, BRASS_DIM, 1.0)
	ci.draw_polyline(closed, Color(BRASS.r, BRASS.g, BRASS.b, 0.5), 1.0)
	## Harte Kanten: beleuchtete Rumpfseite hell, Gegenseite dunkel.
	var half_pts := PackedVector2Array()
	for p in half_points:
		half_pts.append(p)
	var mirror_pts := _mirror_half(half_points, mirror_x)
	var light_pts := mirror_pts if mirror_x else half_pts
	var shadow_pts := half_pts if mirror_x else mirror_pts
	ci.draw_polyline(shadow_pts, Color(0, 0, 0, 0.35), 1.0)
	ci.draw_polyline(light_pts, Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, 0.22), 1.0)


## Triebwerksdüse: dunkles Gehäuse + Messingrand + heller Energiekern.
static func _engine(ci: CanvasItem, housing: Rect2, glow: Color = ION) -> void:
	ci.draw_rect(housing, Color(0.04, 0.06, 0.055, 0.98))
	ci.draw_rect(housing, Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.7), false, 1.0)
	ci.draw_rect(housing.grow(-1.0), Color(glow.r, glow.g, glow.b, 0.85))


## Geschützturm: Rohr nach vorn + dunkles Gehäuse + Messing-Doppelrand.
static func _turret(ci: CanvasItem, housing: Rect2, barrel: Rect2) -> void:
	ci.draw_rect(barrel, Color(0.16, 0.2, 0.19))
	ci.draw_rect(barrel, Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.8), false, 1.0)
	ci.draw_rect(housing, Color(0.05, 0.07, 0.065, 0.95))
	ci.draw_rect(housing, BRASS_DIM, false, 1.0)
	ci.draw_rect(housing.grow(-1.0), Color(BRASS.r, BRASS.g, BRASS.b, 0.35), false, 1.0)


## Zierleiste als dünne Messing-Linie zwischen zwei Punkten.
static func _trim_line(ci: CanvasItem, from: Vector2, to: Vector2, alpha: float = 0.7) -> void:
	ci.draw_line(from, to, Color(BRASS.r, BRASS.g, BRASS.b, alpha), 0.8)


## Kleines Rauten-Medallion (Sunburst-Kern).
static func _medallion(ci: CanvasItem, pos: Vector2, r: float, color: Color = BRASS) -> void:
	ci.draw_colored_polygon(PackedVector2Array([
		pos + Vector2(0, -r), pos + Vector2(r, 0), pos + Vector2(0, r), pos + Vector2(-r, 0),
	]), color)


## Vierstrahliger Stern (Muzzle-/Einschlag-Flash, hart kantig).
static func draw_star(ci: CanvasItem, size: float, color: Color, points: int = 4) -> void:
	var outer := PackedVector2Array()
	var inner_r := size * 0.38
	for i in points * 2:
		var ang := TAU * float(i) / float(points * 2) - PI * 0.5
		var r := size if i % 2 == 0 else inner_r
		outer.append(Vector2.from_angle(ang) * r)
	ci.draw_colored_polygon(outer, color)


## Sechseck-Ring (Schild-Barrieren, konzentrische Effekt-Ringe).
static func draw_hex_ring(ci: CanvasItem, pos: Vector2, radius: float, color: Color, width: float = 1.0) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(pos + Vector2.from_angle(TAU * float(i) / 6.0 + PI / 6.0) * radius)
	pts.append(pts[0])
	ci.draw_polyline(pts, color, width)


## ---- Schiffe (Vektor-Silhouetten in lokalen Textur-Koordinaten) -------------
## WICHTIG: Die Schiffe werden in denselben Rahmenmaßen gezeichnet wie die
## früheren Pixel-Texturen — Hitboxen (texture.get_size() × Skalierung) bleiben
## dadurch exakt unverändert.

## Spielerkreuzer, Rahmen 36x22 (lokal -18..18 / -11..11), Bug nach OBEN,
## spiegelsymmetrisch zur Vertikalen. Klare Anatomie: Bug-Spitze mit
## Medallion, Brückenaufbau, geschwungene Deco-Flügel mit Zierleisten,
## Rumpfheck mit 3 Triebwerksdüsen. 4 Waffen-Aufnahmen (2 Flügel, 2 Heck)
## zeichnet draw_player_weapon_sockets je nach Besetzung.
static func draw_player_cruiser(ci: CanvasItem) -> void:
	var half := [
		Vector2(0, -11),      ## Bugspitze
		Vector2(2.6, -6.8),   ## Bug-Keilkante
		Vector2(2.6, -3.8),   ## Rumpf-Einzug
		Vector2(7.5, -3.0),   ## Flügelansatz (schräg)
		Vector2(14.5, 1.2),   ## Flügelvorderkante
		Vector2(16.0, 4.2),   ## Flügelspitze
		Vector2(16.0, 6.2),   ## Flügelaußenkante
		Vector2(8.5, 6.8),    ## Flügelhinterkante
		Vector2(5.6, 7.6),    ## zurück zum Rumpf
		Vector2(5.6, 9.0),    ## Rumpfheck-Stufe
		Vector2(2.9, 9.4),
		Vector2(2.9, 10.6),   ## Heckabschluss
		Vector2(0, 10.6),
	]
	_deco_hull(ci, half, true, 0.5, 0.28)
	## Mittel-Spine (Bug bis Heck) + Bug-Medallion.
	ci.draw_rect(Rect2(-0.7, -7.5, 1.4, 17.0), Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
	_medallion(ci, Vector2(0, -4.8), 2.0)
	## Brückenaufbau (helle Fläche, dunkle Kontur).
	ci.draw_rect(Rect2(-2.0, -1.6, 4.0, 3.4), SLATE.lightened(0.14))
	ci.draw_rect(Rect2(-2.0, -1.6, 4.0, 3.4), Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.8), false, 1.0)
	## Flügel-Zierleisten (parallel zur Vorder-/Hinterkante).
	_trim_line(ci, Vector2(8.5, -2.2), Vector2(13.6, 1.2), 0.6)
	_trim_line(ci, Vector2(13.2, 4.8), Vector2(9.2, 5.9), 0.45)
	_trim_line(ci, Vector2(-8.5, -2.2), Vector2(-13.6, 1.2), 0.6)
	_trim_line(ci, Vector2(-13.2, 4.8), Vector2(-9.2, 5.9), 0.45)
	## Triebwerke: 3 Düsen am Heck (dunkel + ION-Kern).
	_engine(ci, Rect2(-2.5, 9.7, 0.9, 0.9))
	_engine(ci, Rect2(-0.45, 9.7, 0.9, 0.9))
	_engine(ci, Rect2(1.6, 9.7, 0.9, 0.9))


## 4 Waffen-Aufnahmen des Spielers (Slot 0/1 Flügel, 2/3 Heck) — rein visuell:
## besetzte Slots leuchten ION-grün, leere bleiben dunkel mit gedimmtem Rand.
static func draw_player_weapon_sockets(ci: CanvasItem, occupied: Array) -> void:
	var spots := [
		Rect2(9.6, 2.2, 3.0, 2.4),    ## Slot 0: Flügel steuerbord
		Rect2(-12.6, 2.2, 3.0, 2.4),  ## Slot 1: Flügel backbord
		Rect2(2.6, 7.4, 2.8, 1.6),    ## Slot 2: Heck steuerbord
		Rect2(-5.4, 7.4, 2.8, 1.6),   ## Slot 3: Heck backbord
	]
	for i in spots.size():
		var r: Rect2 = spots[i]
		var occ: bool = i < occupied.size() and bool(occupied[i])
		ci.draw_rect(r, Color(0.05, 0.07, 0.065, 0.95))
		var border := BRASS_DIM if occ else Color(MUTED.r, MUTED.g, MUTED.b, 0.4)
		ci.draw_rect(r, border, false, 1.0)
		ci.draw_rect(r.grow(-0.8), ION if occ else Color(SLATE.r, SLATE.g, SLATE.b, 0.9))


## Gegnerschiffe, Bug nach LINKS (zum Spieler), spiegelsymmetrisch zur
## Horizontalen — jeder Typ mit klarer Anatomie (Bug, Rumpf, Flügel/Streben,
## Heck-Triebwerke) und unverwechselbaren Waffen-/Ausstattungs-Merkmalen.
static func draw_enemy(ci: CanvasItem, id: StringName) -> void:
	match id:
		&"schrott_drohne":
			## Rahmen 14x10 — kompakter Keil: Bug-Spitze, Cockpit, Heck-Düse,
			## zwei Antennen-Streben.
			_deco_hull(ci, [
				Vector2(-7, 0), Vector2(-4.2, -1.7), Vector2(-1.2, -1.9),
				Vector2(0.8, -3.4), Vector2(3.8, -3.2), Vector2(6.3, -1.7), Vector2(7, 0),
			], false, 0.45, 0.26)
			_medallion(ci, Vector2(-4.6, 0), 1.0, BRASS_DIM)
			_trim_line(ci, Vector2(-5.5, 0), Vector2(4.5, 0), 0.5)
			_trim_line(ci, Vector2(0.8, -3.4), Vector2(2.4, -4.6), 0.55)
			_trim_line(ci, Vector2(0.8, 3.4), Vector2(2.4, 4.6), 0.55)
			_engine(ci, Rect2(6.0, -1.2, 1.0, 2.4))
		&"korsaren_fregatte":
			## Rahmen 18x12 — zweistufige Flügel, Bug-Kanone, 2 Heck-Düsen.
			_deco_hull(ci, [
				Vector2(-9, 0), Vector2(-6.2, -1.9), Vector2(-2.6, -2.1),
				Vector2(-2.6, -3.8), Vector2(1.8, -3.5), Vector2(6.2, -2.5),
				Vector2(8.5, -1.6), Vector2(9, 0),
			], false, 0.46, 0.26)
			_turret(ci, Rect2(-6.4, -0.6, 2.2, 1.2), Rect2(-8.9, -0.3, 2.5, 0.6))
			_medallion(ci, Vector2(-3.2, 0), 1.3)
			_trim_line(ci, Vector2(-1.0, 0), Vector2(6.0, 0), 0.55)
			_trim_line(ci, Vector2(1.8, -3.5), Vector2(3.4, -5.0), 0.55)
			_trim_line(ci, Vector2(1.8, 3.5), Vector2(3.4, 5.0), 0.55)
			_engine(ci, Rect2(7.6, -2.7, 1.2, 1.9))
			_engine(ci, Rect2(7.6, 0.8, 1.2, 1.9))
		&"schild_korvette":
			## Rahmen 18x13 — hexagonale Grundform, Schild-Ring, Projektoren
			## oben/unten, Bug-Emitter.
			_deco_hull(ci, [
				Vector2(-9, 0), Vector2(-6.8, -2.8), Vector2(-2.8, -3.6),
				Vector2(2.8, -3.6), Vector2(6.8, -2.8), Vector2(8.6, -1.3), Vector2(9, 0),
			], false, 0.48, 0.28)
			draw_hex_ring(ci, Vector2(0.5, 0), 5.2, Color(SHIELD.r, SHIELD.g, SHIELD.b, 0.55), 0.8)
			_medallion(ci, Vector2(0.5, 0), 1.5, SHIELD)
			_medallion(ci, Vector2(-7.4, 0), 1.1, Color(SHIELD.r, SHIELD.g, SHIELD.b, 0.85))
			ci.draw_rect(Rect2(-0.2, -4.7, 1.4, 1.2), BRASS_DIM)
			ci.draw_rect(Rect2(-0.2, 3.5, 1.4, 1.2), BRASS_DIM)
			_engine(ci, Rect2(7.7, -1.8, 1.2, 3.6))
		&"artillerie_kreuzer":
			## Rahmen 24x14 — schwerer Rumpf, 2 schwere Türme mit langen Rohren,
			## Brücke, 2 Heck-Düsen.
			_deco_hull(ci, [
				Vector2(-12, 0), Vector2(-8.8, -2.7), Vector2(-4.8, -2.9),
				Vector2(-4.8, -4.8), Vector2(1.6, -4.4), Vector2(7.2, -3.1),
				Vector2(11.2, -2.0), Vector2(12, 0),
			], false, 0.5, 0.3)
			_turret(ci, Rect2(-8.2, -1.5, 2.8, 3.0), Rect2(-11.8, -0.35, 3.6, 0.7))
			_turret(ci, Rect2(-3.0, -1.5, 2.8, 3.0), Rect2(-6.6, -0.35, 3.6, 0.7))
			_medallion(ci, Vector2(3.6, 0), 1.7)
			_trim_line(ci, Vector2(5.5, 0), Vector2(9.5, 0), 0.5)
			_trim_line(ci, Vector2(1.6, -4.4), Vector2(5.0, -6.0), 0.5)
			_trim_line(ci, Vector2(1.6, 4.4), Vector2(5.0, 6.0), 0.5)
			_engine(ci, Rect2(10.4, -3.4, 1.4, 2.6))
			_engine(ci, Rect2(10.4, 0.8, 1.4, 2.6))
		&"overlord_kreuzer":
			## Rahmen 44x28 — Boss: langer Bug mit Sunburst, 3 schwere Türme,
			## versetzter Brückenaufbau, gestufte Flügel, 3 Heck-Düsen.
			_deco_hull(ci, [
				Vector2(-22, 0), Vector2(-18.5, -3.2), Vector2(-13.0, -3.8),
				Vector2(-13.0, -7.2), Vector2(-5.0, -6.8), Vector2(1.0, -4.6),
				Vector2(13.5, -4.6), Vector2(17.5, -8.0), Vector2(20.4, -8.0),
				Vector2(21.6, -3.0), Vector2(22, 0),
			], false, 0.5, 0.3)
			## Sunburst am Bug: Rautenkern + 8 Strahlen.
			_medallion(ci, Vector2(-17.0, 0), 2.2)
			for i in 8:
				var dir := Vector2.from_angle(TAU * float(i) / 8.0)
				ci.draw_line(Vector2(-17.0, 0) + dir * 2.8, Vector2(-17.0, 0) + dir * 4.8, Color(BRASS.r, BRASS.g, BRASS.b, 0.7), 0.7)
			## 3 schwere Türme (Rohre nach vorn/links).
			_turret(ci, Rect2(-15.0, -1.8, 3.0, 3.6), Rect2(-18.2, -0.4, 3.2, 0.8))
			_turret(ci, Rect2(-9.6, -1.8, 3.0, 3.6), Rect2(-12.8, -0.4, 3.2, 0.8))
			_turret(ci, Rect2(-4.2, -1.8, 3.0, 3.6), Rect2(-7.4, -0.4, 3.2, 0.8))
			## Brückenaufbau (versetzt nach achtern) + Turm-Medallion.
			ci.draw_rect(Rect2(7.8, -2.8, 6.0, 5.6), SLATE.lightened(0.12))
			ci.draw_rect(Rect2(7.8, -2.8, 6.0, 5.6), Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.8), false, 1.0)
			_medallion(ci, Vector2(10.8, 0), 1.8)
			## Flügel-Zierleisten entlang der Stufenkanten.
			_trim_line(ci, Vector2(-13.0, -7.2), Vector2(-5.0, -6.8), 0.6)
			_trim_line(ci, Vector2(-13.0, 7.2), Vector2(-5.0, 6.8), 0.6)
			_trim_line(ci, Vector2(13.5, -4.6), Vector2(17.5, -8.0), 0.5)
			_trim_line(ci, Vector2(13.5, 4.6), Vector2(17.5, 8.0), 0.5)
			## Triebwerke: 3 Düsen am Heck.
			_engine(ci, Rect2(18.8, -4.6, 1.8, 3.2))
			_engine(ci, Rect2(18.8, -0.9, 1.8, 1.8))
			_engine(ci, Rect2(18.8, 1.4, 1.8, 3.2))
		_:
			draw_enemy(ci, &"schrott_drohne")


## Rahmenmaße je Gegnertyp — identisch zu den früheren Pixel-Texturen
## (Hitbox-Erhalt). TODO(tags): bei neuen Gegnertypen hier ergänzen.
static func enemy_frame_size(id: StringName) -> Vector2i:
	match id:
		&"schrott_drohne":
			return Vector2i(14, 10)
		&"korsaren_fregatte":
			return Vector2i(18, 12)
		&"schild_korvette":
			return Vector2i(18, 13)
		&"artillerie_kreuzer":
			return Vector2i(24, 14)
		&"overlord_kreuzer":
			return Vector2i(44, 28)
		_:
			return Vector2i(14, 10)


## Unsichtbares Platzhalter-Bild in exakt den früheren Texturmaßen — die
## Sprite2D-Hitboxen (texture.get_size()) bleiben identisch, gezeichnet wird
## stattdessen per _draw() als Vektor.
static func transparent_texture(size: Vector2i) -> ImageTexture:
	var img := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


## ---- Projektil (lokale Achse +X = Flugrichtung, Rotation sitzt am Node) -----
static func draw_projectile(ci: CanvasItem, from_player: bool) -> void:
	var col := ION if from_player else KINETIC
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(4.5, 0), Vector2(0, 1.6), Vector2(-4.5, 0), Vector2(0, -1.6),
	]), col)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(2.0, 0), Vector2(0, 0.7), Vector2(-2.0, 0), Vector2(0, -0.7),
	]), Color(1, 1, 1, 0.85))


## ---- Kampffeld-Hintergrund --------------------------------------------------
## Dunkler, ruhiger Weltraum: geometrische Sternkarte (Rauten/Kreuze),
## konzentrische Radar-Zirkel, dezente Sunburst-Strahlen und Messing-Doppel-
## rahmen mit gestuften Eck-Ornamenten. Deterministisch (fester Seed).
class Backdrop:
	extends Node2D
	## Pixel-Umbau: Feld füllt die OBEREN 2/3 des Bildschirms (1280x480);
	## das untere HUD (1280x240) liegt auf CanvasLayer 10.
	const FIELD := Vector2(1280, 480)

	var _stars: Array = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20250214
		for i in 90:
			_stars.append({
				"pos": Vector2(rng.randf_range(24, FIELD.x - 24), rng.randf_range(24, FIELD.y - 24)),
				"r": rng.randf_range(1.0, 2.4),
				"kind": rng.randi_range(0, 2),
				"a": rng.randf_range(0.25, 0.7),
			})

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, FIELD), BG_DEEP)
		## Mehrschichtige Flächen: große, dunkle Deco-Stufen als Tiefe.
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, 320), Vector2(1280, 280), Vector2(1280, 480), Vector2(0, 480),
		]), Color(GUNMETAL.r, GUNMETAL.g, GUNMETAL.b, 0.35))
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, 0), Vector2(300, 0), Vector2(0, 200),
		]), Color(GUNMETAL.r, GUNMETAL.g, GUNMETAL.b, 0.28))
		draw_colored_polygon(PackedVector2Array([
			Vector2(1280, 480), Vector2(1000, 480), Vector2(1280, 300),
		]), Color(GUNMETAL.r, GUNMETAL.g, GUNMETAL.b, 0.28))
		## Konzentrische Radar-Zirkel um die Spielerposition (Seitenansicht).
		for r in [90.0, 170.0, 260.0, 360.0]:
			draw_arc(Vector2(150, 300), r, 0.0, TAU, 64, Color(BRASS.r, BRASS.g, BRASS.b, 0.05), 1.0)
		## Sunburst-Strahlen aus den oberen Ecken (dezente Messing-Linien).
		for i in 7:
			var ang := PI * (0.12 + 0.13 * float(i))
			draw_line(Vector2(0, 0), Vector2.from_angle(ang) * 480.0, Color(BRASS.r, BRASS.g, BRASS.b, 0.06), 1.0)
			draw_line(Vector2(1280, 0), Vector2(1280, 0) + Vector2.from_angle(PI - ang) * 480.0, Color(BRASS.r, BRASS.g, BRASS.b, 0.06), 1.0)
		## Geometrische Sternkarte: Rauten, Plus- und Kreuzmarken.
		for star in _stars:
			var pos: Vector2 = star["pos"]
			var r: float = star["r"]
			var a: float = star["a"]
			match int(star["kind"]):
				0:
					draw_colored_polygon(PackedVector2Array([
						pos + Vector2(0, -r), pos + Vector2(r, 0), pos + Vector2(0, r), pos + Vector2(-r, 0),
					]), Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, a))
				1:
					draw_line(pos + Vector2(-r * 2, 0), pos + Vector2(r * 2, 0), Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, a * 0.8), 1.0)
					draw_line(pos + Vector2(0, -r * 2), pos + Vector2(0, r * 2), Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, a * 0.8), 1.0)
				_:
					draw_rect(Rect2(pos - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), Color(SLATE.r, SLATE.g, SLATE.b, a))
		## Messing-Doppelrahmen + gestufte Eck-Ornamente.
		draw_rect(Rect2(6, 6, FIELD.x - 12, FIELD.y - 12), Color(BRASS.r, BRASS.g, BRASS.b, 0.4), false, 2.0)
		draw_rect(Rect2(11, 11, FIELD.x - 22, FIELD.y - 22), Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.5), false, 1.0)
		for corner in [Vector2(6, 6), Vector2(FIELD.x - 6, 6), Vector2(6, FIELD.y - 6), Vector2(FIELD.x - 6, FIELD.y - 6)]:
			var sx := 1.0 if corner.x < FIELD.x * 0.5 else -1.0
			var sy := 1.0 if corner.y < FIELD.y * 0.5 else -1.0
			for step in 3:
				var off := 6.0 + float(step) * 5.0
				draw_rect(Rect2(corner.x + sx * off - (2.0 if sx > 0 else 0.0), corner.y + sy * off - (2.0 if sy > 0 else 0.0), 2.0, 2.0), Color(BRASS.r, BRASS.g, BRASS.b, 0.7 - 0.15 * float(step)))
