class_name Battlefield
extends Node2D
## Perspektivisches Kampffeld (Spec §3): eigenes Schiff links unten, Gegner rechts
## oben gestaffelt und leicht skaliert — keine Schiffsbewegung. Auto-Kampf ohne
## regulären Timer (Spec §2.1) mit Notfall-Sicherung ab 90 s.

## HUD-Feedback: 4:3-Kampffeld (960x720) zentriert zwischen den HUD-Säulen —
## das ganze Feld sitzt bei x=160, damit links/rechts je 152 px Panel Platz haben.
const FIELD_OFFSET := Vector2(160.0, 0.0)
## Spieler unten links IM 4:3-Feld (lokale Koordinate, Feld beginnt bei x=0).
const PLAYER_POS := Vector2(150, 470)
## Spawn-Slots rechts oben, von vorne (unten, groß) nach hinten (oben, klein).
## Auf das schmalere 4:3-Feld (960 px) komprimiert: max. x = 825 — selbst der
## Overlord (~115 px Breite) bleibt innerhalb des Felds (825 + 58 < 960).
const ENEMY_SLOTS: Array[Vector2] = [
	Vector2(600, 350), Vector2(760, 330), Vector2(680, 250),
	Vector2(820, 230), Vector2(720, 160), Vector2(825, 150),
]
## M4b: Gegner deutlich präsenter im Pixel-Raster, gestaffelt per Slot-Tiefe.
const ENEMY_BASE_SCALE := 2.6
## Zonen-Rampe für den Gegner-Schaden (M4b, TODO(balancing)): Spec-Basisprofile
## gelten als Obergrenze; Knoten 1 startet sanft, linear bis zum Endwert.
## Messreihe 1 (100 Bot-Runs): Knoten 1–7 ≈ 0 Hüllenverlust (Klippe statt
## Rampe) — Anfang leicht angehoben (24 % → 30 %), Ende unverändert.
const ENEMY_DAMAGE_START := 0.30
## Damage-Rampe, Phase 1 (Knoten 1-10, linear) und Phase 2 (Knoten 10-16,
## steiler — Nutzerbeschluss Messreihe 3: zweite Zonen-Hälfte soll Druck
## aufbauen; MR5-Anpassung: Endwert 0,72 → 0,85, manuelles Spiel war
## „deutlich zu einfach“). TODO(balancing): nach MR5 prüfen.
const ENEMY_DAMAGE_END := 0.48
## MR5-Beschluss (Nutzer, Teilstichprobe 18 Runs): Spät-Schaden 0,85 → 0,80
## (HP-Multiplikator 1,8 bleibt) — Todes-Spitze Knoten 13 (8/18) mildern.
const ENEMY_DAMAGE_LATE_END := 0.80
const RAMP_LATE_FROM := 10
## Gegner-HP-Skalierung ab der zweiten Zonen-Hälfte (×1,0 bei Knoten 10 →
## ×1,8 bei Knoten 16) — Spät-Gegner werden spürbar zäher (MR5: 1,5 → 1,8,
## „deutlich zu einfach“). TODO(balancing): nach MR5 prüfen.
const ENEMY_HP_LATE_MULT := 1.8
## Früh-Tempo (Nutzerwunsch, MR5): Die ersten Kämpfe sollen 5-7 s dauern —
## Bot-Ø war 12 s (zu träge). Gegner-HP an Knoten 1 ×0,5, linear zurück auf
## ×1,0 bei Knoten 6. TODO(balancing): nach MR5 prüfen.
## MR5-Beschluss (Nutzer): Früh-HP 0,5 → 0,35 — Knoten 1-3 Ø 8,6 s statt
## Ziel 5-7 s, Anlauf bis Knoten 6 bleibt.
const ENEMY_HP_EARLY_MULT := 0.35
const RAMP_EARLY_TO := 6
## Boss-Attrition (Nutzerwunsch, MR5): Der Overlord-Kampf soll 17-20 s dauern
## (Bot-Ø war 4,7 s — Boss starb viel zu schnell). Multiplikator OBEN auf die
## Spät-Skalierung, nur für is_boss-Gegner. TODO(balancing): nach MR5 prüfen.
const BOSS_HP_MULT := 4.0
const EMERGENCY_TIME := 90.0
const EMERGENCY_STEP := 15.0
const EMERGENCY_BONUS := 0.4
## Screenshake-Dämpfung bei erhöhtem Tempo (Spec §3): proportional gedämpft.
const SHAKE_DAMP := {1.0: 1.0, 2.0: 0.6, 4.0: 0.35}

