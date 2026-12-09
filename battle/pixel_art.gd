class_name PixelArt
extends RefCounted
## Code-erzeugte Pixel-Platzhalter im düster-dreckigen Art-Deco-Stil (Spec §3):
## kleine, konturklare Silhouetten mit Dithering, Ruß- und Abrieb-Pixeln.
## Kein Glow, kein Blur — Nearest-Neighbor kommt über die Projekt-Einstellung.

const PAL := {
	"hull_dark": Color(0.10, 0.13, 0.10),
	"hull": Color(0.17, 0.21, 0.17),
	"hull_light": Color(0.24, 0.29, 0.23),
	"slate": Color(0.29, 0.32, 0.35),
	"brass": Color(0.72, 0.63, 0.36),
	"brass_dim": Color(0.54, 0.48, 0.28),
	"outline": Color(0.05, 0.07, 0.05),
	"soot": Color(0.08, 0.10, 0.08),
	"ion": Color(0.62, 0.85, 0.69),
	"rust": Color(0.63, 0.32, 0.22),
	"shield": Color(0.44, 0.65, 0.78),
}

static var _cache: Dictionary = {}


static func _new_img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


static func _tex(img: Image) -> ImageTexture:
	var tex := ImageTexture.create_from_image(img)
	return tex


static func _fill(img: Image, rect: Rect2i, color: Color) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			img.set_pixel(x, y, color)


