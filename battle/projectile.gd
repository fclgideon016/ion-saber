class_name Projectile
extends Sprite2D
## Geradeaus fliegendes Projektil. Schiffe stehen fest (Spec §1.1), daher
## genügt eine ballistische Bahn mit Aufprallpunkt — keine Homing-Logik.
## Pixel-Umbau: echtes Pixel-Sprite (Ion-Grün Spieler, Kinetik-Orange Gegner),
## x2 skaliert für klare Lesbarkeit bei 1x/2x/4x Tempo.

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

## Pixel-Sprites (9x5 Basis, x2 = 18x10 px) — lokale Achse +X = Flugrichtung.
const TEX_ION := preload("res://assets/sprites/projectile_ion.png")
const TEX_KINETIC := preload("res://assets/sprites/projectile_kinetic.png")
const PROJ_SCALE := 2.0


func setup(dir: Vector2, speed: float, start: Vector2, dist: float) -> void:
	position = start.round()
	_velocity = dir.normalized() * speed
	_life = dist / maxf(speed, 1.0)
	rotation = _velocity.angle()
	texture = TEX_ION if from_player else TEX_KINETIC
	scale = Vector2(PROJ_SCALE, PROJ_SCALE)


func _process(delta: float) -> void:
	if _dead:
		return
	## Sub-Stepping (Hitbox-Fix): Bei 2x/4x Tempo wandert ein Projektil bis zu
	## ~35 px pro Frame — in 4-px-Teilschritten geprüft, damit Treffer exakt an
	## der Sprite-Kante zünden und durch Tunneling nichts verloren geht.
	var steps := maxi(1, int(ceil(_velocity.length() * delta / 4.0)))
	var step_delta := delta / float(steps)
	for _i in steps:
		position += _velocity * step_delta
		_life -= step_delta
		if _life <= 0.0:
			_impact()
			return
		if from_player:
			# Trefferprüfung gegen ALLE lebenden Gegner: Das Projektl trifft den
			# ersten Gegner auf seiner Bahn (Ellipse passend zur Silhouette) —
			# es fliegt nicht mehr sichtbar durch andere Schiffe hindurch.
			var hit := _first_enemy_hit()
			if hit != null:
				target = hit
				_impact()
				return
		else:
			# Hitbox-Fix: sichtbare Ellipse des (skalierten) Spielerschiffs statt
			# einer starren 16-px-Sphäre — keine Durchflüge durch Rumpf/Flächen.
			var p := battlefield.player
			if p != null and not p.dead and p.contains_point(global_position):
				_impact()
				return


## Erster lebender Gegner, dessen Treffer-Ellipse die Projektilposition enthält.
func _first_enemy_hit() -> EnemyShip:
	for child in battlefield.enemies_node.get_children():
		var enemy := child as EnemyShip
		if enemy != null and not enemy.dead and enemy.contains_point(global_position):
			return enemy
	return null


func _impact() -> void:
	if _dead:
		return
	_dead = true
	battlefield.on_projectile_impact(self)
	queue_free()
