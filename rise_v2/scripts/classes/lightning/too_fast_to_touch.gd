extends TraitRule
## Too Fast to Touch, the Stormrunner's Specialization step. While the
## player runs, an enemy in the way goes numb just before they touch it.
## One each half second, and none while the crowd has stopped the player.
## Made by LightningRules.
##
## With the "ahead_of_the_thunder" trait (Epic) that enemy is struck too,
## and an arc from it jumps to the next one in the way.

const _GAP: float = 0.5
const _SPEED: float = 4.5
const _AHEAD: float = 2.0
const _LANE: float = 0.95
const _NEXT: float = 8.0
const _NEXT_LANE: float = 2.0
const _DAMAGE: float = 20.0
const _ARC: float = 14.0
const _CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)

var _wait: float = 0.0


func _step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or player.get_horizontal_speed() < _SPEED or not PassedEnemies.is_running(player):
		return
	var way: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var place: Vector3 = player.global_position
	var shock: ShockRules = horde.status.shock
	for foe in LightningTargets.along(self, place, place + way * _AHEAD, _LANE, {}):
		var index: int = foe.get_index()
		if index == -1 or shock.is_numb(index):
			continue
		var from: Vector3 = foe.get_position()
		if (from - place).dot(way) < 0.0 or not shock.make_numb(index):
			continue
		_wait = _GAP
		LightningBolts.draw(self, place + _CHEST, from + _CHEST, 0.2, 0.16, 0.2, LightningBolts.COLD)
		LightningFx.sparks(self, from + _CHEST)
		if player.traits.has(&"ahead_of_the_thunder"):
			_strike(foe, from, way)
		return


func _strike(foe: Foe, from: Vector3, way: Vector3) -> void:
	var hit: HitInfo = LightningRules.make_hit(player, &"too_fast_to_touch", _DAMAGE, 0.0, _ARC)
	var next: Foe = null
	var nearest: float = INF
	for other in LightningTargets.along(self, from, from + way * _NEXT, _NEXT_LANE, {foe.get_key(): true}):
		var ahead: float = (other.get_position() - from).dot(way)
		if ahead > 0.3 and ahead < nearest:
			nearest = ahead
			next = other
	if next != null:
		horde.status.shock.arcs.book(foe, hit.status_power, next)
	foe.strike(hit, way)
