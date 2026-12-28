class_name StarFall
extends RuleShift
## Stars rain down. Every one is marked before it lands, and it strikes
## whoever stands there: the player, the swarm and the architecture. Most fall
## where the crowd is thickest, so leading the swarm around pays.
## A child of RuleShifts.

const _EVERY: float = 0.30
const _REACH: float = 30.0
## Shares of the stars that aim at the swarm and at the player's surroundings.
const _AT_SWARM: float = 0.55
const _AT_PLAYER: float = 0.25
const _PLAYER_SPREAD: float = 8.0

var _wait: float = 0.0


func _init() -> void:
	title = "FALLING STARS"
	hint = "Lead the swarm under them"
	color = Color(0.72, 0.42, 1.0)
	shade_color = Color(0.56, 0.42, 0.86)
	moon_color = Color(1.0, 0.86, 0.96)
	seconds = 13.0


func begin() -> void:
	_wait = 0.0


func step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _EVERY
	var place: Vector3 = _pick_place()
	if horde.nav.is_walkable_at(place):
		place.y = horde.nav.height_at(place)
		FallingStar.drop(Level.of(self), place)


func paint(sky: ShaderMaterial, share: float) -> void:
	sky.set_shader_parameter("meteors", share)


func _pick_place() -> Vector3:
	var middle: Vector3 = player.global_position
	var roll: float = randf()
	if roll < _AT_SWARM:
		var near: PackedInt32Array = horde.query_circle(middle, _REACH)
		if not near.is_empty():
			return horde.get_agent_position(near[randi_range(0, near.size() - 1)])
	var out: float = _REACH
	if roll < _AT_SWARM + _AT_PLAYER:
		out = _PLAYER_SPREAD
	var flat: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * out
	return middle + Vector3(flat.x, 0.0, flat.y)
