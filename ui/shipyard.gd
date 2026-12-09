class_name Shipyard
extends CanvasLayer
## Werft (Spec §2.3/§2.4, M4b): Kauf-Station nach den Knoten 3, 6 und 9.
## 4 zufällige Karten aus dem 15er-Pool (7 Startwaffen + 8 Start-Items),
## Preise +10 % pro Knoten, Auto-Merge bei vollem Slot, klare SLOT-VOLL-Meldung,
## Voll-Reparatur (1 Credit / 2 HP), Weiter-Button mit kostenlosem Schild-Füllung.
## Chips/Artefakte bleiben Phase 2 (TODO(phase-2): Angebots-Pool erweitern).

signal shipyard_done

const CARD_COUNT := 4
const PRICE_GROWTH := 0.10          ## +10 % pro Knoten (Spec-Festlegung M4)
const REPAIR_HP_PER_CREDIT := 2.0   ## 1 Credit / 2 HP
## TODO(balancing): Messreihe 1 (100 Bot-Runs) — nur 2× Tier 3 erreicht, SPAR
## hortet ⌀ 208 Credits. Merge-Käufe −40 % als Anreiz, Tier-Progression
## erlebbar zu machen.
const MERGE_DISCOUNT := 0.6
const BRASS := Color(0.72, 0.63, 0.36)
const ION := Color(0.62, 0.85, 0.69)
const PARCHMENT := Color(0.85, 0.87, 0.82)
const DANGER := Color(0.85, 0.4, 0.3)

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
	dim.color = Color(0.03, 0.04, 0.03, 0.94)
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

	_repair_button = Button.new()
	_repair_button.custom_minimum_size = Vector2(360, 44)
	_repair_button.add_theme_font_size_override("font_size", 15)
	_repair_button.pressed.connect(_on_repair)
	box.add_child(_repair_button)

	_continue_button = Button.new()
	_continue_button.custom_minimum_size = Vector2(360, 44)
	_continue_button.add_theme_font_size_override("font_size", 15)
	_continue_button.pressed.connect(_on_continue)
	box.add_child(_continue_button)

	Events.credits_changed.connect(_on_credits_changed)


## Öffnet die Werft nach dem abgeschlossenen Knoten (RunState.node_index zeigt
## bereits auf den NÄCHSTEN Knoten — die Inflation gilt pro erreichtem Knoten).
func show_shipyard() -> void:
	RunState.shipyard_visits += 1
	_title_label.text = "IONEN-WERFT — Nach Knoten %d" % (RunState.node_index - 1)
	_on_credits_changed(RunState.credits)
	_build_offers()
	_refresh_repair()
	_continue_button.text = "Weiter → Knoten %d" % RunState.node_index
	visible = true


func _on_credits_changed(value: int) -> void:
	_credits_label.text = "Credits: %d" % value


## Preis inkl. Inflation: +10 % pro erreichtem Knoten (Knoten 4/7/10 -> x1,3/1,6/1,9).
func _price(base: int) -> int:
	var factor := 1.0 + PRICE_GROWTH * float(RunState.node_index - 1)
	return int(round(float(base) * factor))


## Waffen-Kartenpreis: wie _price, aber mit Merge-Rabatt, wenn der Kauf
## garantiert zu einem Auto-Merge führt (TODO(balancing): Messreihe 1).
func _weapon_card_price(weapon: WeaponData) -> int:
	var tier: int = maxi(1, player.highest_tier_of(weapon.id))
	var price := _price(weapon.price_for_tier(tier))
	if _would_merge(weapon, tier):
		price = int(round(float(price) * MERGE_DISCOUNT))
	return price


## Führt dieser Kauf zu einem Auto-Merge? Genau dann, wenn add_weapon nicht
## ablegen kann: kein freier Slot, Kopie der Kauf-Stufe vorhanden, Tier < Max.
func _would_merge(weapon: WeaponData, tier: int) -> bool:
	if tier < 1 or tier >= WeaponData.MAX_TIER:
		return false
	if player.highest_tier_of(weapon.id) != tier:
		return false
	for info in player.get_slot_info():
		if int(info["tier"]) == 0:
			return false
	return true


func _build_offers() -> void:
	_bot_cards.clear()
	for child in _cards_row.get_children():
		child.queue_free()
	var pool: Array = []
	for weapon in WeaponsDB.get_all():
		pool.append({"kind": &"weapon", "data": weapon})
	for item in ItemsDB.get_all():
		pool.append({"kind": &"item", "data": item})
	## 4 unterschiedliche Karten ohne Zurücklegen (Fisher-Yates-Auswahl).
	for i in CARD_COUNT:
		var idx := randi() % pool.size()
		var offer: Dictionary = pool[idx]
		pool.remove_at(idx)
		_cards_row.add_child(_make_card(offer))


func _make_card(offer: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.06, 0.98)
	style.border_color = Color(0.72, 0.63, 0.36, 0.9)
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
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
	buy.add_theme_font_size_override("font_size", 13)
	box.add_child(buy)

	if offer["kind"] == &"weapon":
		var weapon: WeaponData = offer["data"]
		## Angebot zeigt die höchste besessene Tierstufe (Kauf = Kopie dieser
		## Stufe; freier Slot -> ablegen, voller Slot + Kopie -> Auto-Merge).
		var tier: int = maxi(1, player.highest_tier_of(weapon.id))
		var price := _weapon_card_price(weapon)
		_bot_cards.append({"kind": &"weapon", "id": weapon.id, "data": weapon, "price": price, "button": buy})
		title.text = "%s — Tier %d" % [weapon.display_name, tier]
		price_label.text = "Preis: %d Credits" % price
		if _would_merge(weapon, tier):
			info.text = "AUTO-MERGE-Angebot (−40 %% Preis): Kauf merged sofort zu Tier %d." % (tier + 1)
		else:
			info.text = "Kauf legt eine Kopie ab oder merged automatisch (Slots voll)."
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
	status.text = "Gekauft."
	status.add_theme_color_override("font_color", PARCHMENT)
	info.text = "Item — max. %d Stapel (aktuell %d)." % [item.max_stacks, RunState.item_stack_count(item.id)]
	_refresh_repair()


func _refresh_repair() -> void:
	if player == null:
		return
	var missing := player.max_hull - player.hull
	if missing < 0.5:
		_repair_button.text = "Hülle vollständig"
		_repair_button.disabled = true
		return
	var cost := int(ceil(missing / REPAIR_HP_PER_CREDIT))
	_repair_button.text = "Voll reparieren — %d HP (%d Credits)" % [int(ceil(missing)), cost]
	_repair_button.disabled = RunState.credits < cost


func _on_repair() -> void:
	if player == null:
		return
	var missing := player.max_hull - player.hull
	if missing < 0.5:
		return
	var cost := int(ceil(missing / REPAIR_HP_PER_CREDIT))
	if not RunState.spend_credits(cost):
		return
	player.repair(missing)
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
	if player == null:
		return 0
	var missing := player.max_hull - player.hull
	if missing < 0.5:
		return 0
	return int(ceil(missing / REPAIR_HP_PER_CREDIT))


func bot_repair() -> void:
	_on_repair()


func bot_continue() -> void:
	_on_continue()
