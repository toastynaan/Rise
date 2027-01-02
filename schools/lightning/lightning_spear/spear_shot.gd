class_name SpearShot
extends BoltShot
## One thunderbolt of Lightning Spear in flight. It hits one enemy, not everyone
## around it, unless it is a great one. It goes through a body that it kills and
## leaves a burnt hole.
##
## Made in code by lightning_spear.gd: set the values of BoltShot and these, then
## call launch() and aim_at().

const _TOUCH: float = 1.15
const _TRAIL_WIDTH: float = 0.17
const _TRAIL_TIME: float = 0.16
## How far it is still seen behind a body it went through.
const _COMES_OUT: float = 2.6

## Above 0 it hits everyone this close to where it lands.
var reach: float = 0.0

var _look: Thunderbolt
var _struck: Dictionary = {}


func fly(delta: float) -> void:
	super(delta)
	_look.fly(get_velocity())
	LightningBolts.draw(self, _place_before, global_position, _TRAIL_WIDTH, _TRAIL_TIME, 0.2)


func _burst() -> void:
	LightningFx.impact(self, global_position, 1.0 + reach * 0.5, 2)
	_hit.bore = _direction
	LightningFx.flash(self, global_position, 5.0, 0.7)
	Sfx.play(&"bolt", -8.0)
	if reach > 0.0:
		Hits.circle(self, global_position, reach, _hit)
		LightningFx.burst(self, global_position, reach)
		return
	var foe: Foe = LightningTargets.nearest(self, global_position, _TOUCH, _struck)
	if foe != null:
		_struck[foe.get_key()] = true
		var chest: Vector3 = LightningMove.get_chest(foe)
		foe.strike(_hit, Vector3.ZERO)
		if not foe.is_alive():
			_come_out(chest)


## The point of it leaves the back of the dead.
func _come_out(chest: Vector3) -> void:
	var back: Vector3 = chest + _direction * _COMES_OUT
	LightningBolts.draw(self, chest, back, _TRAIL_WIDTH * 1.5, _TRAIL_TIME * 1.4, 0.0)
	LightningFx.sparks(self, chest + _direction * 0.4)


func _add_visual() -> void:
	_look = Thunderbolt.make(visual_radius)
	add_child(_look)
	_look.fly(get_velocity())
