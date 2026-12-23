extends TraitRule
## Thunder at Your Heels, the Stormrunner's Core step. For every 10 meters
## the player runs, lightning strikes the closest enemy behind them. Skills
## and jumps do not count. Made by LightningRules.

const _EVERY: float = 10.0
const _REACH: float = 12.0
const _RADIUS: float = 1.2
const _DAMAGE: float = 24.0
const _ARC: float = 6.0

var _run: float = 0.0


func _step(delta: float) -> void:
	if not PassedEnemies.is_running(player) or not player.is_on_floor() or player.skills.ignores_crowd():
		return
	_run += player.get_horizontal_speed() * delta
	if _run < _EVERY:
		return
	var behind: Vector3 = -Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var foe: Foe = LightningTargets.nearest(self, player.global_position, _REACH, {}, false, behind)
	if foe == null:
		# The thunder waits for somebody to follow.
		_run = _EVERY
		return
	_run = 0.0
	var place: Vector3 = foe.get_position()
	Hits.circle(self, place, _RADIUS * player.stats.get_area_multiplier(), LightningRules.make_hit(player, &"thunder_at_your_heels", _DAMAGE, 4.0, _ARC))
	LightningFx.strike(self, place, _RADIUS)
	Sfx.play(&"bolt", -7.0)
