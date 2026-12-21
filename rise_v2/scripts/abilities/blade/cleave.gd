extends Ability
## Cleave (Blade). One heavy cut at the toughest enemy nearby. The tool for
## Brutes and bosses.
##
## Values read from the data file: damage, cooldown, range, splash (how
## wide the cut is), repeats (extra cuts after the first), execute (with
## the Headsman form: a normal enemy left with this share of its health
## or less dies at once).

const _CUT_FORCE: float = 5.0
const _REPEAT_DELAY: float = 0.22
## How close to the aim point something must be to count as the target.
const _TARGET_RADIUS: float = 1.1

var _repeat_left: float = 0.0
var _repeats_owed: int = 0
var _repeat_target: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	super(delta)
	if _repeat_left <= 0.0:
		return
	_repeat_left -= delta
	if _repeat_left <= 0.0:
		_cut(_repeat_target)
		_repeats_owed -= 1
		if _repeats_owed > 0:
			_repeat_left = _REPEAT_DELAY


func _activate() -> bool:
	var target: Vector3 = Targeting.toughest(self, global_position, value("range", 7.0))
	if not Targeting.found(target):
		return false
	_cut(target)
	_repeats_owed = int(value("repeats", 0.0))
	if _repeats_owed > 0:
		# Extra cuts land whether or not the first one killed.
		_repeat_target = target
		_repeat_left = _REPEAT_DELAY
	return true


func _cut(target: Vector3) -> void:
	var radius: float = maxf(_TARGET_RADIUS, scaled_area(value("splash", 0.0)))
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	hit.execute_below = maxf(hit.execute_below, value("execute", 0.0))
	Hits.circle(self, target, radius, hit)
	SlashFlash.spawn(Level.of(self), target + Vector3.UP * 1.1, 3.0 + radius)
	Sfx.play(&"cleave", -3.0)