signal battle_over(victory: bool, duration: float)

var battle_active := false
var battle_time := 0.0
var emergency_mult: float = 1.0
var emergency_active := false
## Saug-Chip (P2b2): bereits geheilte Hülle im laufenden Kampf (Cap pro Kampf).
var _chip_lifesteal_used := 0.0
var current_node := 0
## Aktiver Boss (§3): keine Mini-Balken über dem Boss-Sprite — das HUD zeigt
## stattdessen den großen Bossbalken (Name, HP-Zahlen, Schildleiste).
var boss: EnemyShip = null
var player: PlayerShip = null
var enemies_node: Node2D
var projectiles_node: Node2D
var vfx: VfxLayer
var _trauma := 0.0
var _volley_counter := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	position = FIELD_OFFSET  # 4:3-Kampffeld zentriert zwischen den HUD-Säulen
	_rng.randomize()
	## Art-Déco-Umbau: dunkler geometrischer Hintergrund (Sternkarte, Radar-
	## Zirkel, Sunburst, Messing-Doppelrahmen) als Node2D mit eigenem _draw —
	## Feld 960x720, identische Geometrie wie die frühere Pixel-Textur.
	var bg := ArtDeco.Backdrop.new()
	add_child(bg)
	vfx = VfxLayer.new()
	add_child(vfx)
	enemies_node = Node2D.new()
	add_child(enemies_node)
	projectiles_node = Node2D.new()
	add_child(projectiles_node)


func set_player(p: PlayerShip) -> void:
	player = p
	add_child(player)
	player.defeated.connect(_on_player_defeated)


func start_battle(node_index: int) -> void:
	## Atomarer Kampfknoten-Start: alte Gegner/Projektile werden vollständig entfernt.
	current_node = node_index
	for child in enemies_node.get_children():
		child.queue_free()
	for child in projectiles_node.get_children():
		child.queue_free()
	_trauma = 0.0
	position = FIELD_OFFSET
	boss = null
	battle_time = 0.0
	emergency_mult = 1.0
	emergency_active = false
	## Chip-Gedächtnis (P2b2): Saug-Cap pro Kampf, Resonanz-Stapel je Waffe.
	_chip_lifesteal_used = 0.0
	if player != null and is_instance_valid(player):
		player.reset_battle_memory()
	var group := EnemiesDB.get_group_for_node(node_index)
	var idx := 0
	for entry in group["composition"]:
		for i in int(entry["count"]):
			_spawn_enemy(StringName(entry["id"]), idx)
			idx += 1
	battle_active = true
	Events.battle_started.emit(node_index)


func _spawn_enemy(id: StringName, idx: int) -> void:
	var data := EnemiesDB.get_by_id(id)
	var slot := ENEMY_SLOTS[idx % ENEMY_SLOTS.size()]
	## Tiefen-Staffelung: vorne groß, hinten kleiner (Raumtiefe im Pixel-Raster).
	var tier_scale := 0.8
	if slot.y >= 320.0:
		tier_scale = 1.0
	elif slot.y >= 220.0:
		tier_scale = 0.9
	var scale_factor := ENEMY_BASE_SCALE * tier_scale
	var enemy := EnemyShip.new()
	enemy.setup(data, self, slot, scale_factor)
	enemy.died.connect(_on_enemy_died)
	enemies_node.add_child(enemy)
	if data.is_boss:
		boss = enemy


func _process(delta: float) -> void:
	if battle_active:
		battle_time += delta
		if battle_time > EMERGENCY_TIME:
			var level := floorf((battle_time - EMERGENCY_TIME) / EMERGENCY_STEP)
			emergency_mult = 1.0 + EMERGENCY_BONUS * level
			emergency_active = true
		if player != null and not player.dead and living_enemy_count() == 0:
			battle_active = false
			## Sieg = sofortige Projektile-Räumung: Nachkommende Gegnerschüsse
			## dürfen den Sieg nicht mehr in einen nachträglichen Tod kippen.
			_clear_projectiles()
			Events.battle_ended.emit(current_node, true, battle_time)
			battle_over.emit(true, battle_time)
	_update_shake(delta)


