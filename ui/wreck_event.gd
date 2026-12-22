class_name WreckEvent
extends CanvasLayer
## Wrack-Event (M10, neue Knoten-Art): würfelt Loot (Credits) oder Hinterhalt
## gemäß den Gewichten am Knoten (NodeMapData.wreck_loot_weight /
## wreck_combat_weight). Loot-Betrag über EconomySystem.wreck_loot()
## (RunConfig: node_credit_reward × wreck_loot_mult).

signal wreck_resolved(fight: bool)

var _fight := false


func _ready() -> void:
	visible = false
	%ActionBtn.pressed.connect(_on_action)


## Wrack öffnen und Ergebnis auswürfeln (Loot vs. Hinterhalt).
func open_wreck(nd: NodeMapData) -> void:
	var total := maxf(nd.wreck_loot_weight + nd.wreck_combat_weight, 0.001)
	_fight = randf() >= (nd.wreck_loot_weight / total)
	if _fight:
		%Title.text = "WRACK — HINTERHALT!"
		%Info.text = "Das Wrack war Köder: Feindkontakt auf kurze Distanz."
		%ActionBtn.text = "Kampf!"
	else:
		var loot := EconomySystem.wreck_loot()
		RunState.add_credits(loot)
		%Title.text = "WRACK GEBORGEN"
		%Info.text = "Die Frachtkammer war intakt: +%d Credits." % loot
		%ActionBtn.text = "Einsammeln"
	visible = true


func _on_action() -> void:
	visible = false
	wreck_resolved.emit(_fight)


## Bot (M6/M10): Ergebnis-Knopf drücken (Loot einsammeln bzw. Kampf starten).
func bot_press() -> void:
	if visible:
		_on_action()
