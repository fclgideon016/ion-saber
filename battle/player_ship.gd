class_name PlayerShip
extends Sprite2D
## Statischer Spielerkreuzer (Spec §1.1): links unten, 4 Waffenslots, Waffen feuern
## automatisch (Spec §2.3), Schaden trifft Schild vor Hülle (Spec §2.1), Reflektor
## wirft einen Anteil des erlittenen Schadens zurück (Spec §2.8).

signal defeated

const MAX_SLOTS := 4
## Schiffsskalierung (M4b): prägnante Größe im Pixel-Raster (36x22 -> ~108x66).
const PLAYER_SCALE := 3.0

var battlefield: Battlefield
var hull: float
var max_hull: float
var shield: float
var max_shield: float
var dead := false
var _slots: Array = []  ## MAX_SLOTS Einträge aus WeaponRuntime (oder null)
var _flash_time: float = 0.0
var _stutter: Vector2 = Vector2.ZERO
## Todesanimation (M4b): Wrack brennt ~1,2 s (Detonations-Frames + Screenshake),
## danach erst das Niederlage-Overlay.
const DEATH_DURATION := 1.2
var _death_time := 0.0
var _death_step := -1
var _death_emitted := false


class WeaponRuntime:
	## Laufzustand eines Waffenslots: Tier, Abklingzeit und Mechanik-Gedächtnis.
	var data: WeaponData
	var tier := 1
	var cooldown_left := 0.0
	var shot_counter := 0
	## Impuls-Repeater: Rhythmus-Salve erhöht das Waffentempo bis Kampfende.
	var tempo_bonus := 0.0
	## Phasen-Lanze: Fokus-Eskalation auf dasselbe Ziel.
	var focus_stacks := 0
	var focus_target: EnemyShip = null
	## Resonanz-Chip (P2b2): +Schaden je Treffer, Reset bei Kampfstart.
	var resonance_stacks := 0


## Sichtbare Trefferzone (Spec §3, Hitbox-Fix): Rechteck exakt passend zur
## skalierten Schiffs-Silhouette (36x22 x PLAYER_SCALE = 108x66 px), nur 4 px
## eingezogen — die Hitbox liegt damit präzise AUF dem sichtbaren Schiff.
## Art-Déco-Umbau: der Sprite2D trägt eine TRANSPARENTE Platzhalter-Textur in
## den früheren Texturmaßen — Hitbox-Mechanik (texture.get_size()) bleibt
## exakt identisch; gezeichnet wird als Vektor-Polygon in _draw().
func contains_point(p: Vector2) -> bool:
	if texture == null:
		return false
	var half := texture.get_size() * 0.5 * PLAYER_SCALE - Vector2(4.0, 4.0)
	if half.x <= 0.0 or half.y <= 0.0:
		return false
	var d := (p - global_position).abs()
	return d.x <= half.x and d.y <= half.y


## Art-Déco-Silhouette (gestufte Flügel, Messing-Zierleisten, Bug-Medallion),
## gezeichnet in den lokalen Textur-Koordinaten (36x22, Bug oben) — plus die
## 4 Waffen-Aufnahmen (rein visuell): besetzte Slots leuchten ION-grün.
func _draw() -> void:
	ArtDeco.draw_player_cruiser(self)
	var occupied := []
	for i in MAX_SLOTS:
		occupied.append(i < _slots.size() and _slots[i] != null)
	ArtDeco.draw_player_weapon_sockets(self, occupied)


func setup(p_battlefield: Battlefield, pos: Vector2) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	battlefield = p_battlefield
	position = pos.round()
	max_hull = RunState.get_stat(StatType.Type.HULL)
	hull = max_hull
	max_shield = RunState.get_stat(StatType.Type.SHIELD)
	shield = max_shield
	texture = ArtDeco.transparent_texture(Vector2i(36, 22))
	scale = Vector2(PLAYER_SCALE, PLAYER_SCALE)
	_slots = []
	for i in MAX_SLOTS:
		_slots.append(null)
	# Item-Käufe (Werft) wirken sofort auf die Maximalwerte.
	Events.stats_changed.connect(refresh_maxes)


