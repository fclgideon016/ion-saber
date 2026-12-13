class_name Shipyard
extends CanvasLayer
## Werft (Spec §2.3/§2.4, M4b): Kauf-Station (Raumstation) nach den Knoten 3, 8 und 14.
## 4 zufällige Karten aus dem 17er-Pool (7 Waffen + 10 Items),
## Preise +10 % pro Knoten, höhere Tierstufen direkt kaufbar (Karte zeigt
## Tier+1 besessener Waffen, Messreihe 2), klare SLOT-VOLL-Meldung,
## Chunk-Reparatur (Nutzerbeschluss: 30 HP für fixen Preis, wiederholbar —
## fehlen weniger als 30 HP, wird voll geheilt), Weiter-Button mit
## kostenlosem Schild-Füllung, Reroll (Nutzerbeschluss MR5: 2x pro Besuch,
## 12/25 Credits — frisches Angebot der verbleibenden Karten).

signal shipyard_done

const CARD_COUNT := 4
const PRICE_GROWTH := 0.10          ## +10 % pro Knoten (Spec-Festlegung M4)
## Nutzerbeschluss (nach MR4): Die Reparatur wird NUR EINMALIG pro Werft-
## Besuch angeboten (Button 1x klickbar) — dafür ist der Heilwert deutlich
## höher angesetzt. Messreihe-4-Daten (157 Runs): Gegenfaktisch gedeckelt auf
## 30 HP/Station würden 9 von 24 siegenden Runs sterben (SUSTAIN verliert
## alle Siege), bei 90 HP/Station nur 6 — Ø Reparatur-Bedarf: 85 HP an
## Station 2, 122 HP an Station 3. 90 HP zum bisherigen Satz (0,5 Credits/HP
## = 45 Credits) deckt Station 2 vollständig und Station 3 zu ~74 %.
## fehlen weniger als 120 HP, wird die Hülle einfach voll geheilt.
## MR5-Beschluss (Nutzer, Teilstichprobe 18 Runs): Heilwert 90 → 120 HP,
## Preis satztreu 0,5 Credits/HP → 60 Credits — Station 3 (Ø 110 HP fehlend)
## wird damit voll gedeckt. TODO(balancing): nach MR6 prüfen.
const REPAIR_AMOUNT := 120.0
const REPAIR_COST := 60
## Reroll (Nutzerbeschluss MR5): 2x pro Besuch, fixe Staffel 12/25 Credits
## (kein Inflations-Aufschlag — wie die Reparatur ein Fixpreis-Angebot).
## Das neue Angebot enthält Karten, die in DIESEM Besuch schon gekauft wurden,
## nicht erneut (kein Doppel-Angebot). TODO(balancing): Preise nach MR5 prüfen.
const REROLL_COSTS := [12, 25]
## Einmaligkeit pro Besuch (Nutzerbeschluss): wird in show_shipyard() zurückgesetzt.
var _repair_used := false
## Reroll-Zähler + gekaufte Karten-IDs des aktuellen Besuchs (für den
## Reroll-Pool-Filter): werden in show_shipyard() zurückgesetzt.
var _reroll_count := 0
var _purchased_ids: Array = []
## Messreihe-2-Beschluss: höhere Tierstufen direkt kaufbar (Karte zeigt
## Tier+1 besessener Waffen; Direkt-Upgrade zum Aufpreis statt Kopien-Sammeln).
## Art-Déco-Theme: Farben zentral aus dem Style-Helper (Stil-Umbau).
const BRASS := ArtDeco.BRASS
const ION := ArtDeco.ION
const PARCHMENT := ArtDeco.PARCHMENT
const DANGER := ArtDeco.DANGER

var player: PlayerShip = null
## M6 Bot-Hooks: aktuelle Karten-Angebote [{kind, id, data, price, button}].
## Eine Karte ist genau 1x kaufbar (Button disabled nach Kauf) — der Bot
## nutzt exakt denselben Pfad wie der Maus-Klick (button.pressed.emit()).
var _bot_cards: Array = []

var _layer_root: Control
var _title_label: Label
var _credits_label: Label
var _cards_row: HBoxContainer
var _repair_button: Button
var _reroll_button: Button
var _continue_button: Button


func setup(p_player: PlayerShip) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	player = p_player
	layer = 30
	visible = false


