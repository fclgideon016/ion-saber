class_name EnemyShip
extends Sprite2D
## Statischer Gegner (Spec §1.1: keine Bewegung, kein Einfliegen): greift in festen
## Mustern an, leidet Schild-vor-Hülle-Schaden, stirbt einmalig.

signal died(enemy: EnemyShip)

## Echte Pixel-Sprites je Gegnertyp (Art-Déco-Palette, Bug nach links —
## Generator spiegel rechts-facing-Entwürfe). Dateinamen/Großen stabil:
## 24x16 bis 40x24 Basis (Design-Vorgabe), austauschbar per PNG.
const SPRITES := {
	&"schrott_drohne": preload("res://assets/sprites/schrott_drohne.png"),
	&"korsaren_fregatte": preload("res://assets/sprites/korsaren_fregatte.png"),
	&"schild_korvette": preload("res://assets/sprites/schild_korvette.png"),
	&"artillerie_kreuzer": preload("res://assets/sprites/artillerie_kreuzer.png"),
	&"overlord_kreuzer": preload("res://assets/sprites/overlord_kreuzer.png"),
}

var data: EnemyData
var battlefield: Battlefield
var hull: float
var max_hull: float
var shield: float
var max_shield: float
var dead := false
## Ketten-Überladung (Bogen-Emitter): +15 % Schaden beim nächsten Treffer.
var overload_mult: float = 1.0
## Splitter-Fokus: Trefferzähler pro Volley-ID.
var volley_counts: Dictionary = {}
var attack_timer: float = 1.0
var grid_scale: float = 1.0
var _flash_time: float = 0.0
var _stutter: Vector2 = Vector2.ZERO
var _salvo_counter: int = 0
var _shield_rim: ShieldRim
var _bars: MiniBars = null
## Kryo-Chip (P2b2): aktiver Slow auf diesem Ziel — Cap EIN Slow pro Ziel,
## der Faktor stapelt nicht, nur die Dauer wird aufgefrischt.
var chip_slow_factor := 1.0
var chip_slow_left := 0.0


func setup(p_data: EnemyData, p_battlefield: Battlefield, pos: Vector2, scale_factor: float) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	data = p_data
	battlefield = p_battlefield
	## HP-Skalierung der zweiten Zonen-Hälfte (battlefield.enemy_hp_scale).
	var hp_scale := 1.0
	if p_battlefield != null:
		hp_scale = p_battlefield.enemy_hp_scale()
	## Boss-Attrition (Nutzerbeschluss, MR5): Der Overlord-Kampf soll 17-20 s
	## dauern (Bot-OE war 4,7 s). Multiplikator obendrauf auf die
	## Spaet-Skalierung — wirkt zusaetzlich zu ENEMY_HP_LATE_MULT.
	if p_data.is_boss:
		hp_scale *= RunState.config.boss_hp_mult
	max_hull = data.hull * hp_scale
	hull = max_hull
	max_shield = data.shield
	shield = max_shield
	grid_scale = scale_factor
	position = pos.round()
	scale = Vector2(scale_factor, scale_factor)
	## Pixel-Umbau: echtes Sprite je Typ — Hitbox (texture.get_size()),
	## Schilde (ShieldRim) und Mündung (muzzle_pos) rechnen alle vom
	## SCHTIFT-WERT texture.get_size() ab und sind damit exakt synchronisiert.
	texture = SPRITES.get(data.id, SPRITES[&"schrott_drohne"])
	attack_timer = data.attack_interval * randf_range(0.4, 1.0)
	## §3: Kompakte Lebens-/Schildbalken über REGULÄREN Gegnern — der Boss
	## bekommt stattdessen den großen Bossbalken im HUD (battlefield.boss).
	if not data.is_boss:
		_bars = MiniBars.new()
		_bars.position = Vector2(0.0, -texture.get_size().y * 0.5 - 6.0)
		add_child(_bars)
	if data.shield > 0.0:
		_shield_rim = ShieldRim.new()
		## Schild-Ring zentriert aufs Schiff (Fix: der alte Pixel-Offset (8,7)
		## und der feste Radius 14 passten nicht mehr zu den zentrierten
		## Vektor-Silhouetten — Ring saß deutlich versetzt und zu klein).
		_shield_rim.position = Vector2.ZERO
		_shield_rim.radius = texture.get_size().length() * 0.5 * scale_factor + 2.0
		add_child(_shield_rim)
	if _bars != null:
		_bars.bind(self)


func _process(delta: float) -> void:
	if dead:
		return
	if _flash_time > 0.0:
		_flash_time -= delta
		if _flash_time <= 0.0:
			modulate = Color(1.0, 1.0, 1.0)
			offset = Vector2.ZERO
		else:
			modulate = Color(1.7, 1.7, 1.4)
			offset = _stutter
	if not battlefield.battle_active:
		return
	## Kryo-Chip (P2b2): solange der Slow aktiv ist, tickt der Angriffs-Timer
	## langsamer (Faktor < 1) — stapelt nicht, läuft einfach ab.
	if chip_slow_left > 0.0:
		chip_slow_left -= delta
		attack_timer -= delta * chip_slow_factor
	else:
		attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = data.attack_interval
		_fire()