func _process(delta: float) -> void:
	if dead:
		_process_death(delta)
		return
	if _flash_time > 0.0:
		_flash_time -= delta
		if _flash_time <= 0.0:
			modulate = Color(1.0, 1.0, 1.0)
			offset = Vector2.ZERO
		else:
			modulate = Color(1.8, 1.5, 1.5)
			offset = _stutter
	# Regeneration läuft kontinuierlich (Spec §2.8).
	hull = minf(hull + RunState.get_stat(StatType.Type.HULL_REGEN) * delta, max_hull)
	## Aegis-Inverter (P2c): Schildregen 0 via Flat-Modifier — negativ klemmen,
	## damit der Schild nicht ABBAUT.
	var regen := maxf(RunState.get_stat(StatType.Type.SHIELD_REGEN), 0.0)
	shield = minf(shield + regen * delta, max_shield)
	if not battlefield.battle_active:
		return
	var attack_speed := RunState.get_stat(StatType.Type.ATTACK_SPEED) / 100.0
	for rt in _slots:
		if rt == null:
			continue
		rt.cooldown_left -= delta * attack_speed * (1.0 + rt.tempo_bonus / 100.0) * (1.0 + _chip_tempo_pct(rt) / 100.0)
		if rt.cooldown_left <= 0.0:
			if _try_fire(rt):
				rt.cooldown_left = rt.data.cooldown(rt.tier)


func add_weapon(weapon: WeaponData, tier: int) -> Dictionary:
	## Rein visuell: Waffen-Aufnahmen in _draw() nach dem Kauf aktualisieren
	## (queue_redraw wirkt erst nach dem synchronen Ende dieser Methode).
	queue_redraw()
	## Kauf-Regel (Spec §2.3; Messreihe-2-Beschluss: höhere Tierstufen direkt
	## kaufbar): Unbesessene Waffe -> ablegen. Bereits besessen -> die höchste
	## Kopie wird DIREKT auf die gekaufte (nächsthöhere) Tierstufe aufgewertet
	## — unabhängig von freien Slots. Slots voll + unbekannte Waffe ->
	## Slot-voll-Ablehnung.
	var owned_tier := highest_tier_of(weapon.id)
	if owned_tier > 0:
		if tier <= owned_tier:
			Events.weapon_purchase_rejected.emit(weapon.id, &"tier_zu_niedrig")
			return {"ok": false, "reason": &"tier_zu_niedrig"}
		for i in MAX_SLOTS:
			var rt = _slots[i]
			if rt != null and rt.data.id == weapon.id and rt.tier == owned_tier:
				rt.tier = tier
				Events.weapon_merged.emit(weapon.id, owned_tier, tier)
				battlefield.add_trauma(0.12)
				return {"ok": true, "merged": true, "tier": tier}
		Events.weapon_purchase_rejected.emit(weapon.id, &"slots_voll")
		return {"ok": false, "reason": &"slots_voll"}
	for i in MAX_SLOTS:
		if _slots[i] == null:
			var rt := WeaponRuntime.new()
			rt.data = weapon
			rt.tier = tier
			_slots[i] = rt
			Events.weapon_acquired.emit(weapon.id, tier)
			return {"ok": true, "merged": false, "slot": i}
	Events.weapon_purchase_rejected.emit(weapon.id, &"slots_voll")
	return {"ok": false, "reason": &"slots_voll"}


## Tooltip-Daten für HUD-Waffen-Kachel i (M4d) — null bei leerem Slot.
## Muss NACH setup() gerufen werden (Tooltip.instance existiert dann).
func get_slot_tooltip(i: int):
	if i < 0 or i >= _slots.size() or _slots[i] == null:
		return null
	var rt = _slots[i]
	var lines: Array = Tooltip.weapon_lines(rt.data, rt.tier)
	lines.append(_socket_chip_line(i, rt))
	return {"title": rt.data.display_name, "lines": lines}


