extends Ability
## Cleave (Blade). One heavy cut at the toughest enemy nearby. The tool for
## Brutes and bosses.
##
## Values read from the data file: damage, cooldown, range, splash, repeats.

const _CUT_FORCE: float = 5.0
const _REPEAT_DELAY: float = 0.22
## How close to the aim point something must be to count as the target.
const _TARGET_RADIUS: float = 1.1


func _activate() -> bool:
	var target: Vector3 = Targeting.toughest(self, global_position, value("range", 7.0))
	if not Targeting.found(target):
		return false
	_cut(target)
	if value("repeats", 0.0) >= 1.0:
		_cut_again(target)
	return true


func _cut(target: Vector3) -> void:
	var radius: float = maxf(_TARGET_RADIUS, scaled_area(value("splash", 0.0)))
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	Hits.circle(self, target, radius, hit)
	SlashFlash.spawn(Level.of(self), target + Vector3.UP * 1.1, 3.0 + radius)
	Sfx.play(&"cleave", -3.0)


## The second cut of rank 5. It lands whether or not the first one killed.
func _cut_again(target: Vector3) -> void:
	await get_tree().create_timer(_REPEAT_DELAY, false).timeout
	_cut(target)
