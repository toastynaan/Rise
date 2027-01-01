extends ManualSkill
## Red Draw, the class skill of the Crimson Edge line. The player holds back
## one great cut for two seconds. Needles made in that time gather on the
## blade. Then it sweeps the way the player faces: 6 m long with none of
## them, 20 m with all forty. See RedDrawBlade.
##
## Values read from the data file: cooldown, damage, hold (seconds), length,
## full_length, turn (how far round it sweeps, in radians).
##
## With the "standing_blood" trait the blood on the floor near the player
## rises onto the blade as well. With the "red_severance" trait the cut goes
## all the way round, and normal enemies that live through it lose a leg.

const _CUT_FORCE: float = 7.0
const _RISE_REACH: float = 8.0
const _RISE_MOST: int = 20

var _blade: RedDrawBlade


func _exit_tree() -> void:
	if is_instance_valid(_blade):
		_blade.queue_free()


func _on_pressed() -> void:
	if is_instance_valid(_blade):
		return
	_blade = RedDrawBlade.new()
	_blade.player = player
	_blade.hold_time = value("hold", 2.0)
	_blade.short_length = value("length", 6.0)
	_blade.full_length = value("full_length", 20.0)
	_blade.turn = value("turn", 3.2)
	_blade.hit = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	if player.traits.has(&"red_severance"):
		_blade.turn = TAU
		_blade.hit.takes_leg = true
	Level.of(self).add_child(_blade)
	if player.traits.has(&"standing_blood"):
		_raise_blood()
	start_cooldown()
	Sfx.play(&"grasp", -3.0)


## Turns blood on the floor into needles. They gather like the others.
func _raise_blood() -> void:
	var blood: SpilledBlood = SpilledBlood.of(self)
	var places: PackedVector3Array = blood.get_places(player.global_position, _RISE_REACH)
	var hit: HitInfo = CrimsonEdgeRule.make_needle_hit(player, CrimsonEdgeRule.DAMAGE, CrimsonEdgeRule.SOURCE)
	for n in mini(places.size(), _RISE_MOST):
		BloodNeedles.of(self).throw(places[n] + Vector3.UP * 0.2, 1, hit)
	blood.drink(player.global_position, _RISE_REACH, _RISE_MOST)