## Hat der Slot eine Waffe mit freiem Sockel? (P2b1)
func slot_has_free_socket(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slots.size() or _slots[slot_index] == null:
		return false
	var rt = _slots[slot_index]
	return RunState.free_sockets(slot_index, rt.data.socket_count(rt.tier)) > 0


## Freie Sockelplätze über alle belegten Slots (P2b1) — 0 = alle voll.
func total_free_sockets() -> int:
	var total := 0
	for i in _slots.size():
		if _slots[i] != null:
			var rt = _slots[i]
			total += RunState.free_sockets(i, rt.data.socket_count(rt.tier))
	return total


## Erster Slot mit freiem Sockel (P2b1) — -1, wenn kein Slot frei ist.
func first_free_socket_slot() -> int:
	for i in _slots.size():
		if slot_has_free_socket(i):
			return i
	return -1


## Bevorzugter Slot fürs Bot-Socketing (P2b3-Follow-up): erster Slot, dessen
## Waffe in preferred_ids steht (Rangfolge, z. B. Build-Kernwaffen nach Score)
## und einen freien Sockel hat; sonst erster freier Slot; sonst -1.
func preferred_socket_slot(preferred_ids: Array) -> int:
	for wid in preferred_ids:
		for i in _slots.size():
			if _slots[i] != null and _slots[i].data.id == wid and slot_has_free_socket(i):
				return i
	return first_free_socket_slot()


## Chip einstecken (P2b1): Validierung + Event (Gamelog) + RunState-Buchung.
func socket_chip(slot_index: int, chip_id: StringName) -> bool:
	if not slot_has_free_socket(slot_index):
		return false
	RunState.socket_chip(slot_index, chip_id)
	Events.chip_socketed.emit(chip_id, slot_index)
	return true


## Sockel-Chip-Zeile (P2a): zeigt eingesteckte Chips bzw. „leer“-Platzhalter.
## Equipping folgt in P2b (Chip-Picker + Klick auf Waffen-Kachel).
func _socket_chip_line(i: int, rt: WeaponRuntime) -> Dictionary:
	var names: Array[String] = []
	for chip_id in RunState.chips_in_slot(i):
		var chip: ChipData = ChipsDB.get_by_id(chip_id)
		names.append(chip.display_name if chip != null else String(chip_id))
	var total: int = rt.data.socket_count(rt.tier)
	while names.size() < total:
		names.append("leer")
	return {"text": "Chips: %s" % " / ".join(names), "color": ArtDeco.MUTED}


func get_slot_info() -> Array:
	var infos: Array = []
	for rt in _slots:
		if rt == null:
			infos.append({"name": "— leer —", "tier": 0, "frac": 0.0})
		else:
			var frac: float = clampf(rt.cooldown_left / maxf(rt.data.cooldown(rt.tier), 0.01), 0.0, 1.0)
			infos.append({"name": rt.data.display_name, "tier": rt.tier, "frac": frac})
	return infos


## Höchste besessene Tierstufe einer Waffe (0 = nicht im Besitz) —
## Basis für Werft-Angebote (Kauf = Kopie dieser Stufe, Merge immer kaufbar).
func highest_tier_of(weapon_id: StringName) -> int:
	var best := 0
	for rt in _slots:
		if rt != null and rt.data.id == weapon_id:
			best = maxi(best, rt.tier)
	return best


## Maximalwerte nach Stat-Änderung (Item-Kauf) neu ableiten; aktuelle Werte
## passieren die neuen Maxima nicht (keine rückwirkende Anhebung).
func refresh_maxes() -> void:
	max_hull = RunState.get_stat(StatType.Type.HULL)
	hull = minf(hull, max_hull)
	max_shield = RunState.get_stat(StatType.Type.SHIELD)
	shield = minf(shield, max_shield)
	Events.hull_changed.emit(hull, max_hull)
	Events.shield_changed.emit(shield, max_shield)


## Werft-Reparatur (M4b): Hülle wird NUR hier zwischen Kämpfen wiederhergestellt.
func repair(hp: float) -> void:
	if dead:
		return
	hull = minf(hull + hp, max_hull)
	Events.hull_changed.emit(hull, max_hull)


## Schild füllt sich zwischen Kämpfen kostenlos vollständig auf (M4b) —
## Hülle bewusst NICHT (nur Reparatur in der Werft).
func refill_shield() -> void:
	shield = max_shield
	Events.shield_changed.emit(shield, max_shield)


func add_shield(amount: float) -> void:
	if dead:
		return
	shield = minf(shield + amount, max_shield)


## source bewusst untypisiert (EnemyShip oder null/freed) — der Reflektor-
## Kanal prüft selbst auf Validität, bevor er zurückschlägt.
func take_hit(amount: float, source = null, hit_pos = null) -> void:
	## Schaden zählt nur im aktiven Kampf — nach dem Sieg (Kampfende) treffen
	## nachkommende Projektile nicht mehr (Fix: nachträgliche Tode/Hänger).
	if dead or not battlefield.battle_active:
		return
	## VFX am tatsächlichen Einschlag (globale Koordinate), Fallback = Schiffszentrum.
	var vfx_pos: Vector2 = hit_pos if hit_pos != null else global_position
	var remaining := amount
	if shield > 0.0:
		var absorbed := minf(shield, remaining)
		shield -= absorbed
		remaining -= absorbed
		battlefield.vfx.shield_impact(vfx_pos)
		if shield <= 0.0:
			shield = 0.0
			battlefield.vfx.shield_break(global_position)
			battlefield.add_trauma(0.25)
	if remaining > 0.0:
		hull -= remaining
		_flash_time = 0.08
		_stutter = Vector2(2.0, 0.0) if randf() < 0.5 else Vector2(-2.0, 0.0)
		battlefield.vfx.impact(vfx_pos, false)
		if remaining >= 14.0:
			battlefield.add_trauma(0.3)
	Events.hull_changed.emit(hull, max_hull)
	Events.shield_changed.emit(shield, max_shield)
	# Reflektor: Anteil des erlittenen Schadens geht an den Angreifer (Spec §2.8).
	var reflect_pct := RunState.get_stat(StatType.Type.REFLECTOR)
	if source != null and is_instance_valid(source) and not source.dead and reflect_pct > 0.0:
		battlefield.hit_enemy(source, amount * reflect_pct / 100.0, {"no_crit": true})
	if hull <= 0.0:
		hull = 0.0
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	battlefield.vfx.kill_burst(global_position)
	battlefield.add_trauma(0.7)
	## Todesanimation läuft in _process_death; defeated (=> Niederlage-Overlay)
	## feuert erst, wenn das Wrack ausgebrannt ist.
	_death_time = DEATH_DURATION
	_death_step = -1
	_death_emitted = false


## Pixel-Art-Zerstörung des eigenen Schiffs: Trümmer-Burst, gestaffelte
## Detonations-Frames, kurzer Screenshake und Ausbrennen — analog zu den
## Gegnerschiffen, nur länger sichtbar (Spec §3).
func _process_death(delta: float) -> void:
	if _death_time <= 0.0:
		return
	_death_time -= delta
	var step := int(floor((DEATH_DURATION - _death_time) / 0.3))
	if step > _death_step:
		_death_step = step
		var jitter := Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, 8.0)).round()
		if step % 2 == 0:
			battlefield.vfx.kill_burst(global_position + jitter)
		else:
			battlefield.vfx.detonation(global_position + jitter)
		battlefield.add_trauma(0.22)
	## Ausbrennen: dunkler werdendes Wrack + letztes Zucken im Pixel-Raster.
	modulate = Color(1.0, 1.0 - 0.5 * (1.0 - clampf(_death_time / DEATH_DURATION, 0.0, 1.0)), 1.0 - 0.7 * (1.0 - clampf(_death_time / DEATH_DURATION, 0.0, 1.0)))
	offset = Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)).round() if _death_time > 0.0 else Vector2.ZERO
	if _death_time <= 0.0 and not _death_emitted:
		_death_emitted = true
		visible = false
		defeated.emit()