func _update_shake(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - 1.8 * delta)
		var damp: float = float(SHAKE_DAMP.get(RunState.speed, 0.5))
		var amp: float = 10.0 * _trauma * _trauma * damp
		var offset := Vector2(
			_rng.randf_range(-amp, amp),
			_rng.randf_range(-amp, amp)
		).round()
		position = FIELD_OFFSET + offset
	else:
		position = FIELD_OFFSET


## Zweiphasige Schadens-Rampe: Knoten 1-10 linear 0,30 -> 0,48, ab Knoten 10
## steiler 0,48 -> 0,72 (Nutzerbeschluss — zweite Zonen-Hälfte mit Druck).
func enemy_damage_scale() -> float:
	var node := float(clampi(current_node, 1, RunState.NODES_PER_ZONE))
	if node <= float(RAMP_LATE_FROM):
		var t := (node - 1.0) / float(RAMP_LATE_FROM - 1)
		return lerpf(ENEMY_DAMAGE_START, ENEMY_DAMAGE_END, t)
	var t_late := (node - float(RAMP_LATE_FROM)) / float(RunState.NODES_PER_ZONE - RAMP_LATE_FROM)
	return lerpf(ENEMY_DAMAGE_END, ENEMY_DAMAGE_LATE_END, t_late)


## Gegner-HP-Skalierung: ×ENEMY_HP_EARLY_MULT an Knoten 1, linear zurück auf
## ×1,0 bei RAMP_EARLY_TO (flotter Einstieg), ×1,0 bis RAMP_LATE_FROM, dann
## linear bis ENEMY_HP_LATE_MULT am Zonen-Ende (Boss-Knoten inklusive — der
## Boss bekommt zusätzlich BOSS_HP_MULT, siehe EnemyShip.setup).
func enemy_hp_scale() -> float:
	var node := float(clampi(current_node, 1, RunState.NODES_PER_ZONE))
	if node <= float(RAMP_EARLY_TO):
		var t_early := (node - 1.0) / float(RAMP_EARLY_TO - 1)
		return lerpf(ENEMY_HP_EARLY_MULT, 1.0, t_early)
	if node <= float(RAMP_LATE_FROM):
		return 1.0
	var t_late := (node - float(RAMP_LATE_FROM)) / float(RunState.NODES_PER_ZONE - RAMP_LATE_FROM)
	return lerpf(1.0, ENEMY_HP_LATE_MULT, t_late)


