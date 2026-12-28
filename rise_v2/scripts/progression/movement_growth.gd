class_name MovementGrowth
extends RefCounted
## What a run has added to the player's movement: run speed, jump height,
## extra jumps, and slides that lose less speed.
##
## Owned by PlayerStats, which adds up the bonuses. This script holds them to
## the limits in MovementFeel, group "Growth", and writes the results to the
## player's Walk, Jump and Slide.
##
## Only what lasts has a limit. Run speed that comes and goes, such as on ice,
## is added on top. See set_pace().

const _SLACK: float = 0.001

## Run speed from effects that come and go: name to share.
var _pace: Dictionary = {}
var _feel: MovementFeel = MovementFeel.get_feel()
var _stats: PlayerStats
var _walk: PlayerWalk
var _jump: PlayerJump
var _slide: PlayerSlide


func _init(stats: PlayerStats) -> void:
	_stats = stats
	_walk = stats.get_node("../Walk")
	_jump = stats.get_node("../Jump")
	_slide = stats.get_node("../Slide")


func apply() -> void:
	_apply_run_speed()
	_jump.jump_height = _feel.jump_height * (1.0 + _get_counted(PlayerStats.Bonus.JUMP_HEIGHT))
	_jump.extra_jumps = roundi(_get_counted(PlayerStats.Bonus.EXTRA_JUMPS))
	_slide.loss_share = 1.0 - _get_counted(PlayerStats.Bonus.SLIDE_KEEPING)


## See PlayerStats.set_pace().
func set_pace(source: StringName, share: float) -> void:
	if is_equal_approx(_pace.get(source, 0.0), share):
		return
	_pace[source] = share
	_apply_run_speed()


func is_at_limit(kind: PlayerStats.Bonus) -> bool:
	return _get_sum(kind) >= _get_most(kind) - _SLACK


func _apply_run_speed() -> void:
	var share: float = _get_counted(PlayerStats.Bonus.RUN_SPEED)
	for extra: float in _pace.values():
		share += extra
	_walk.run_speed = _feel.run_speed * (1.0 + share)


## The part of a bonus that is within its limit.
func _get_counted(kind: PlayerStats.Bonus) -> float:
	return minf(_get_sum(kind), _get_most(kind))


func _get_sum(kind: PlayerStats.Bonus) -> float:
	var sum: float = _stats.get_bonus(kind)
	if kind == PlayerStats.Bonus.RUN_SPEED:
		sum += _stats.get_agility_run_share()
	return sum


## The most of a bonus that counts, in the unit of the bonus. The other kinds
## have no limit.
func _get_most(kind: PlayerStats.Bonus) -> float:
	match kind:
		PlayerStats.Bonus.RUN_SPEED:
			return _feel.top_run_speed / _feel.run_speed - 1.0
		PlayerStats.Bonus.EXTRA_JUMPS:
			return _feel.most_extra_jumps
		PlayerStats.Bonus.JUMP_HEIGHT:
			return _feel.most_jump_height - 1.0
		PlayerStats.Bonus.SLIDE_KEEPING:
			return 1.0 - _feel.least_slide_loss
	return INF