## Mündung je Waffen-Slot in lokalen Textur-Koordinaten (36x22, Bug oben) —
## passend zu den sichtbaren Waffen-Aufnahmen (ArtDeco.draw_player_weapon_
## sockets): Slot 0/1 Flügel steuerbord/backbord, 2/3 Heck. Fix: previously
## feuerten alle Slots aus einer Punkt-Mündung am Bug (Pixel-Ära-Offset).
func _slot_muzzle_local(slot_i: int) -> Vector2:
	match slot_i:
		0:
			return Vector2(11.1, 3.4)
		1:
			return Vector2(-11.1, 3.4)
		2:
			return Vector2(4.0, 8.2)
		_:
			return Vector2(-4.0, 8.2)


func _try_fire(rt: WeaponRuntime) -> bool:
	var target := battlefield.front_target()
	if target == null:
		return false
	## Mündung = Position der sichtbaren Waffen-Aufnahme dieses Slots.
	var slot_i := _slots.find(rt)
	if slot_i < 0:
		slot_i = 0
	var muzzle := global_position + _slot_muzzle_local(slot_i) * PLAYER_SCALE
	var dmg := rt.data.damage(rt.tier) * (RunState.get_stat(StatType.Type.DAMAGE) / 100.0)
	var opts: Dictionary = {}
	rt.shot_counter += 1
	## --- Chip-Mechanik (P2b2) -------------------------------------------
	## Turbo-Chip: Trade-off sofort spürbar — Schadens-Malus auf dieselbe Waffe
	## (Tempo-Bonus wirkt im Abklingzeit-Tick über _chip_tempo_pct).
	if &"turbo_chip" in _chip_ids(rt):
		dmg *= 1.0 - ChipsDB.TEMPO_DMG_PENALTY / 100.0
	## Resonanz-Chip: +X % Schaden je Stapel (Stapel wachsen in hit_enemy).
	dmg *= 1.0 + float(rt.resonance_stacks) * ChipsDB.RESONANCE_PER_HIT / 100.0
	## Treffer-Effekte (Splash/Slow/Pierce/Saug/Krit) in die Optionen übersetzen.
	_apply_chip_opts(rt, opts)
	match rt.data.mechanic_id:
		&"rhythm_salvo":
			# Jeder 4. Schuss: Doppelsalve (2x 80 %), +3 % Waffentempo bis max. +30 %.
			if rt.shot_counter % int(rt.data.mechanic_params.get("every_n", 4)) == 0:
				opts["mult"] = float(rt.data.mechanic_params.get("salvo_mult", 0.8))
				rt.tempo_bonus = minf(rt.tempo_bonus + float(rt.data.mechanic_params.get("tempo_per_proc", 3.0)), float(rt.data.mechanic_params.get("tempo_max", 30.0)))
				battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
				battlefield.spawn_player_shot(rt, muzzle + Vector2(0.0, 7.0) * PLAYER_SCALE, target, dmg, opts)
			else:
				battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"chain_jump":
			opts["chain_left"] = int(rt.data.mechanic_params.get("max_jumps", 2))
			opts["chain_mult"] = float(rt.data.mechanic_params.get("jump_mult", 0.65))
			battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"armor_piercing":
			opts["shield_bonus_pct"] = float(rt.data.mechanic_params.get("shield_bonus_pct", 40.0))
			battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"splitter_focus":
			# 4 Mikro-Projektile auf zufällige Ziele; >= 3 auf demselben Ziel -> Detonation.
			var volley := battlefield.next_volley_id()
			opts["volley_id"] = volley
			opts["detonation_min_hits"] = int(rt.data.mechanic_params.get("detonation_min_hits", 3))
			opts["detonation_damage"] = float(rt.data.mechanic_params.get("detonation_damage", 10.0))
			for i in int(rt.data.mechanic_params.get("projectiles", 4)):
				var t := battlefield.random_target()
				if t == null:
					break
				battlefield.spawn_player_shot(rt, muzzle, t, dmg, opts)
		&"focus_escalation":
			# Fokus-Eskalation: +20 % pro Stapel (max. +100 %), bei Zielwechsel Halbierung.
			var mult := 1.0 + (float(rt.data.mechanic_params.get("stack_bonus", 20.0)) / 100.0) * float(rt.focus_stacks)
			battlefield.fire_beam(rt, muzzle, target, dmg * mult, opts)
			if rt.focus_target == target:
				rt.focus_stacks = mini(rt.focus_stacks + 1, int(rt.data.mechanic_params.get("max_stacks", 5)))
			else:
				rt.focus_stacks = int(ceilf(rt.focus_stacks * float(rt.data.mechanic_params.get("keep_on_switch", 0.5))))
			rt.focus_target = target
		&"siphon":
			opts["siphon"] = true
			opts["siphon_bonus"] = float(rt.data.mechanic_params.get("overflow_bonus_damage", 6.0))
			battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
		&"impulse_cascade":
			# Jeder 3. Schuss kürzt die laufende Abklingzeit der nächsten Waffe um 25 %
			# (bei Solo-Waffe die eigene nächste Abklingzeit).
			var next_rt := _next_runtime(rt)
			if rt.shot_counter % int(rt.data.mechanic_params.get("every_n", 3)) == 0:
				if next_rt != null:
					next_rt.cooldown_left *= 1.0 - float(rt.data.mechanic_params.get("cooldown_cut_pct", 25.0)) / 100.0
				else:
					rt.cooldown_left *= 1.0 - float(rt.data.mechanic_params.get("cooldown_cut_pct", 25.0)) / 100.0
			battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
		_:
			battlefield.spawn_player_shot(rt, muzzle, target, dmg, opts)
	## Kaskaden-Chip: jeder N-te Schuss kürzt die laufende Abklingzeit ALLER
	## anderen Waffen — einmal pro Schuss, kein Selbst-Trigger, keine Kette.
	if rt.shot_counter % ChipsDB.CASCADE_EVERY_N == 0 and &"kaskaden_chip" in _chip_ids(rt):
		for other in _slots:
			if other != null and other != rt and other.cooldown_left > 0.0:
				other.cooldown_left *= 1.0 - ChipsDB.CASCADE_CUT_PCT / 100.0
	battlefield.vfx.muzzle(muzzle, true)
	return true


