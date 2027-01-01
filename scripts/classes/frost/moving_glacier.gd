extends TraitRule
## The Moving Glacier, the Icebreaker's Mythic step. While the player runs
## at full speed (see Downhill), a wave of ice runs beside them. It freezes
## what it reaches, and Breaker strikes what was already Frozen. Made by
## FrostRules.

const _SIDE: float = 4.0
const _DEPTH: float = 1.4
const _FREEZE_TIME: float = 2.0
const _BEAT: float = 0.1
const _SPIKES: int = 4

var _wait: float = 0.0
## Frozen by the wave itself, by serial. Only running into them breaks them.
var _own: Dictionary = {}


func _step(delta: float) -> void:
	_wait -= delta
	var downhill: DownhillRule = get_parent().get_node_or_null("Downhill") as DownhillRule
	var breaker: BreakerRule = get_parent().get_node_or_null("Breaker") as BreakerRule
	if _wait > 0.0 or downhill == null or breaker == null or not downhill.is_at_full_speed() or player.get_horizontal_speed() < 2.0:
		return
	_wait = _BEAT
	var way: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var side: Vector3 = way.cross(Vector3.UP)
	var place: Vector3 = player.global_position
	var ice: IceRules = horde.status.ice
	for serial: int in _own.keys():
		var index: int = horde.agents.find(serial)
		if index == -1 or not ice.is_frozen(index):
			_own.erase(serial)
	breaker.strike_near(place, _SIDE, _own)
	for index in horde.query_circle(place, _SIDE):
		var offset: Vector3 = horde.agents.positions[index] - place
		if absf(offset.dot(way)) <= _DEPTH and not ice.is_iced(index) and ice.can_freeze(index):
			if ice.freeze(index, _FREEZE_TIME):
				_own[horde.agents.serials[index]] = true
	for n in _SPIKES:
		var out: float = _SIDE * (n + randf()) / _SPIKES
		for hand: float in [-1.0, 1.0]:
			var spot: Vector3 = place + side * hand * maxf(out, 0.9) - way * out * 0.35
			if horde.nav.is_walkable_at(spot):
				spot.y = horde.nav.height_at(spot)
				IceSpikes.raise(self, spot, lerpf(0.55, 1.3, out / _SIDE), randf_range(0.3, 0.5), 0.12, way * 0.5 + side * hand * 0.3)
