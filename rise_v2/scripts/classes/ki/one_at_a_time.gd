extends TraitRule
## One at a Time, the Monk's Specialization step. Only four normal enemies can
## strike the player at once. The others press in and wait. See HordeStrikes.
##
## With the trait broken_rhythm the four light up. A heavy blow that catches
## one before it strikes cancels its attack and leaves it Ruptured.

const _TURNS: int = 4
const _NAME: StringName = &"one_at_a_time"
const _BURST: float = 16.0

var _ki: KiRules
var _lights: TurnLights


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)
	horde.strikes.ask(_NAME, true)
	horde.strikes.turns = _TURNS


func _end() -> void:
	_ki.heavy_landed.disconnect(_on_heavy)
	horde.strikes.ask(_NAME, false)
	horde.strikes.turns = 0
	if is_instance_valid(_lights):
		_lights.queue_free()


func _step(_delta: float) -> void:
	if _lights == null and player.traits.has(&"broken_rhythm"):
		_lights = TurnLights.new()
		_lights.horde = horde
		Level.of(player).add_child(_lights)


func _on_heavy(blow: HeavyBlow) -> void:
	if not player.traits.has(&"broken_rhythm"):
		return
	for foe in blow.foes:
		var index: int = foe.get_index()
		if index == -1 or horde.is_agent_heavy(index) or not horde.strikes.cancel(index):
			continue
		var power: float = _BURST * player.stats.get_damage_multiplier(Schools.School.KI)
		horde.status.ruptures.rupture(index, RuptureRules.TIME, power)
		KiFx.ring(player, foe.get_position(), 1.2)
