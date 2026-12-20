class_name HudMessage
extends Label
## HUD message for build events: a synergy unlocking or the character
## evolving. Each message shows for a few seconds.
##
## Attach to a Label on the HUD. It listens to the player's Synergies and
## Evolution nodes, found through PlayerParts. Messages that arrive together
## are shown one after the other.

## Seconds a message stays fully visible before it fades out.
@export var show_time: float = 4.0
@export var fade_time: float = 0.8

var _waiting: Array[String] = []
var _is_showing: bool = false


func _ready() -> void:
	hide()
	var synergies: SynergyManager = PlayerParts.find_synergies(get_tree())
	if synergies != null:
		synergies.synergy_activated.connect(_on_synergy_activated)
	var evolution: EvolutionComponent = PlayerParts.find_evolution(get_tree())
	if evolution != null:
		evolution.evolved.connect(_on_evolved)


## Shows a message, after any that are already waiting.
func show_message(message: String) -> void:
	_waiting.append(message)
	if not _is_showing:
		_show_next()


func _on_synergy_activated(synergy: SynergyDefinition) -> void:
	show_message("Synergy unlocked: %s\n%s" % [synergy.display_name, synergy.description])


func _on_evolved(new_pieces: Array[EvolutionDefinition]) -> void:
	var names: PackedStringArray = []
	for piece: EvolutionDefinition in new_pieces:
		names.append(piece.display_name)
	show_message("Your form evolves\n%s" % "  ·  ".join(names))


func _show_next() -> void:
	if _waiting.is_empty():
		_is_showing = false
		hide()
		return

	_is_showing = true
	text = _waiting.pop_front()
	modulate.a = 1.0
	show()

	var tween: Tween = create_tween()
	tween.tween_interval(show_time)
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.tween_callback(_show_next)
