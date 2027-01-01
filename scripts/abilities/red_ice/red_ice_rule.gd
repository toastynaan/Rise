class_name RedIceRule
extends TraitRule
## The rule of the Red Ice Fusion (Blood + Frost). Runs while the player
## has the "red_ice" trait. See FrostRules.
##
## Blood that a Chilled enemy drips freezes into spikes, which wound the
## next enemy that walks over them. RedSpikes does all of it.

var _spikes: RedSpikes


func _on_horde_ready() -> void:
	_spikes = RedSpikes.new()
	_spikes.player = player
	Level.of(horde).add_child(_spikes)
	horde.wounds.red_spikes = _spikes


func _end() -> void:
	if horde != null:
		horde.wounds.red_spikes = null
	if is_instance_valid(_spikes):
		_spikes.queue_free()