## Kontur: jeder transparente Pixel neben einem belegten wird Konturfarbe.
static func _outline(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var snapshot := img.duplicate() as Image
	for y in h:
		for x in w:
			if snapshot.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + off.x
				var ny: int = y + off.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and snapshot.get_pixel(nx, ny).a > 0.0:
					near = true
					break
			if near:
				img.set_pixel(x, y, PAL["outline"])


## Ruß & Abrieb: deterministische dunkle Sprenkel auf belegten Pixeln.
static func _wear(img: Image, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c != PAL["outline"] and c != PAL["brass"]:
				if rng.randf() < 0.07:
					img.set_pixel(x, y, PAL["soot"])
				elif (x + y) % 4 == 0 and rng.randf() < 0.25:
					img.set_pixel(x, y, c.darkened(0.25))


## Hintergrund des 4:3-Kampffelds (960x720): sehr dunkles Grün-Schwarz,
## Sprenkel-Sterne, dezente Messing-Deco-Linien.
static func background() -> ImageTexture:
	var key := "background"
	if _cache.has(key):
		return _cache[key]
	var img := _new_img(960, 720)
	img.fill(Color(0.04, 0.055, 0.04))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20250101
	var shades := [Color(0.08, 0.11, 0.09), Color(0.10, 0.13, 0.10), Color(0.12, 0.16, 0.12)]
	for i in 170:
		var x := rng.randi_range(10, 949)
		var y := rng.randi_range(10, 709)
		img.set_pixel(x, y, shades[rng.randi_range(0, 2)])
	var deco := Color(0.38, 0.33, 0.19, 0.4)
	for x in range(8, 952):
		img.set_pixel(x, 8, deco)
		img.set_pixel(x, 711, deco)
	for y in range(8, 712):
		img.set_pixel(8, y, deco)
		img.set_pixel(951, y, deco)
	var tex := _tex(img)
	_cache[key] = tex
	return tex


static func player_cruiser() -> ImageTexture:
	var key := "player"
	if _cache.has(key):
		return _cache[key]
	var img := _new_img(36, 22)
	_fill(img, Rect2i(5, 9, 24, 8), PAL["hull"])
	_fill(img, Rect2i(2, 11, 4, 4), PAL["hull_light"])
	_fill(img, Rect2i(27, 7, 5, 12), PAL["hull_dark"])
	_fill(img, Rect2i(13, 5, 9, 5), PAL["slate"])
	_fill(img, Rect2i(16, 3, 4, 3), PAL["brass"])
	for i in 4:
		_fill(img, Rect2i(8 + i * 6, 6, 3, 4), PAL["brass_dim"])
	_fill(img, Rect2i(7, 15, 20, 1), PAL["brass_dim"])
	_fill(img, Rect2i(30, 10, 3, 6), PAL["soot"])
	_outline(img)
	_wear(img, 4401)
	var tex := _tex(img)
	_cache[key] = tex
	return tex


static func enemy_ship(id: StringName) -> ImageTexture:
	var key := "enemy_" + String(id)
	if _cache.has(key):
		return _cache[key]
	var img: Image
	match id:
		&"schrott_drohne":
			img = _new_img(14, 10)
			_fill(img, Rect2i(3, 4, 8, 3), PAL["hull"])
			_fill(img, Rect2i(1, 5, 3, 2), PAL["hull_light"])
			_fill(img, Rect2i(10, 3, 3, 5), PAL["hull_dark"])
			_fill(img, Rect2i(5, 2, 3, 2), PAL["brass_dim"])
		&"korsaren_fregatte":
			img = _new_img(18, 12)
			_fill(img, Rect2i(4, 5, 11, 5), PAL["hull"])
			_fill(img, Rect2i(1, 6, 4, 3), PAL["hull_light"])
			_fill(img, Rect2i(13, 3, 4, 8), PAL["hull_dark"])
			_fill(img, Rect2i(7, 2, 5, 3), PAL["slate"])
			_fill(img, Rect2i(8, 8, 6, 1), PAL["brass_dim"])
		&"schild_korvette":
			img = _new_img(18, 13)
			_fill(img, Rect2i(4, 5, 11, 6), PAL["hull"])
			_fill(img, Rect2i(1, 7, 4, 3), PAL["hull_light"])
			_fill(img, Rect2i(13, 3, 4, 9), PAL["hull_dark"])
			_fill(img, Rect2i(7, 2, 5, 3), PAL["slate"])
			_fill(img, Rect2i(6, 9, 8, 1), PAL["brass"])
		&"artillerie_kreuzer":
			img = _new_img(24, 14)
			_fill(img, Rect2i(4, 6, 15, 6), PAL["hull"])
			_fill(img, Rect2i(1, 8, 4, 3), PAL["hull_light"])
			_fill(img, Rect2i(17, 3, 5, 10), PAL["hull_dark"])
			_fill(img, Rect2i(10, 3, 6, 4), PAL["slate"])
			_fill(img, Rect2i(0, 8, 5, 2), PAL["slate"])
			_fill(img, Rect2i(0, 8, 2, 2), PAL["brass"])
			_fill(img, Rect2i(8, 10, 12, 1), PAL["brass_dim"])
		&"overlord_kreuzer":
			img = _new_img(44, 28)
			_fill(img, Rect2i(6, 10, 28, 11), PAL["hull"])
			_fill(img, Rect2i(2, 13, 5, 5), PAL["hull_light"])
			_fill(img, Rect2i(32, 6, 8, 18), PAL["hull_dark"])
			_fill(img, Rect2i(14, 5, 12, 6), PAL["slate"])
			_fill(img, Rect2i(19, 2, 5, 4), PAL["brass"])
			for i in 3:
				_fill(img, Rect2i(8 + i * 9, 8, 3, 3), PAL["brass_dim"])
			_fill(img, Rect2i(8, 19, 24, 1), PAL["brass_dim"])
			_fill(img, Rect2i(8, 21, 24, 1), PAL["brass_dim"])
		_:
			img = _new_img(14, 10)
			_fill(img, Rect2i(3, 4, 8, 3), PAL["hull"])
	_outline(img)
	_wear(img, absi(hash(String(id))))
	var tex := _tex(img)
	_cache[key] = tex
	return tex


static func projectile_texture(from_player: bool) -> ImageTexture:
	var key := "proj_player" if from_player else "proj_enemy"
	if _cache.has(key):
		return _cache[key]
	var img := _new_img(5, 3)
	var core := PAL["ion"] if from_player else PAL["rust"]
	img.set_pixel(2, 1, core)
	img.set_pixel(1, 1, core.darkened(0.2))
	img.set_pixel(3, 1, core.darkened(0.2))
	var tex := _tex(img)
	_cache[key] = tex
	return tex