func add_trauma(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func living_enemy_count() -> int:
	var count := 0
	for child in enemies_node.get_children():
		var enemy := child as EnemyShip
		if enemy != null and not enemy.dead and not enemy.is_queued_for_deletion():
			count += 1
	return count


## Vorderstes/nächstes Ziel (Spec §2.1): linksstehender lebender Gegner.
func front_target() -> EnemyShip:
	var best: EnemyShip = null
	for child in enemies_node.get_children():
		var enemy := child as EnemyShip
		if enemy == null or enemy.dead or enemy.is_queued_for_deletion():
			continue
		if best == null or enemy.position.x < best.position.x:
			best = enemy
	return best


func random_target() -> EnemyShip:
	var living: Array = []
	for child in enemies_node.get_children():
		var enemy := child as EnemyShip
		if enemy != null and not enemy.dead and not enemy.is_queued_for_deletion():
			living.append(enemy)
	if living.is_empty():
		return null
	return living[_rng.randi_range(0, living.size() - 1)]


func next_volley_id() -> int:
	_volley_counter += 1
	return _volley_counter


func spawn_player_shot(rt, muzzle: Vector2, target: EnemyShip, damage: float, opts: Dictionary) -> void:
	var proj := Projectile.new()
	proj.from_player = true
	proj.damage = damage
	proj.opts = opts
	proj.target = target
	proj.weapon_runtime = rt
	proj.battlefield = self
	## Fix: Ziel ist das Schiffszentrum — der alte Pixel-Ära-Offset (0, -6)
	## lag neben den jetzt zentrierten Vektor-Silhouetten.
	var aim: Vector2 = target.global_position
	var dir := (aim - muzzle).normalized()
	proj.setup(dir, 520.0, muzzle, muzzle.distance_to(aim))
	projectiles_node.add_child(proj)


func fire_beam(_rt, from: Vector2, target: EnemyShip, damage: float, opts: Dictionary) -> void:
	## Fix: Strahl endet am Schiffszentrum (kein Pixel-Ära-Offset mehr).
	vfx.beam(from, target.global_position, ArtDeco.ION)
	hit_enemy(target, damage, opts)


func spawn_enemy_shot(enemy: EnemyShip, damage: float, lateral: float) -> void:
	var proj := Projectile.new()
	proj.from_player = false
	proj.damage = damage
	proj.source = enemy
	proj.battlefield = self
	## Fix: Mündung an der echten Bugspitze (EnemyShip.muzzle_pos) statt dem
	## festen Pixel-Offset (-9, 4), der bei großen Schiffen im Rumpf lag.
	var start: Vector2 = enemy.muzzle_pos()
	var aim: Vector2 = player.global_position + Vector2(0.0, lateral)
	var dir := (aim - start).normalized()
	proj.setup(dir, 300.0, start, start.distance_to(aim))
	projectiles_node.add_child(proj)


func spawn_enemy_ring_shot(enemy: EnemyShip, damage: float, angle: float) -> void:
	var proj := Projectile.new()
	proj.from_player = false
	proj.damage = damage
	proj.source = enemy
	proj.battlefield = self
	var start: Vector2 = enemy.global_position
	var dir := Vector2.from_angle(angle)
	proj.setup(dir, 260.0, start, 900.0)
	projectiles_node.add_child(proj)


func on_projectile_impact(proj: Projectile) -> void:
	if proj.from_player:
		# Ziel kann sterben und freigegeben werden, bevor das Projektil
		# einschlägt — erst Validität, dann Cast (as-Cast schlägt bei
		# freed-Objekten vorher auf).
		var tgt = proj.target
		if tgt != null and is_instance_valid(tgt) and not tgt.dead:
			var t: EnemyShip = tgt
			var res := hit_enemy(t, proj.damage, proj.opts)
			if proj.weapon_runtime != null and (res["killed"] or res["shield_broken"]):
				# Rail-Beschleuniger: Schildbruch oder Kill kürzt die laufende
				# Abklingzeit sofort um 50 % (Spec §2.3).
				proj.weapon_runtime.cooldown_left *= 0.5
		else:
			vfx.impact(proj.global_position, true)
	else:
		if player != null and not player.dead:
			# Quelle kann zerstört und freigegeben sein, bevor ihr Projektil
			# den Aufprallpunkt erreicht — bewusst untypisiert, damit der
			# Typ-Check kein freed-Objekt mehr explodieren lässt.
			var src = proj.source
			if src != null and not is_instance_valid(src):
				src = null
			# Tatsächliche Trefferposition durchreichen — VFX sitzt am
			# Einschlag, nicht an einem festen Offset am Schiff.
			player.take_hit(proj.damage, src, proj.global_position)
		else:
			vfx.impact(proj.global_position, false)


## Zentraler Schadensfluss gegen Gegner: Schild vor Hülle (Spec §2.1), Krit pro
## Treffer, Ketten-Überladung, Siphon, Splitter-Volleys.
func hit_enemy(enemy: EnemyShip, base_damage: float, opts: Dictionary = {}) -> Dictionary:
	var result := {"killed": false, "shield_broken": false}
	if enemy == null or enemy.dead or enemy.is_queued_for_deletion():
		return result
	var dmg := base_damage * float(opts.get("mult", 1.0)) * enemy.overload_mult
	enemy.overload_mult = 1.0
	var shield_bonus := float(opts.get("shield_bonus_pct", 0.0))
	if shield_bonus > 0.0 and enemy.shield > 0.0:
		dmg *= 1.0 + shield_bonus / 100.0
	if opts.get("siphon", false):
		if player != null and player.shield >= player.max_shield - 0.01:
			dmg += float(opts.get("siphon_bonus", 6.0))
		else:
			player.add_shield(float(opts.get("siphon_gain", 2.0)))
	## Krit-Chip (P2b2): Waffen-lokale Bonus-Chance/-Schaden im globalen Roll.
	var crit_chance := RunState.get_stat(StatType.Type.CRIT_CHANCE) + float(opts.get("chip_crit_bonus", 0.0))
	if not opts.get("no_crit", false) and _rng.randf() * 100.0 < crit_chance:
		dmg *= 1.0 + (RunState.get_stat(StatType.Type.CRIT_DAMAGE) + float(opts.get("chip_crit_dmg_bonus", 0.0))) / 100.0
	var dealt := dmg  # tatsächlicher Schaden vor Schild-Absorption (Saug/Splash-Basis)
	## Brecher-Chip (P2b2): der Schild absorbiert X % weniger — der Rest
	## durchdringt direkt zur Hülle.
	var pierce := float(opts.get("chip_pierce_pct", 0.0)) / 100.0
	var shield_broken := false
	if enemy.shield > 0.0:
		var absorbed := minf(enemy.shield, dmg)
		if pierce > 0.0:
			absorbed *= 1.0 - pierce
		enemy.shield -= absorbed
		dmg -= absorbed
		if enemy.shield <= 0.0:
			enemy.shield = 0.0
			shield_broken = true
			vfx.shield_break(enemy.global_position)
			add_trauma(0.12)
	if dmg > 0.0:
		enemy.hull -= dmg
		enemy.flash_hit()
	var hit_pos: Vector2 = enemy.global_position + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0))
	if shield_broken:
		vfx.shield_impact(hit_pos)
	else:
		vfx.impact(hit_pos, true)
	if enemy.hull <= 0.0:
		_kill_enemy(enemy)
		result["killed"] = true
	elif shield_broken:
		result["shield_broken"] = true
	## --- Chip-on-Hit (P2b2) — nur Primärtreffer, keine Kettenreaktionen ------
	if not opts.get("chip_secondary", false):
		var rt = opts.get("weapon_runtime")
		## Resonanz-Chip: +1 Stapel je Treffer dieser Waffe (Cap, Reset bei Kampfstart).
		if rt != null and is_instance_valid(rt) and not enemy.dead:
			rt.resonance_stacks = mini(int(rt.resonance_stacks) + 1, ChipsDB.RESONANCE_MAX)
		## Saug-Chip: X %% des Schadens heilen die Hülle (Cap pro Kampf).
		var ls_pct := float(opts.get("chip_lifesteal_pct", 0.0))
		if ls_pct > 0.0 and player != null and is_instance_valid(player) and not player.dead:
			var cap := float(opts.get("chip_lifesteal_cap", 0.0))
			var heal := minf(dealt * ls_pct / 100.0, maxf(cap - _chip_lifesteal_used, 0.0))
			if heal > 0.0:
				_chip_lifesteal_used += heal
				player.repair(heal)
		## Kryo-Chip: Ziel-Angriffstempo langsamer (Cap: ein Slow pro Ziel —
		## Dauer wird aufgefrischt, Faktor stapelt NICHT).
		var slow_pct := float(opts.get("chip_slow_pct", 0.0))
		if slow_pct > 0.0 and not enemy.dead:
			enemy.apply_chip_slow(slow_pct, float(opts.get("chip_slow_duration", 2.0)))
		## Splitter-Chip: Splash an angrenzende Gegner.
		var splash_pct := float(opts.get("chip_splash_pct", 0.0))
		if splash_pct > 0.0 and not enemy.dead:
			_chip_splash(enemy, dealt, splash_pct)
		## Instabiler Resonanzkern (P2c): 10 % Chance pro eigenem Treffer auf
		## 3 Hülle Selbstschaden — Trade-off des +100 %-Schadens (TODO(balancing)).
		var self_chance := RunState.artifact_effect(&"self_damage_chance")
		if self_chance > 0.0 and player != null and is_instance_valid(player) and not player.dead:
			if _rng.randf() * 100.0 < self_chance:
				player.take_hit(RunState.artifact_effect(&"self_damage"), null, enemy.global_position)
	_chain_jump(enemy, base_damage, opts)
	_splitter_check(enemy, opts)
	return result


