class_name RepairYard
extends CanvasLayer
## Reparaturhof (M10, neue Knoten-Art): Hülle gegen Credits reparieren.
## Werte aus data/run_config.tres (repair_amount / repair_cost) — keine
## hartcodierten Balancing-Zahlen. Mehrere Reparaturen pro Besuch möglich;
## der Knoten gilt nach dem Weiterziehen als abgeschlossen (main.gd).

signal repair_done

var _player: PlayerShip = null


func setup(p_player: PlayerShip) -> void:
	## setup() vor add_child() — strikt (Spec §5).
	_player = p_player


func _ready() -> void:
	visible = false
	%RepairBtn.pressed.connect(_on_repair)
	%ContinueBtn.pressed.connect(_on_continue)


func open_yard() -> void:
	_refresh()
	visible = true


func _refresh() -> void:
	var cfg := RunState.config
	var missing := 0.0
	var hull_text := "Kein Schiff (Run beendet)"
	if _player != null and is_instance_valid(_player):
		missing = _player.max_hull - _player.hull
		hull_text = "Hülle: %d / %d" % [int(round(_player.hull)), int(round(_player.max_hull))]
	%HullLabel.text = hull_text
	%PriceLabel.text = "Reparatur: +%.0f Hülle für %d Credits · Credits: %d" % [
		cfg.repair_amount, cfg.repair_cost, RunState.credits]
	%RepairBtn.disabled = missing < 0.5 or RunState.credits < cfg.repair_cost


func _on_repair() -> void:
	var cfg := RunState.config
	if _player == null or not is_instance_valid(_player):
		return
	if not RunState.spend_credits(cfg.repair_cost):
		return
	_player.hull = clampf(_player.hull + cfg.repair_amount, 0.0, _player.max_hull)
	_refresh()


func _on_continue() -> void:
	visible = false
	repair_done.emit()


## Bot (M6/M10): bei Hülle unter 70 % (wenn leistbar) einmal reparieren, dann
## weiter — einfache Policy, keine Werft-Strategie nötig.
func bot_visit() -> void:
	if _player != null and is_instance_valid(_player):
		var frac := _player.hull / maxf(_player.max_hull, 1.0)
		if frac < 0.7 and RunState.credits >= RunState.config.repair_cost:
			_on_repair()
	_on_continue()
