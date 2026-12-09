class_name Projectile
extends Sprite2D
## Geradeaus fliegendes Pixel-Projektil. Schiffe stehen fest (Spec §1.1), daher
## genügt eine ballistische Bahn mit Aufprallpunkt — keine Homing-Logik.

var battlefield: Battlefield
var from_player := true
var damage := 0.0
## Gedachtes Ziel beim Abschuss; kann bis zum Aufprall sterben und
## freigegeben werden -> Fizzle. Bewusst untypisiert (freed-Objekte dürfen
## hier keine Typ-Checks auslösen).
var target = null
## Bewusst untypisiert: der Schütze kann sterben/freigegeben werden, bevor
## das Projektil einschlägt — ein Typ-Check darf dann nicht aufschlagen.
var source = null
## Mechanik-Optionen (shield_bonus_pct, siphon, chain_left, volley_id, ...).
var opts: Dictionary = {}
var weapon_runtime = null  ## PlayerShip.WeaponRuntime — Rail-Beschleuniger-Rückkanal
var _velocity := Vector2.ZERO
var _life := 1.0
var _dead := false


func setup(dir: Vector2, speed: float, start: Vector2, dist: float, tex: ImageTexture) -> void:
	position = start.round()
	_velocity = dir.normalized() * speed
	_life = dist / maxf(speed, 1.0)
	rotation = _velocity.angle()
	texture = tex


func _process(delta: float) -> void:
	if _dead:
		return
	position += _velocity * delta
	_life -= delta
	if _life <= 0.0:
		_impact()
		return
	if not from_player:
		# Hitbox-Fix: keine starre 16-px-Sphäre mehr, sondern die sichtbare
		# Ellipse des (skalierten) Spielerschiffs — sonst fliegen Schüsse
		# sichtbar durch Rumpf/Flächen oder treffen "aus dem Nichts".
		var p := battlefield.player
		if p != null and not p.dead and p.contains_point(global_position):
			_impact()


func _impact() -> void:
	if _dead:
		return
	_dead = true
	battlefield.on_projectile_impact(self)
	queue_free()
