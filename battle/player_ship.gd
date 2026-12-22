class_name PlayerShip
extends Sprite2D
## Statischer Spielerkreuzer (Spec §1.1): links unten, 4 Waffenslots, Waffen feuern
## automatisch (Spec §2.3), Schaden trifft Schild vor Hülle (Spec §2.1), Reflektor
## wirft einen Anteil des erlittenen Schadens zurück (Spec §2.8).

signal defeated

const MAX_SLOTS := 4
## Schiffsskalierung (Pixel-Umbau): kompakte Seitenansicht — 36x22 Basis
## x 2.0 = 72x44 px auf dem Schirm (Design-Vorgabe: 24x16 bis 40x24 Basis).
const PLAYER_SCALE := 2.0
## Echtes Pixel-Sprite (Art-Déco-Palette, Bug nach rechts) — Dateiname/Größe
## bleiben stabil, Austausch per PNG oder tools/gen_sprites.py.
const PLAYER_TEXTURE := preload("res://assets/sprites/player_cruiser.png")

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

## Kompakte Statusanzeige am Schiff (Nutzerbrief „kompakt an den Schiffen“):
## Schild-/Hüllenbalken über dem Bug — gleiche Funktionsfarben/Formensprache
## wie die Gegner-MiniBalken (enemy_ship.gd, MiniBars), harte Pixel-Kanten.
const BAR_BG := Color(0.05, 0.07, 0.05)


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


## Sichtbare Trefferzone (Pixel-Umbau): Rechteck exakt passend zur skalierten
## Sprite-Silhouette (36x22 x PLAYER_SCALE = 72x44 px), nur 4 px eingezogen —
## die Hitbox liegt präzise AUF dem sichtbaren Sprite.
func contains_point(p: Vector2) -> bool:
	if texture == null:
		return false
	var half := texture.get_size() * 0.5 * PLAYER_SCALE - Vector2(4.0, 4.0)
	if half.x <= 0.0 or half.y <= 0.0:
		return false
	var d := (p - global_position).abs()
	return d.x <= half.x and d.y <= half.y


func setup(p_battlefield: Battlefield, pos: Vector2) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	battlefield = p_battlefield
	position = pos.round()
	max_hull = RunState.get_stat(StatType.Type.HULL)
	hull = max_hull
	max_shield = RunState.get_stat(StatType.Type.SHIELD)
	shield = max_shield
	texture = PLAYER_TEXTURE  # echtes Pixel-Sprite (Sprite2D zeichnet selbst)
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
	queue_redraw()  ## Statusbalken live halten (Hülle/Schild ändern sich pro Frame)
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
		## M11: Chip-Tempo aus der Mechanik-Registry (systems/mechanics.gd).
		rt.cooldown_left -= delta * attack_speed * (1.0 + rt.tempo_bonus / 100.0) * (1.0 + Mechanics.chip_tempo_pct(_slots.find(rt)) / 100.0)
		if rt.cooldown_left <= 0.0:
			if _try_fire(rt):
				rt.cooldown_left = rt.data.cooldown(rt.tier)


## Statusbalken über dem Spieler-Schiff (lokal, skaliert mit 2.0 — eine
## lokale Einheit = 2 Bildschirm-Pixel): Schild oberhalb, Hülle darunter,
## je 1 px dunkler Umrandung wie bei den Gegnern. Keine Zahlen (kompakt —
## Live-Werte stehen im HUD links), weg beim Tod.
func _draw() -> void:
	if texture == null or dead:
		return
	var w: float = texture.get_size().x * 0.75   ## kompakt: 3/4 der Sprite-Breite
	var y: float = -texture.get_size().y * 0.5 - 2.0
	if max_shield > 0.0:
		draw_rect(Rect2(-w * 0.5 - 0.5, y - 0.5, w + 1.0, 2.0), BAR_BG)
		draw_rect(Rect2(-w * 0.5, y, w * clampf(shield / maxf(max_shield, 1.0), 0.0, 1.0), 1.0), ArtDeco.SHIELD)
		y -= 3.0
	draw_rect(Rect2(-w * 0.5 - 0.5, y - 0.5, w + 1.0, 2.5), BAR_BG)
	draw_rect(Rect2(-w * 0.5, y, w * clampf(hull / maxf(max_hull, 1.0), 0.0, 1.0), 1.5), ArtDeco.HULL)


func add_weapon(weapon: WeaponData, tier: int) -> Dictionary:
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
	for i in _slots.size():
		var rt = _slots[i]
		if rt == null:
			infos.append({"name": "— leer —", "tier": 0, "frac": 0.0, "id": &"", "sockets": 0, "chips": []})
		else:
			var frac: float = clampf(rt.cooldown_left / maxf(rt.data.cooldown(rt.tier), 0.01), 0.0, 1.0)
			infos.append({
				"name": rt.data.display_name, "tier": rt.tier, "frac": frac, "id": rt.data.id,
				"sockets": rt.data.socket_count(rt.tier),   ## M5: Sockel-Reihe an der Kachel
				"chips": RunState.chips_in_slot(i),          ## M5: Chip-Icons + Abnahme per Klick
			})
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


## Mündung je Waffen-Slot in lokalen Sprite-Koordinaten (36x22, Seitenansicht,
## Bug nach RECHTS): Slot 0/1 obere/untere Flügel-Aufnahme (Ion-Pixel im Sprite
## bei x=13, y=±7), Slot 2/3 obere/untere Bug-Mündung (x=17, y=±1). Alle
## Mündungen zeigen in Flugrichtung (+X) — passend zur Seitenansicht.
func _slot_muzzle_local(slot_i: int) -> Vector2:
	match slot_i:
		0:
			return Vector2(13.0, -7.0)
		1:
			return Vector2(13.0, 7.0)
		2:
			return Vector2(17.0, -1.0)
		_:
			return Vector2(17.0, 1.0)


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
	## --- M11: Mechanik-Logik wohnt in systems/mechanics.gd ---------------
	## Chip-Slot-Index (unklemmt — chip_ids behandelt -1 selbst als leer).
	var rt_slot := _slots.find(rt)
	## Turbo-Malus + Resonanz-Stapel (vorher inline in diesem match-Fokus).
	dmg *= Mechanics.chip_damage_mult(rt_slot, rt.resonance_stacks)
	## Treffer-Effekte (Splash/Slow/Pierce/Saug/Krit) in die Optionen übersetzen.
	Mechanics.apply_chip_opts(rt_slot, rt, opts)
	## Waffen-Mechanik (mechanic_id) auslösen.
	Mechanics.fire_weapon(rt, {
		"battlefield": battlefield,
		"muzzle": muzzle,
		"target": target,
		"dmg": dmg,
		"opts": opts,
		"player_scale": PLAYER_SCALE,
		"slots": _slots,
	})
	## Kaskaden-Chip: Abklingzeit aller anderen Waffen kürzen.
	Mechanics.apply_cascade(rt_slot, rt, _slots)
	battlefield.vfx.muzzle(muzzle, true)
	return true


## Kampf-Gedächtnis der Waffen zurücksetzen — Resonanz stapelt nur pro Kampf.
func reset_battle_memory() -> void:
	for rt in _slots:
		if rt != null:
			rt.resonance_stacks = 0


