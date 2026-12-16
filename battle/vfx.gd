class_name VfxLayer
extends Node2D
## Art-Déco-VFX-Schicht (Spec §3): kurze, scharfe geometrische Effekte —
## sternförmige Muzzle-Flashes, sechseckige Detonations-/Schildringe,
## Ketten-Blitze, dreieckige Trümmer. Kein Blur/Glow — nur harte Kanten.
## Standzeiten sind bewusst kurz und raffen sich mit dem Spieltempo (delta ist skaliert).

var flash_color := ArtDeco.ION
var enemy_color := ArtDeco.KINETIC

## Pixel-Umbau: Explosions-Animation aus 4 echten Pixel-Frames (16x16, x2
## skaliert) — Art-Déco-Palette, klar lesbar bei 1x/2x/4x.

## Koordinaten-Fix (4:3-Feld): Die Schicht hängt als Kind unter dem Battlefield
## (Feld-Offset x=160 + Screenshake) — die API nimmt jetzt durchgehend GLOBALE
## Koordinaten und rechnet intern in den lokalen Raum um. Vorher liefen alle
## globalen Aufrufe 160 px nach rechts versetzt.
func _local(pos: Vector2) -> Vector2:
	return to_local(pos).round()


func flash(pos: Vector2, size: float, color: Color, life: float) -> void:
	add_child(Flash.new(_local(pos), size, color, life))


func muzzle(pos: Vector2, from_player: bool) -> void:
	var color := flash_color if from_player else enemy_color
	add_child(Flash.new(_local(pos), 4.0, color, 0.08))


func impact(pos: Vector2, from_player: bool) -> void:
	var color := flash_color if from_player else enemy_color
	add_child(Flash.new(_local(pos), 3.0, color, 0.1))


func shield_impact(pos: Vector2) -> void:
	add_child(Flash.new(_local(pos), 6.0, ArtDeco.SHIELD, 0.12))


func shield_break(pos: Vector2) -> void:
	add_child(Ring.new(_local(pos), 18.0, ArtDeco.SHIELD, 0.22))


func kill_burst(pos: Vector2) -> void:
	var center := _local(pos)
	add_child(Ring.new(center, 26.0, ArtDeco.CREDITS, 0.25))
	add_child(PixelFrames.new(center, 2.0))
	add_child(Shards.new(center, 8, enemy_color))


func detonation(pos: Vector2) -> void:
	add_child(Ring.new(_local(pos), 34.0, ArtDeco.KINETIC, 0.28))
	add_child(PixelFrames.new(_local(pos), 2.0))


func beam(from: Vector2, to: Vector2, color: Color, jagged: bool = false) -> void:
	add_child(BeamLine.new(_local(from), _local(to), color, jagged))


class Flash:
	extends Node2D
	var _size: float
	var _color: Color
	var _life: float
	var _max_life: float

	func _init(pos: Vector2, size: float, color: Color, life: float) -> void:
		position = pos
		_size = size
		_color = color
		_life = life
		_max_life = life

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		## Art-Déco: sternförmiger Flash (vierstrahliger Stern) + feines
		## kreuzförmiges Sekundärkreuz — harte Kanten, keine Flächenrechtecke.
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var s: float = _size * (0.6 + 0.4 * (1.0 - t))
		var c := Color(_color.r, _color.g, _color.b, t)
		ArtDeco.draw_star(self, s, c)
		var dim := Color(c.r, c.g, c.b, t * 0.5)
		draw_line(Vector2(-s * 1.8, 0), Vector2(s * 1.8, 0), dim, 1.0)
		draw_line(Vector2(0, -s * 1.8), Vector2(0, s * 1.8), dim, 1.0)


