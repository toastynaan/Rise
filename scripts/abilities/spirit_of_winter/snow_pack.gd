class_name SnowPack
extends Node3D
## Snow Pack: small white wolves that run with the Spirit of Winter and bite
## all they pass, twelve at most. With no Spirit they hunt by themselves.
##
##   SnowPack.of(player).join(place)     one more, for six seconds

const MOST: int = 12
const STAY: float = 6.0
const _GROUP: String = "snow_pack"
const _SIZE: float = 0.52
const _SPEED: float = 15.0
const _REACH: float = 0.85
const _AGAIN: float = 0.6
const _DAMAGE: float = 9.0
const _HUNT_REACH: float = 14.0
const _FADE: float = 0.4


class Small:
	var place: Vector3
	var before: Vector3
	var velocity: Vector3 = Vector3.ZERO
	var heading: Vector3 = Vector3.FORWARD
	var left: float = STAY
	var foe: Foe
	var pose: WolfView.Pose = WolfView.Pose.new()


var player: PlayerController

var _all: Array[Small] = []
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


static func of(for_player: PlayerController) -> SnowPack:
	var pack: SnowPack = for_player.get_tree().get_first_node_in_group(_GROUP) as SnowPack
	if pack == null:
		pack = SnowPack.new()
		pack.player = for_player
		Level.of(for_player).add_child(pack)
	return pack


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_cuts.again_after = _AGAIN


func count() -> int:
	return _all.size()


## With no room, the one that has been there longest stays on instead.
func join(place: Vector3) -> void:
	if _all.size() >= MOST:
		var oldest: Small = _all[0]
		for one in _all:
			if one.left < oldest.left:
				oldest = one
		oldest.left = STAY
		return
	var small: Small = Small.new()
	small.place = RiftSpots.on_floor(_horde, place)
	small.before = small.place
	small.pose.strength = 0.0
	small.pose.stride = randf() * TAU
	_all.append(small)
	FrostFx.chips(self, small.place + Vector3.UP * 0.5)


func _physics_process(delta: float) -> void:
	if _all.is_empty():
		return
	var leader: SpiritWolf = SpiritWolf.find(self)
	var hit: HitInfo = SpiritWolf.make_hit(player, _DAMAGE, 1.5)
	hit.source = &"snow_pack"
	for n in range(_all.size() - 1, -1, -1):
		var small: Small = _all[n]
		small.left -= delta
		if small.left <= 0.0:
			_all.remove_at(n)
			continue
		small.before = small.place
		_run(small, n, leader, delta)
		_bite(small, hit)


func _run(small: Small, n: int, leader: SpiritWolf, delta: float) -> void:
	var goal: Vector3 = _get_slot(n, leader) if leader != null else _get_prey(small)
	var gap: Vector3 = RiftSpots.flat(goal - small.place)
	var speed: float = clampf(gap.length() * 5.0, 5.0, _SPEED + 6.0)
	small.velocity = small.velocity.lerp(gap.normalized() * speed, minf(7.0 * delta, 1.0))
	small.place += small.velocity * delta
	if _horde.nav.is_walkable_at(small.place):
		small.place.y = move_toward(small.place.y, _horde.nav.height_at(small.place), 9.0 * delta)
	if small.velocity.length() > 1.0:
		small.heading = small.velocity.normalized()


## A wedge behind the shoulders of the Spirit.
func _get_slot(n: int, leader: SpiritWolf) -> Vector3:
	var row: float = floorf(n / 2.0)
	var side: float = -1.0 if n % 2 == 0 else 1.0
	var beside: Vector3 = leader.heading.cross(Vector3.UP) * side * (0.9 * leader.size + 0.6 + row * 0.75)
	return leader.place + beside - leader.heading * (row * 1.1 - 0.4)


## Through the nearest enemy and out on the other side.
func _get_prey(small: Small) -> Vector3:
	if small.foe == null or not small.foe.is_alive() or RiftSpots.flat_distance(small.foe.get_position(), small.place) < 0.8:
		small.foe = LightningTargets.nearest(self, small.place, _HUNT_REACH, _cuts.get_cut())
	if small.foe == null:
		return player.global_position + SkillAim.get_flat_direction(player) * 5.0
	return small.foe.get_position()


func _bite(small: Small, hit: HitInfo) -> void:
	for foe in LightningTargets.along(self, small.before, small.place, _REACH, _cuts.get_cut()):
		_cuts.spare(foe.get_key())
		foe.strike(hit, small.heading)
		if not foe.is_alive():
			continue
		if foe.get_index() != -1:
			_horde.status.ice.chill(foe.get_index(), 2.0, 0.3)
		else:
			_horde.status.ice.chill_boss(foe.get_boss(), 2.0, 0.3)


func _process(delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	for small in _all:
		var at: Vector3 = small.before.lerp(small.place, fraction)
		var seen: float = minf(small.left / _FADE, 1.0) * lerpf(0.1, 1.0, ClearView.get_room(self, at, 0.6, 1.5))
		small.pose.strength = move_toward(small.pose.strength, seen, delta * 5.0)
		small.pose.move(small.velocity, _SIZE * 1.4, false, delta)
		small.pose.jaw = 0.5
		WolfView.of(self).add(at, atan2(-small.heading.x, -small.heading.z), _SIZE, small.pose)
