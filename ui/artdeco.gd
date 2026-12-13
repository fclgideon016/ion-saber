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


## Messing-Doppellinie: fügt einem Panel eine dekorative Innenlinie hinzu
## (gestufter Rahmen-Effekt ohne Shader). Das Panel braucht Platz >= 8 px Rand.
## Typ Control (statt Panel): PanelContainer-Karten (z. B. Werft-Angebote)
## nutzen denselben Rahmen.
static func add_double_frame(panel: Control, inset: float = 3.0) -> void:
	var inner := Panel.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = inset
	inner.offset_top = inset
	inner.offset_right = -inset
	inner.offset_bottom = -inset
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.35)
	style.set_border_width_all(1)
	inner.add_theme_stylebox_override("panel", style)
	panel.add_child(inner)


## Einheitlicher Button im Art-Déco-Look (Messing-Rahmen, harte Zustände).
static func style_button(button: Button, font_size: int = 14) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", BRASS)
	button.add_theme_color_override("font_pressed_color", BRASS_DIM)
	button.add_theme_color_override("font_disabled_color", MUTED)
	var normal := panel_style(Color(0.12, 0.155, 0.145), Color(BRASS.r, BRASS.g, BRASS.b, 0.55), 1)
	var hover := panel_style(Color(0.16, 0.2, 0.185), BRASS, 1)
	var pressed := panel_style(Color(0.07, 0.09, 0.085), BRASS_DIM, 1)
	var disabled := panel_style(Color(0.09, 0.11, 0.105), Color(BRASS_DIM.r, BRASS_DIM.g, BRASS_DIM.b, 0.35), 1)
	for entry in [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", disabled], ["focus", StyleBoxEmpty.new()]]:
		button.add_theme_stylebox_override(entry[0], entry[1])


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


## Gestufter Deco-Rumpf: Grundfläche + eingezogenes Deck + Messing-Kontur.
static func _deco_hull(ci: CanvasItem, outline: PackedVector2Array, deck_scale: float = 0.5) -> void:
	var hull_col := GUNMETAL
	var deck := PackedVector2Array()
	for p in outline:
		deck.append(p * deck_scale)
	ci.draw_colored_polygon(outline, hull_col)
	ci.draw_colored_polygon(deck, SLATE)
	var closed := outline.duplicate()
	closed.append(outline[0])
	ci.draw_polyline(closed, BRASS_DIM, 1.0)
	ci.draw_polyline(closed, Color(BRASS.r, BRASS.g, BRASS.b, 0.55), 1.0)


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
## spiegelsymmetrisch: gestufte Deco-Flügel, Messing-Zierleisten, Bug-Spitze.
static func draw_player_cruiser(ci: CanvasItem) -> void:
	var half := [
		Vector2(0, -11), Vector2(2.5, -8), Vector2(2.5, -4.5), Vector2(6, -3.5),
		Vector2(8.5, -1.5), Vector2(8.5, 2.5), Vector2(5, 4.5), Vector2(5, 7.5),
		Vector2(2.5, 7.5), Vector2(2.5, 10), Vector2(0, 10),
	]
	_deco_hull(ci, _full_outline(half, true), 0.52)
	## Geschütz-Aufnahmen auf den Flügelstufen (Messing-Nubs).
	for x in [-6.5, 6.5]:
		ci.draw_rect(Rect2(x - 1.0, -1.0, 2.0, 3.0), BRASS)
	## Mittelspine + Bug-Medallion.
	ci.draw_rect(Rect2(-0.75, -7.0, 1.5, 16.0), Color(BRASS.r, BRASS.g, BRASS.b, 0.8))
	_medallion(ci, Vector2(0, -2.5), 1.8)
	## Triebwerksbalken am Heck.
	ci.draw_rect(Rect2(-3.0, 9.6, 6.0, 1.2), BRASS_DIM)


## Gegnerschiffe, Bug nach LINKS (zum Spieler), spiegel symmetrisch zur
## Horizontalen — jeder Typ mit unverwechselbarem gestuftem Umriss.
static func draw_enemy(ci: CanvasItem, id: StringName) -> void:
	match id:
		&"schrott_drohne":
			## Rahmen 14x10 — kompakter Keil mit einer Stufe.
			_deco_hull(ci, _full_outline([
				Vector2(-7, 0), Vector2(-5, -1.5), Vector2(-1, -1.5), Vector2(-1, -2.8),
				Vector2(3, -2.2), Vector2(6.5, -1.2), Vector2(7, 0),
			], false), 0.42)
			_medallion(ci, Vector2(-4.5, 0), 1.0, BRASS_DIM)
		&"korsaren_fregatte":
			## Rahmen 18x12 — zweistufige Flügel, Messing-Decklinie.
			_deco_hull(ci, _full_outline([
				Vector2(-9, 0), Vector2(-6.5, -2), Vector2(-3, -2), Vector2(-3, -4),
				Vector2(2, -3.5), Vector2(5, -1.8), Vector2(8.5, -1.8), Vector2(9, 0),
			], false), 0.45)
			ci.draw_rect(Rect2(-6.0, -0.4, 13.0, 0.8), Color(BRASS.r, BRASS.g, BRASS.b, 0.7))
			_medallion(ci, Vector2(-5.5, 0), 1.2)
		&"schild_korvette":
			## Rahmen 18x13 — hexagonale Grundform (Schildträger).
			_deco_hull(ci, _full_outline([
				Vector2(-9, 0), Vector2(-6, -2.5), Vector2(-2, -3.2), Vector2(3, -3.2),
				Vector2(7, -2.2), Vector2(9, 0),
			], false), 0.45)
			draw_hex_ring(ci, Vector2(0.5, 0), 6.4, Color(SHIELD.r, SHIELD.g, SHIELD.b, 0.5), 0.8)
			_medallion(ci, Vector2(0.5, 0), 1.4, SHIELD)
		&"artillerie_kreuzer":
			## Rahmen 24x14 — schwerer Rumpf, Geschütztürme auf dem Deck.
			_deco_hull(ci, _full_outline([
				Vector2(-12, 0), Vector2(-9, -2.5), Vector2(-5, -2.5), Vector2(-5, -4.5),
				Vector2(1, -4), Vector2(5, -2), Vector2(11, -2), Vector2(12, 0),
			], false), 0.48)
			for x in [-6.0, 0.5, 7.0]:
				ci.draw_rect(Rect2(x - 1.2, -6.2, 2.4, 2.0), BRASS)
			ci.draw_rect(Rect2(-10.0, -0.4, 20.0, 0.8), Color(BRASS.r, BRASS.g, BRASS.b, 0.6))
		&"overlord_kreuzer":
			## Rahmen 44x28 — Boss: gestufter Hochaufbau, Sunburst-Heck, Doppellinien.
			_deco_hull(ci, _full_outline([
				Vector2(-22, 0), Vector2(-17, -4), Vector2(-10, -4), Vector2(-10, -7.5),
				Vector2(-2, -7), Vector2(4, -4), Vector2(15, -4), Vector2(19, -8),
				Vector2(21.5, -8), Vector2(22, 0),
			], false), 0.5)
			for y in [-1.4, 1.0]:
				ci.draw_rect(Rect2(-16.0, y, 34.0, 0.7), Color(BRASS.r, BRASS.g, BRASS.b, 0.75))
			for x in [-13.0, -3.0, 7.0]:
				ci.draw_rect(Rect2(x - 1.5, -9.0, 3.0, 2.2), BRASS)
			## Sunburst-Medallion: Rautenkern + 8 Strahlen.
			_medallion(ci, Vector2(-6, 0), 2.6)
			for i in 8:
				var dir := Vector2.from_angle(TAU * float(i) / 8.0)
				ci.draw_line(Vector2(-6, 0) + dir * 3.2, Vector2(-6, 0) + dir * 5.6, Color(BRASS.r, BRASS.g, BRASS.b, 0.8), 0.8)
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
	const FIELD := Vector2(960, 720)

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
			Vector2(0, 520), Vector2(960, 420), Vector2(960, 720), Vector2(0, 720),
		]), Color(GUNMETAL.r, GUNMETAL.g, GUNMETAL.b, 0.35))
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, 0), Vector2(300, 0), Vector2(0, 260),
		]), Color(GUNMETAL.r, GUNMETAL.g, GUNMETAL.b, 0.28))
		draw_colored_polygon(PackedVector2Array([
			Vector2(960, 720), Vector2(660, 720), Vector2(960, 470),
		]), Color(GUNMETAL.r, GUNMETAL.g, GUNMETAL.b, 0.28))
		## Konzentrische Radar-Zirkel um die Spielerposition.
		for r in [90.0, 170.0, 260.0, 360.0]:
			draw_arc(Vector2(150, 470), r, 0.0, TAU, 64, Color(BRASS.r, BRASS.g, BRASS.b, 0.05), 1.0)
		## Sunburst-Strahlen aus den oberen Ecken (dezente Messing-Linien).
		for i in 7:
			var ang := PI * (0.12 + 0.13 * float(i))
			draw_line(Vector2(0, 0), Vector2.from_angle(ang) * 480.0, Color(BRASS.r, BRASS.g, BRASS.b, 0.06), 1.0)
			draw_line(Vector2(960, 0), Vector2(960, 0) + Vector2.from_angle(PI - ang) * 480.0, Color(BRASS.r, BRASS.g, BRASS.b, 0.06), 1.0)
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