func _next_runtime(rt: WeaponRuntime) -> WeaponRuntime:
	var idx := _slots.find(rt)
	for step in range(1, MAX_SLOTS):
		var cand = _slots[(idx + step) % MAX_SLOTS]
		if cand != null:
			return cand
	return null


## --- Chip-Mechanik (P2b2) ---------------------------------------------------

## Chip-IDs des Slots einer Waffe (leer bei leerem/unbekanntem Slot).
func _chip_ids(rt: WeaponRuntime) -> Array:
	var idx := _slots.find(rt)
	return RunState.chips_in_slot(idx) if idx >= 0 else []


## Turbo-Chip: +X %% Angriffstempo für genau diese Waffe (Abklingzeit-Tick).
func _chip_tempo_pct(rt: WeaponRuntime) -> float:
	return ChipsDB.TEMPO_BONUS if &"turbo_chip" in _chip_ids(rt) else 0.0


## Kampf-Gedächtnis der Waffen zurücksetzen — Resonanz stapelt nur pro Kampf.
func reset_battle_memory() -> void:
	for rt in _slots:
		if rt != null:
			rt.resonance_stacks = 0


## Treffer-Effekte der Chips in die Optionen übersetzen (Schadenspfad in
## battlefield.hit_enemy). Tempo/Kaskade/Resonanz wirken stattdessen in
## _try_fire; weapon_runtime wandert mit, damit Resonanz-Stapel wachsen können.
func _apply_chip_opts(rt: WeaponRuntime, opts: Dictionary) -> void:
	opts["weapon_runtime"] = rt
	for chip_id in _chip_ids(rt):
		var chip: ChipData = ChipsDB.get_by_id(chip_id)
		if chip == null:
			continue
		match chip.effect_id:
			&"splash":
				opts["chip_splash_pct"] = chip.value_a
			&"slow":
				opts["chip_slow_pct"] = chip.value_a
				opts["chip_slow_duration"] = chip.value_b
			&"shield_pierce":
				opts["chip_pierce_pct"] = chip.value_a
			&"lifesteal":
				opts["chip_lifesteal_pct"] = chip.value_a
				opts["chip_lifesteal_cap"] = chip.value_b
			&"crit":
				opts["chip_crit_bonus"] = chip.value_a
				opts["chip_crit_dmg_bonus"] = chip.value_b
			_:
				pass  # tempo/cascade/resonance sind Waffen-lokal (s. _try_fire)
