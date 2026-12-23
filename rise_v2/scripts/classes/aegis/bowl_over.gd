extends AegisStep
## Bowl Over, the Vanguard's Core: while the barrier is above half, running into
## a normal enemy knocks it aside, hurts it and Brands it. Each body costs 1% of
## the barrier. At most eight a second.
##
## No Way Around (Epic, trait no_way_around): any barrier will do, and above
## half it moves heavy enemies too.

const _HALF: float = 0.5
const _COST: float = 0.01
const _MOST: int = 8
const _SPEED: float = 3.5
const _REACH: float = 1.25
const _DAMAGE: float = 10.0
const _FORCE: float = 9.0
const _HEAVY_PUSH: float = 13.0
const _AGAIN: int = 45

var _limit: PerSecond = PerSecond.new(_MOST)
## The tick from which each enemy can be bowled over again, by serial.
var _again: Dictionary = {}


func _step(_delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	if now % 120 == 0:
		_forget(now)
	var is_strong: bool = barrier.get_share() > _HALF
	var is_epic: bool = player.traits.has(&"no_way_around")
	if not barrier.is_up() or not (is_strong or is_epic) or not _is_running():
		return
	var way: Vector3 = RiftSpots.flat(player.velocity).normalized()
	var front: Vector3 = player.global_position + way * 0.7
	for index in horde.query_circle(front, _REACH):
		var serial: int = horde.agents.serials[index]
		var is_heavy: bool = horde.is_agent_heavy(index)
		if now < int(_again.get(serial, 0)) or (is_heavy and not (is_epic and is_strong)):
			continue
		if horde.agents.body_flags[index] & HordeBodies.Flag.HELPLESS or not _limit.claim():
			continue
		_again[serial] = now + _AGAIN
		_bowl(index, is_heavy, way)


## On their own feet. A shove by the crowd does not count.
func _is_running() -> bool:
	return player.is_on_floor() and player.get_move_direction().length() > 0.1 and player.get_horizontal_speed() >= _SPEED


func _bowl(index: int, is_heavy: bool, way: Vector3) -> void:
	var offset: Vector3 = horde.agents.positions[index] - player.global_position
	var side: Vector3 = way.cross(Vector3.UP)
	var aside: Vector3 = (way * 0.7 + side * signf(offset.dot(side) + 0.001)).normalized()
	var hit: HitInfo = aegis.make_hit(&"bowl_over", _DAMAGE, _HEAVY_PUSH if is_heavy else _FORCE)
	hit.throws = true
	player.offense.add_status(hit, Status.Kind.BRANDED, AegisBrand.TIME, 0.0)
	AegisFx.stamp(self, horde.agents.positions[index], aside, 0.9)
	horde.damage_agent(index, hit, aside)
	barrier.spend(barrier.get_full() * _COST)
	Sfx.play(&"impact", -12.0)


func _forget(now: int) -> void:
	for serial: int in _again.keys():
		if now >= int(_again[serial]):
			_again.erase(serial)
