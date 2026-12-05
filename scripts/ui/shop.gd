class_name Shop
extends CanvasLayer

signal continue_pressed

const BASE_REROLL_COST := 4
const CARD_COUNT := 6
const PRICE_FACTOR := 0.36
const WAVE_PRICE_GROWTH := 0.2
const PURCHASE_INFLATION := 0.15
const REROLL_WAVE_GROWTH := 0.25

var _wave := 1
var _reroll_count := 0
var _purchases := 0
var _cards_box: HBoxContainer
var _credits_label: Label
var _reroll_button: Button
var _card_buttons: Array = []


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	Events.credits_changed.connect(func(_credits): _refresh_credits())


func open(wave: int) -> void:
	_wave = wave
	_reroll_count = 0
	_purchases = 0
	visible = true
	_reroll(true)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "— SHOP —"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_credits_label = Label.new()
	_credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_credits_label)

	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 8)
	box.add_child(_cards_box)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)

	_reroll_button = Button.new()
	_reroll_button.pressed.connect(func(): _reroll(false))
	buttons.add_child(_reroll_button)

	var continue_button := Button.new()
	continue_button.text = "Nächste Welle"
	continue_button.pressed.connect(func(): continue_pressed.emit())
	buttons.add_child(continue_button)


func _reroll_cost() -> int:
	return int(round(float(BASE_REROLL_COST + 2 * _reroll_count) * (1.0 + REROLL_WAVE_GROWTH * float(_wave))))


func _card_price(base_price: int) -> int:
	return int(round(float(base_price) * (1.0 + WAVE_PRICE_GROWTH * float(_wave - 1)) * PRICE_FACTOR * pow(1.0 + PURCHASE_INFLATION, float(_purchases))))


func _reroll(free: bool) -> void:
	if not free:
		if not RunState.try_spend(_reroll_cost()):
			return
		_reroll_count += 1
	for child in _cards_box.get_children():
		child.queue_free()
	_card_buttons.clear()
	var offered: Array = []
	for i in CARD_COUNT:
		var offer := _roll_offer(offered)
		if offer is ItemData:
			offered.append(offer.id)
		_add_card(offer)
	_refresh_credits()


func _roll_offer(already_offered: Array) -> Resource:
	var blocked: Array = already_offered.duplicate()
	for item in RunState.owned_items:
		if RunState.item_stacks(item.id) >= RunState.MAX_ITEM_STACKS and not blocked.has(item.id):
			blocked.append(item.id)
	if randf() < 0.3:
		var weapon := _roll_weapon()
		if weapon != null:
			return weapon
	var item := ItemsDB.roll_random(_wave, blocked)
	if item != null:
		return item
	var fallback := _roll_weapon()
	if fallback != null:
		return fallback
	return WeaponsDB.get_all()[0]


func _roll_weapon() -> WeaponData:
	var buyable: Array = []
	for base in WeaponsDB.get_all():
		var offer: WeaponData = base
		for owned in RunState.owned_weapons:
			if owned.id == base.id and owned.tier > offer.tier:
				offer = owned
		if RunState.can_buy_weapon(offer):
			buyable.append(offer)
	if buyable.is_empty():
		return null
	return buyable.pick_random()


func _refresh_credits() -> void:
	_credits_label.text = "Credits: %d" % RunState.credits
	_reroll_button.text = "Neu würfeln (%d)" % _reroll_cost()
	_reroll_button.disabled = RunState.credits < _reroll_cost()
	for entry in _card_buttons:
		var button: Button = entry.button
		if button.has_meta("purchased"):
			continue
		button.disabled = RunState.credits < entry.price


func _add_card(offer: Resource) -> void:
	if offer is WeaponData:
		_add_weapon_card(offer)
	elif offer is ItemData:
		_add_item_card(offer)