func _ready() -> void:
	_layer_root = Control.new()
	_layer_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_layer_root)
	var dim := ColorRect.new()
	dim.color = ArtDeco.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer_root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 34)
	_title_label.add_theme_color_override("font_color", BRASS)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title_label)

	_credits_label = Label.new()
	_credits_label.add_theme_font_size_override("font_size", 18)
	_credits_label.add_theme_color_override("font_color", ION)
	_credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_credits_label)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 14)
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_cards_row)

	box.add_child(ArtDeco.deco_divider(360.0))  ## Ornament-Trenner unter dem Angebot

	_repair_button = Button.new()
	_repair_button.custom_minimum_size = Vector2(360, 44)
	ArtDeco.style_button(_repair_button, 15)
	_repair_button.pressed.connect(_on_repair)
	box.add_child(_repair_button)

	_reroll_button = Button.new()
	_reroll_button.custom_minimum_size = Vector2(360, 44)
	ArtDeco.style_button(_reroll_button, 15)
	_reroll_button.pressed.connect(_on_reroll)
	box.add_child(_reroll_button)

	_continue_button = Button.new()
	_continue_button.custom_minimum_size = Vector2(360, 44)
	ArtDeco.style_button(_continue_button, 15)
	_continue_button.pressed.connect(_on_continue)
	box.add_child(_continue_button)

	Events.credits_changed.connect(_on_credits_changed)


## Öffnet die Werft nach dem abgeschlossenen Knoten (RunState.node_index zeigt
## bereits auf den NÄCHSTEN Knoten — die Inflation gilt pro erreichtem Knoten).
func show_shipyard() -> void:
	RunState.shipyard_visits += 1
	_repair_used = false  ## Reparatur ist pro Besuch genau 1x möglich
	_reroll_count = 0  ## Reroll ist pro Besuch genau 2x möglich
	_purchased_ids.clear()
	_title_label.text = "IONEN-WERFT — Nach Knoten %d" % (RunState.node_index - 1)
	_on_credits_changed(RunState.credits)
	_build_offers()
	_refresh_repair()
	_refresh_reroll()
	_continue_button.text = "Weiter → Knoten %d" % RunState.node_index
	visible = true


func _on_credits_changed(value: int) -> void:
	_credits_label.text = "Credits: %d" % value
	_refresh_reroll()


## Preis inkl. Inflation: +10 % pro erreichtem Knoten (Knoten 4/7/10 -> x1,3/1,6/1,9).
func _price(base: int) -> int:
	var factor := 1.0 + PRICE_GROWTH * float(RunState.node_index - 1)
	return int(round(float(base) * factor))


## Waffen-Kartenpreis (Messreihe-2-Beschluss: höhere Tierstufen direkt
## kaufbar): Karte zeigt die NÄCHSTE Tierstufe — unbesessen Tier 1, besessen
## Direkt-Upgrade auf Tier+1 zum entsprechenden Aufpreis (volle Preisstaffel).
func _weapon_card_price(weapon: WeaponData) -> int:
	var owned_tier := player.highest_tier_of(weapon.id)
	if owned_tier >= WeaponData.MAX_TIER:
		return 0  # ausgebaut — wird im Angebots-Pool gefiltert
	var tier: int = mini(owned_tier + 1, WeaponData.MAX_TIER) if owned_tier > 0 else 1
	return _price(weapon.price_for_tier(tier))


func _build_offers() -> void:
	_bot_cards.clear()
	for child in _cards_row.get_children():
		child.queue_free()
	var pool: Array = []
	for weapon in WeaponsDB.get_all():
		if player.highest_tier_of(weapon.id) >= WeaponData.MAX_TIER:
			continue  # ausgebaut — keine Karten für Max-Tier-Waffen
		if _purchased_this_visit(&"weapon", weapon.id):
			continue  # Reroll-Filter: gekaufte Karten kommen im Besuch nicht erneut
		pool.append({"kind": &"weapon", "data": weapon})
	for item in ItemsDB.get_all():
		if _purchased_this_visit(&"item", item.id):
			continue  # Reroll-Filter: gekaufte Karten kommen im Besuch nicht erneut
		pool.append({"kind": &"item", "data": item})
	## 4 unterschiedliche Karten ohne Zurücklegen (Fisher-Yates-Auswahl).
	for i in CARD_COUNT:
		var idx := randi() % pool.size()
		var offer: Dictionary = pool[idx]
		pool.remove_at(idx)
		_cards_row.add_child(_make_card(offer))