class Ring:
	extends Node2D
	var _radius: float
	var _color: Color
	var _life: float
	var _max_life: float

	func _init(pos: Vector2, radius: float, color: Color, life: float) -> void:
		position = pos
		_radius = radius
		_color = color
		_life = life
		_max_life = life

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		## Art-Déco: schrumpfender Sechseck-Ring + konzentrischer Innenkreis.
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var r: float = _radius * (1.2 - 0.5 * t)
		var c := Color(_color.r, _color.g, _color.b, t)
		ArtDeco.draw_hex_ring(self, Vector2.ZERO, r, c, 2.0)
		draw_arc(Vector2.ZERO, r * 0.55, 0.0, TAU, 24, Color(c.r, c.g, c.b, t * 0.6), 1.0)


class BeamLine:
	extends Node2D
	var _from: Vector2
	var _to: Vector2
	var _color: Color
	var _jagged: bool
	var _life: float
	var _max_life: float

	func _init(from: Vector2, to: Vector2, color: Color, jagged: bool) -> void:
		_from = from
		_to = to
		_color = color
		_jagged = jagged
		_life = 0.12
		_max_life = 0.12

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var points := PackedVector2Array()
		var steps: int = maxi(2, int(_from.distance_to(_to) / 14.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_from.x) * 31 + int(_to.y) * 17
		for i in steps + 1:
			var p := _from.lerp(_to, float(i) / float(steps))
			if _jagged and i > 0 and i < steps:
				var perp := Vector2(0.0, 1.0) if absf(_to.x - _from.x) > absf(_to.y - _from.y) else Vector2(1.0, 0.0)
				p += perp * rng.randf_range(-4.0, 4.0)
			points.append(p.round())
		draw_polyline(points, Color(_color.r, _color.g, _color.b, t), 2.0)


class Shards:
	extends Node2D
	var _parts: Array = []
	var _life: float = 0.3
	var _max_life: float = 0.3

	func _init(pos: Vector2, count: int, color: Color) -> void:
		position = pos
		var rng := RandomNumberGenerator.new()
		rng.seed = int(pos.x) * 7 + int(pos.y) * 13
		for i in count:
			## Art-Déco: Trümmer als kleine Dreiecke mit eigener Rotation.
			_parts.append({
				"pos": Vector2.ZERO,
				"vel": Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0)),
				"color": color,
				"ang": rng.randf_range(0.0, TAU),
				"spin": rng.randf_range(-7.0, 7.0),
				"size": rng.randf_range(2.0, 4.0),
			})

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		for part in _parts:
			part["pos"] = (part["pos"] as Vector2) + (part["vel"] as Vector2) * delta
			part["ang"] = (part["ang"] as float) + (part["spin"] as float) * delta
		queue_redraw()

	func _draw() -> void:
		## Trümmer als scharfe Dreiecks-Polygone (statt 2x2-Pixel-Rects).
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		for part in _parts:
			var p: Vector2 = part["pos"]
			var ang: float = part["ang"]
			var s: float = part["size"]
			var c: Color = part["color"]
			var tri := PackedVector2Array([
				p + Vector2.from_angle(ang) * s,
				p + Vector2.from_angle(ang + TAU / 3.0) * s,
				p + Vector2.from_angle(ang + 2.0 * TAU / 3.0) * s,
			])
			draw_colored_polygon(tri, Color(c.r, c.g, c.b, t))


## Pixel-Explosion (Pixel-Umbau): spielt die 4 generierten Frames einmalig
## ab (0,3 s, x2 skaliert) — deterministisch, kein Blur/Glow.
class PixelFrames:
	extends Sprite2D
	const FRAMES := [
		preload("res://assets/sprites/explosion_0.png"),
		preload("res://assets/sprites/explosion_1.png"),
		preload("res://assets/sprites/explosion_2.png"),
		preload("res://assets/sprites/explosion_3.png"),
	]
	const LIFE := 0.3

	var _time := 0.0
	var _pix_scale := 2.0

	func _init(pos: Vector2, pix_scale: float) -> void:
		position = pos
		_pix_scale = pix_scale
		texture = FRAMES[0]
		scale = Vector2(_pix_scale, _pix_scale)

	func _process(delta: float) -> void:
		_time += delta
		var idx := int(_time / LIFE * float(FRAMES.size()))
		if idx >= FRAMES.size():
			queue_free()
			return
		texture = FRAMES[idx]