func _add_item_card(item: ItemData) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(150, 270)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	margin.add_child(box)

	var title := Label.new()
	title.text = item.display_name
	title.add_theme_font_size_override("font_size", 15)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	for mod in item.modifiers:
		var mod_label := Label.new()
		mod_label.text = StatType.format_modifier(mod)
		mod_label.add_theme_font_size_override("font_size", 13)
		mod_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mod_label.modulate = Color(0.7, 1.0, 0.7) if (mod.flat > 0.0 or mod.percent > 0.0) else Color(1.0, 0.55, 0.55)
		box.add_child(mod_label)

	if item.effect_description != "":
		var effect_label := Label.new()
		effect_label.text = item.effect_description
		effect_label.add_theme_font_size_override("font_size", 13)
		effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect_label.modulate = Color(0.75, 0.85, 1.0)
		box.add_child(effect_label)

	_finish_card(panel, box, item.price, item, func(price: int) -> bool:
		if RunState.item_stacks(item.id) >= RunState.MAX_ITEM_STACKS:
			return false
		if not RunState.try_spend(price):
			return false
		RunState.add_item(item)
		return true
	)


func _add_weapon_card(weapon: WeaponData) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(150, 270)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	margin.add_child(box)

	var title := Label.new()
	title.text = "%s [T%d]" % [weapon.display_name, weapon.tier]
	title.add_theme_font_size_override("font_size", 15)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.modulate = weapon.color
	box.add_child(title)

	var rows: Array = [
		"Muster: %s" % weapon.pattern_name(),
		"Schaden %.1f" % weapon.base_damage,
		"Rate %.1f/s" % (1.0 / weapon.cooldown),
	]
	if weapon.projectile_count > 1:
		rows.append("Projektile %d" % weapon.projectile_count)
	if weapon.pierce > 0:
		rows.append("Durchschlag %d" % weapon.pierce)
	for row_text in rows:
		var row_label := Label.new()
		row_label.text = row_text
		row_label.add_theme_font_size_override("font_size", 13)
		box.add_child(row_label)

	if RunState.merges_with_owned(weapon):
		var merge_label := Label.new()
		merge_label.text = "Verschmilzt zu Tier %d!" % (weapon.tier + 1)
		merge_label.add_theme_font_size_override("font_size", 13)
		merge_label.modulate = Color(1.0, 0.9, 0.4)
		box.add_child(merge_label)

	_finish_card(panel, box, weapon.price, weapon, func(price: int) -> bool:
		if not RunState.can_buy_weapon(weapon):
			return false
		if not RunState.try_spend(price):
			return false
		RunState.add_weapon(weapon)
		return true
	)


func _finish_card(panel: PanelContainer, box: VBoxContainer, base_price: int, offer: Resource, buy_action: Callable) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var buy_button := Button.new()
	var price := _card_price(base_price)
	buy_button.text = "%d CR" % price
	buy_button.set_meta("base_price", base_price)
	box.add_child(buy_button)

	buy_button.pressed.connect(func():
		var current := _card_price(int(buy_button.get_meta("base_price")))
		if buy_action.call(current):
			_purchases += 1
			buy_button.disabled = true
			buy_button.text = "Gekauft"
			buy_button.set_meta("purchased", true)
			_refresh_prices()
		else:
			buy_button.disabled = true
			buy_button.text = "Nicht möglich"
	)
	_card_buttons.append({"button": buy_button, "price": price, "offer": offer})
	_cards_box.add_child(panel)


func get_offers() -> Array:
	var offers: Array = []
	for entry in _card_buttons:
		var button: Button = entry["button"]
		if not button.has_meta("purchased"):
			offers.append(entry)
	return offers


func bot_continue() -> void:
	continue_pressed.emit()


func _refresh_prices() -> void:
	for entry in _card_buttons:
		var button: Button = entry.button
		if button.has_meta("purchased"):
			continue
		var price := _card_price(int(button.get_meta("base_price")))
		entry.price = price
		button.text = "%d CR" % price
		button.disabled = RunState.credits < price
	_refresh_credits()