## Kryo-Chip (P2b2): Slow setzen bzw. Dauer auffrischen — Faktor bleibt
## unverändert (Cap: ein Slow pro Ziel, kein Stacking).
func apply_chip_slow(pct: float, duration: float) -> void:
	chip_slow_factor = 1.0 - pct / 100.0
	chip_slow_left = maxf(chip_slow_left, duration)


## Mündung an der Bugspitze (Bug zeigt nach LINKS zum Spieler): linke Kante
## des Textur-Rahmens, zentriert. Fix: der alte feste Offset (-9, 4) startete
## bei großen Schiffen (Overlord) tief im Rumpf und lag bei kleinen daneben.
func muzzle_pos() -> Vector2:
	return global_position + Vector2(-texture.get_size().x * 0.5, 0.0) * grid_scale


func _fire() -> void:
	## Zonen-Rampe (M4b): Basisprofile gelten am Zonenende, früh wird es sanft
	## angefahren; Notfall-Multiplikator kommt oben drauf.
	var dmg := data.damage * battlefield.enemy_damage_scale() * battlefield.emergency_mult
	battlefield.vfx.muzzle(muzzle_pos(), false)
	match data.pattern:
		&"single":
			battlefield.spawn_enemy_shot(self, dmg, 0.0)
		&"fan":
			for off in [-16.0, 0.0, 16.0]:
				battlefield.spawn_enemy_shot(self, dmg, off)
		&"ring":
			for i in data.projectiles:
				var ang := TAU * float(i) / float(data.projectiles)
				battlefield.spawn_enemy_ring_shot(self, dmg, ang)
		&"boss_salvo":
			_salvo_counter += 1
			for i in 10:
				var ang := TAU * float(i) / 10.0
				battlefield.spawn_enemy_ring_shot(self, dmg, ang)
			for off in [-30.0, 0.0, 30.0]:
				battlefield.spawn_enemy_shot(self, dmg, off)
			battlefield.add_trauma(0.18)


## Sichtbare Trefferzone (Pixel-Umbau): Rechteck exakt passend zur skalierten
## Sprite-Silhouette, 2 px eingezogen — Spieler-Schüsse detonieren an der
## sichtbaren Kante statt zwangsläufig im Schiffszentrum.
func contains_point(p: Vector2) -> bool:
	if texture == null or dead:
		return false
	var half := texture.get_size() * 0.5 * grid_scale - Vector2(2.0, 2.0)
	if half.x <= 0.0 or half.y <= 0.0:
		return false
	var d := (p - global_position).abs()
	return d.x <= half.x and d.y <= half.y


func flash_hit() -> void:
	_flash_time = 0.07
	_stutter = Vector2(2.0, -2.0) if randf() < 0.5 else Vector2(-2.0, 2.0)


func kill() -> void:
	if dead:
		return
	dead = true
	died.emit(self)
	queue_free()


## Kleiner flackernder Schild-Ring (Spec §3): Art-Déco-Sechseck statt Kreis —
## hart kantige geometrische Barriere, flackernder Alpha unverändert.
class ShieldRim:
	extends Node2D
	var radius: float = 12.0
	var _time: float = 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var alpha: float = 0.18 + 0.14 * sin(_time * 11.0)
		var col := Color(ArtDeco.SHIELD.r, ArtDeco.SHIELD.g, ArtDeco.SHIELD.b, alpha)
		ArtDeco.draw_hex_ring(self, Vector2.ZERO, radius, col, 1.0)


## Kompakter Balken über regulären Gegnern (§3): Hülle in der Art-Déco-
## Funktionsfarbe Grün, darüber (falls max_shield > 0) ein schmaler cyan-
## farbener Schildbalken. Live-Update, verschwindet mit dem Schiff.
class MiniBars:
	extends Node2D

	const BAR_W := 22.0
	const HULL_H := 3.0
	const SHIELD_H := 2.0
	const BG := Color(0.05, 0.07, 0.05)
	const HULL := ArtDeco.HULL
	const SHIELD := ArtDeco.SHIELD

	var _enemy: EnemyShip

	func bind(enemy: EnemyShip) -> void:
		_enemy = enemy

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if _enemy == null or not is_instance_valid(_enemy):
			return
		var y := 0.0
		if _enemy.max_shield > 0.0:
			draw_rect(Rect2(-BAR_W * 0.5 - 1.0, y - 1.0, BAR_W + 2.0, SHIELD_H + 2.0), BG)
			draw_rect(Rect2(-BAR_W * 0.5, y, BAR_W * clampf(_enemy.shield / _enemy.max_shield, 0.0, 1.0), SHIELD_H), SHIELD)
			y += SHIELD_H + 2.0
		draw_rect(Rect2(-BAR_W * 0.5 - 1.0, y - 1.0, BAR_W + 2.0, HULL_H + 2.0), BG)
		draw_rect(Rect2(-BAR_W * 0.5, y, BAR_W * clampf(_enemy.hull / _enemy.max_hull, 0.0, 1.0), HULL_H), HULL)