## Splitter-Chip (P2b2): X %% des Schadens als Splash auf angrenzende Gegner
## (Basis-Radius 120 px, Kaskaden-Kondensator +80 %% — P2c; kein Crit,
## chip_secondary — damit kein Splash/Saug/Slow aus dem Splash entsteht).
const SPLASH_RADIUS := 120.0


func _chip_splash(source: EnemyShip, dealt: float, pct: float) -> void:
	var radius := SPLASH_RADIUS * (1.0 + RunState.artifact_effect(&"splash_radius"))
	for e in enemies_node.get_children():
		if e == source or not (e is EnemyShip) or e.dead or e.is_queued_for_deletion():
			continue
		if e.global_position.distance_to(source.global_position) <= radius:
			hit_enemy(e, dealt * pct / 100.0, {"no_crit": true, "chip_secondary": true})


## Bogen-Emitter: Ketten-Übersprung auf bis zu 2 weitere Gegner (je 65 %),
## jeder Übersprung überlädt das Ziel für den nächsten Treffer (+15 %).
func _chain_jump(source_enemy: EnemyShip, base_damage: float, opts: Dictionary) -> void:
	var jumps := int(opts.get("chain_left", 0))
	if jumps <= 0:
		return
	var chain_mult := float(opts.get("chain_mult", 0.65))
	var next := nearest_enemy_excluding(source_enemy)
	if next == null:
		return
	var chain_opts := opts.duplicate()
	chain_opts["chain_left"] = jumps - 1
	chain_opts.erase("weapon_runtime")  # Rail-Rückkanal gilt nur für den Primärschuss
	## Chip-Effekte (P2b2) gelten nur für den Primärtreffer — der Ketten-
	## Übersprung erzeugt keinen Splash/Saug/Slow und keine Resonanz-Stapel.
	for key in chain_opts.keys():
		if String(key).begins_with("chip_"):
			chain_opts.erase(key)
	vfx.beam(source_enemy.global_position, next.global_position, ArtDeco.SLATE, true)
	var res := hit_enemy(next, base_damage * chain_mult, chain_opts)
	if not res["killed"]:
		next.overload_mult += 0.15