func _purchased_this_visit(kind: StringName, id: StringName) -> bool:
	for entry in _purchased_ids:
		if entry["kind"] == kind and entry["id"] == id:
			return true
	return false


func _make_card(offer: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 0)
	panel.add_theme_stylebox_override("panel", ArtDeco.card_style())
	ArtDeco.add_double_frame(panel, 4.0)  ## Messing-Doppellinie (Deco-Rahmen)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", BRASS)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var price_label := Label.new()
	price_label.add_theme_font_size_override("font_size", 14)
	price_label.add_theme_color_override("font_color", ION)
	var info := Label.new()
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", PARCHMENT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var status := Label.new()
	status.add_theme_font_size_override("font_size", 12)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(price_label)
	box.add_child(info)
	box.add_child(status)

	var buy := Button.new()
	buy.custom_minimum_size = Vector2(0, 34)
	ArtDeco.style_button(buy, 13)
	box.add_child(buy)

	if offer["kind"] == &"weapon":
		var weapon: WeaponData = offer["data"]
		## Messreihe-2-Beschluss: Karte zeigt die NÄCHSTE Tierstufe —
		## unbesessen Tier 1 (ablegen), besessen Direkt-Upgrade auf Tier+1.
		var owned_tier := player.highest_tier_of(weapon.id)
		var tier: int = mini(owned_tier + 1, WeaponData.MAX_TIER) if owned_tier > 0 else 1
		var price := _weapon_card_price(weapon)
		_bot_cards.append({"kind": &"weapon", "id": weapon.id, "data": weapon, "price": price, "button": buy})
		title.text = "%s — Tier %d" % [weapon.display_name, tier]
		price_label.text = "Preis: %d Credits" % price
		if owned_tier > 0:
			info.text = "DIREKT-UPGRADE: vorhandene Kopie wird zu Tier %d aufgewertet." % tier
		else:
			info.text = "Kauf legt die Waffe in einen freien Slot (Tier 1)."
		Tooltip.instance.attach(panel, weapon.display_name, Tooltip.weapon_lines(weapon, tier))
		buy.text = "Kaufen (%d)" % price
		buy.pressed.connect(func(): _buy_weapon(offer, price, tier, status, buy, price_label))
	else:
		var item: ItemData = offer["data"]
		var price := _price(item.price)
		title.text = item.display_name
		price_label.text = "Preis: %d Credits" % price
		info.text = "Item — max. %d Stapel (aktuell %d)." % [item.max_stacks, RunState.item_stack_count(item.id)]
		Tooltip.instance.attach(panel, item.display_name, Tooltip.item_lines(item))
		buy.text = "Kaufen (%d)" % price
		buy.pressed.connect(func(): _buy_item(offer, price, status, buy, price_label, info))
		_bot_cards.append({"kind": &"item", "id": item.id, "data": item, "price": price, "button": buy})
	return panel


func _buy_weapon(offer: Dictionary, price: int, tier: int, status: Label, buy: Button, price_label: Label) -> void:
	var weapon: WeaponData = offer["data"]
	## Preis beim Klick neu berechnen: frühere Käufe in diesem Werft-Besuch
	## können aus einem Normal-Kauf einen Auto-Merge (Rabatt) gemacht haben.
	price = _weapon_card_price(weapon)
	if price <= 0:
		return  # Waffe ausgebaut (Max-Tier) — sollte nie angeboten werden
	price_label.text = "Preis: %d Credits" % price
	buy.text = "Kaufen (%d)" % price
	if RunState.credits < price:
		status.text = "Nicht genug Credits."
		status.add_theme_color_override("font_color", DANGER)
		return
	var res: Dictionary = player.add_weapon(weapon, tier)
	if not bool(res["ok"]):
		## Slot-voll-Ablehnung (Spec §2.3): klare Meldung, Credits bleiben.
		status.text = "SLOT VOLL — Kauf abgelehnt."
		status.add_theme_color_override("font_color", DANGER)
		return
	RunState.spend_credits(price)
	buy.disabled = true
	_purchased_ids.append({"kind": &"weapon", "id": weapon.id})  ## Reroll-Filter
	if bool(res["merged"]):
		status.text = "AUTO-MERGE → Tier %d!" % int(res["tier"])
		status.add_theme_color_override("font_color", ION)
	else:
		status.text = "Gekauft (Slot %d)." % (int(res["slot"]) + 1)
		status.add_theme_color_override("font_color", PARCHMENT)
	_refresh_repair()


