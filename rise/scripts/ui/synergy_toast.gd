class_name SynergyToast
extends Label
## HUD message that appears for a few seconds when a synergy unlocks.
##
## Attach to a Label on the HUD. It listens to the player's Synergies node,
## found through PlayerParts. If two synergies unlock together, their
## messages are shown one after the other.

## Seconds a message stays fully visible before it fades out.
@export var show_time: float = 4.0
@export var fade_time: float = 0.8

var _waiting: Array[SynergyDefinition] = []
var _is_showing: bool = false


func _ready() -> void:
	hide()
	var synergies: SynergyManager = PlayerParts.find_synergies(get_tree())
	if synergies != null:
		synergies.synergy_activated.connect(_on_synergy_activated)


func _on_synergy_activated(synergy: SynergyDefinition) -> void:
	_waiting.append(synergy)
	if not _is_showing:
		_show_next()


func _show_next() -> void:
	if _waiting.is_empty():
		_is_showing = false
		hide()
		return

	_is_showing = true
	var synergy: SynergyDefinition = _waiting.pop_front()
	text = "Synergy unlocked: %s\n%s" % [synergy.display_name, synergy.description]
	modulate.a = 1.0
	show()

	var tween: Tween = create_tween()
	tween.tween_interval(show_time)
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.tween_callback(_show_next)