## Streusalven-Werfer: >= 3 Treffer desselben Volleys auf ein Ziel lösen eine
## Sekundär-Detonation mit Flächenschaden an allen Gegnern aus.
func _splitter_check(enemy: EnemyShip, opts: Dictionary) -> void:
	if not opts.has("volley_id") or enemy.dead:
		return
	var volley: int = int(opts["volley_id"])
	enemy.volley_counts[volley] = int(enemy.volley_counts.get(volley, 0)) + 1
	if int(enemy.volley_counts[volley]) == int(opts.get("detonation_min_hits", 3)):
		var dmg := float(opts.get("detonation_damage", 10.0))
		vfx.detonation(enemy.global_position)
		add_trauma(0.2)
		for child in enemies_node.get_children():
			var e := child as EnemyShip
			if e != null and not e.dead and not e.is_queued_for_deletion():
				if e != enemy:
					hit_enemy(e, dmg, {"no_crit": true})


func nearest_enemy_excluding(exclude: EnemyShip) -> EnemyShip:
	var best: EnemyShip = null
	var best_dist := INF
	for child in enemies_node.get_children():
		var enemy := child as EnemyShip
		if enemy == null or enemy.dead or enemy.is_queued_for_deletion() or enemy == exclude:
			continue
		var d: float = exclude.global_position.distance_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best


func _kill_enemy(enemy: EnemyShip) -> void:
	## Bergungs-Scanner (Spec §2.4): +10 % Credits pro Stapel (M4b);
	## Schrott-Alchemist (P2c): +50 % Kill-Credits.
	if enemy == boss:
		boss = null  # Bossbalken im HUD blendet sich damit automatisch aus
	## Einheitliche Credit-Skalierung (Messreihe-3-Beschluss): Item- und
	## Artefakt-Effekte addieren sich in RunState.effect_total.
	var credits := int(round(float(enemy.data.credits) * (1.0 + RunState.effect_total(&"credits_mult") + RunState.effect_total(&"kill_credits"))))
	RunState.add_credits(credits)
	RunState.kills += 1
	Events.enemy_killed.emit(enemy.data.id)
	vfx.kill_burst(enemy.global_position)
	add_trauma(0.5 if enemy.data.is_boss else 0.25)
	enemy.kill()


func _on_enemy_died(_enemy: EnemyShip) -> void:
	pass  # Credits/VFX passieren in _kill_enemy; Hook fürs Gamelog (M6)


func _on_player_defeated() -> void:
	if not battle_active:
		return
	battle_active = false
	_clear_projectiles()
	Events.battle_ended.emit(current_node, false, battle_time)
	battle_over.emit(false, battle_time)


## Räumt alle fliegenden Projektile (Sieg-/Niederlage-Schnitt, M4b-Fix).
func _clear_projectiles() -> void:
	for child in projectiles_node.get_children():
		child.queue_free()