func _buy_item(offer: Dictionary, price: int, status: Label, buy: Button, price_label: Label, info: Label) -> void:
	var item: ItemData = offer["data"]
	if RunState.credits < price:
		status.text = "Nicht genug Credits."
		status.add_theme_color_override("font_color", DANGER)
		return
	if not RunState.add_item(item):
		status.text = "Max. Stapel erreicht (%d)." % item.max_stacks
		status.add_theme_color_override("font_color", DANGER)
		return
	RunState.spend_credits(price)
	buy.disabled = true
	_purchased_ids.append({"kind": &"item", "id": item.id})  ## Reroll-Filter
	status.text = "Gekauft."
	status.add_theme_color_override("font_color", PARCHMENT)
	info.text = "Item — max. %d Stapel (aktuell %d)." % [item.max_stacks, RunState.item_stack_count(item.id)]
	_refresh_repair()


func _refresh_reroll() -> void:
	if _reroll_count >= REROLL_COSTS.size():
		_reroll_button.text = "Neu mischen verbraucht (2x pro Besuch)"
		_reroll_button.disabled = true
		return
	var cost: int = REROLL_COSTS[_reroll_count]
	_reroll_button.text = "Neu mischen (%d Credits)" % cost
	_reroll_button.disabled = RunState.credits < cost


func _on_reroll() -> void:
	if _reroll_count >= REROLL_COSTS.size():
		return
	var cost: int = REROLL_COSTS[_reroll_count]
	if not RunState.spend_credits(cost):
		return
	_reroll_count += 1
	_build_offers()
	_refresh_reroll()
	Events.shipyard_rerolled.emit(cost, _reroll_count)


func _refresh_repair() -> void:
	if player == null:
		return
	var missing := player.max_hull - player.hull
	if missing < 0.5:
		_repair_button.text = "Hülle vollständig"
		_repair_button.disabled = true
		return
	if _repair_used:
		_repair_button.text = "Reparatur verbraucht (1x pro Besuch)"
		_repair_button.disabled = true
		return
	_repair_button.text = "Reparieren +%d HP (%d Credits)" % [int(REPAIR_AMOUNT), REPAIR_COST]
	_repair_button.disabled = RunState.credits < REPAIR_COST


func _on_repair() -> void:
	if player == null or _repair_used:
		return
	var missing := player.max_hull - player.hull
	if missing < 0.5:
		return
	if not RunState.spend_credits(REPAIR_COST):
		return
	_repair_used = true  ## Nutzerbeschluss: nur 1 Chunk pro Werft-Besuch
	player.repair(minf(REPAIR_AMOUNT, missing))
	_refresh_repair()


func _on_continue() -> void:
	## Schild füllt sich zwischen Kämpfen kostenlos; Hülle bleibt persistent.
	if player != null:
		player.refill_shield()
	visible = false
	shipyard_done.emit()


## ---- M6 Bot-Hooks (AutoPilot nutzt dieselben Pfade wie die Maus) ----

func get_bot_cards() -> Array:
	return _bot_cards


func bot_hull_frac() -> float:
	if player == null:
		return 1.0
	return player.hull / maxf(player.max_hull, 1.0)


func bot_repair_cost() -> int:
	## Fixer Preis für die EINMALIGE Reparatur pro Besuch; 0 = Hülle voll,
	## bereits repariert (Bot-Loop bricht dann ab) oder nicht bezahlbar.
	if player == null or _repair_used:
		return 0
	var missing := player.max_hull - player.hull
	if missing < 0.5:
		return 0
	return REPAIR_COST


func bot_repair() -> void:
	_on_repair()


func bot_reroll_cost() -> int:
	## Fixe Reroll-Staffel (12/25); 0 = verbraucht. Die Bot-Strategien nutzen
	## den Reroll aktuell NICHT (Vergleichbarkeit der Messreihen) — der Hook
	## steht aber bereit, gleicher Pfad wie der Maus-Klick.
	if _reroll_count >= REROLL_COSTS.size():
		return 0
	return REROLL_COSTS[_reroll_count]


func bot_reroll() -> void:
	_on_reroll()


func bot_continue() -> void:
	_on_continue()
