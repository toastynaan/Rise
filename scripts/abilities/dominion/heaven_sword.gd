extends Ability
## Heaven Sword (Sword Dominion, Blade + Force). A huge sword hangs over the
## player for a time. It rises when they jump and falls edge first in front
## of them when they land. See HangingSword, which does the work.
##
## Values read from the data file: cooldown, damage, length, width, hang
## (seconds), falls (most falls), force (what it does to marked walls).

const _WAKE_RANGE: float = 22.0
const _PUSH: float = 7.0

var _sword: HangingSword


func _exit_tree() -> void:
	if is_instance_valid(_sword):
		_sword.queue_free()


func _activate() -> bool:
	if is_instance_valid(_sword) or not Targeting.found(Targeting.nearest(self, global_position, _WAKE_RANGE)):
		return false
	_sword = HangingSword.new()
	_sword.player = player
	_sword.length = value("length", 10.0)
	_sword.half_width = scaled_area(value("width", 2.4)) * 0.5
	_sword.falls_left = int(value("falls", 4.0))
	_sword.time_left = value("hang", 8.0) * player.stats.get_duration_multiplier()
	_sword.wall_force = value("force", 24.0)
	_sword.make_cut = func() -> HitInfo: return make_hit(HitInfo.Kind.CUT, value("damage"), _PUSH)
	Level.of(self).add_child(_sword)
	return true
