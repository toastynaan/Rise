extends WaterMove
## Water Bolt: a fast, straight shot of water at the nearest enemy. It hits hard and
## knocks back whom it hits.
##
##   water_bolt.tres          its numbers, upgrades and forms
##   water_bolt_shot.gd       one shot of water: how it flies and whom it hits
##   forms/ice_volley.gd      what it becomes as ice: Ice Shards, with their forms
##
## Values read from the data file: damage, cooldown, bolts, spread (radians between
## two), pierce (enemies one flies on through), range, force, speed, size, splinters
## (1: it sprays over those behind the one it hits. Ice splits on a Frozen one), skips
## (how many more enemies it bounces to), stream (every so many times it fires a long
## stream). What only ice reads is in forms/ice_volley.gd.

const _MAX_FAN: float = 2.6
const _FLIES_PAST: float = 3.0
const _CHEST: float = 1.0
const _SPRAY_SHARE: float = 0.4
const _STREAM_SHOTS: int = 9
const _STREAM_GAP: float = 0.055
const _STREAM_SHARE: float = 0.6

var _volleys: int = 0
var _stream_left: int = 0
var _stream_wait: float = 0.0
var _ice: IceVolley = IceVolley.new(self)


## Extra projectiles are bolts of the same volley.
func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _stream_left <= 0:
		return
	_stream_wait -= delta
	if _stream_wait <= 0.0:
		_stream_wait = _STREAM_GAP
		_stream_left -= 1
		var target: Vector3 = _find_target()
		if Targeting.found(target):
			shot_share = _STREAM_SHARE
			_shoot(target, get_way_to(target).rotated(Vector3.UP, randf_range(-0.06, 0.06)))
			shot_share = 1.0


func _activate() -> bool:
	if is_ice() and _ice.hang_on_barrier():
		return true
	var target: Vector3 = _find_target()
	if not Targeting.found(target):
		return false
	_volleys += 1
	if is_ice():
		_ice.release(target, _volleys)
		return true
	if is_on("stream") and _volleys % int(value("stream")) == 0:
		_stream_left = _STREAM_SHOTS
	_fire(target)
	return true


func _find_target() -> Vector3:
	return Portals.aim(self, Targeting.nearest(self, global_position, value("range", 13.0)))


func _fire(target: Vector3) -> void:
	var way: Vector3 = get_way_to(target)
	var own: int = get_own_count()
	var count: int = own + get_extra_count()
	var spread: float = minf(value("spread", 0.22), _MAX_FAN / maxf(count - 1, 1))
	for n in count:
		set_share(n, own)
		_shoot(target, way.rotated(Vector3.UP, get_fan_place(n, own) * spread))
	shot_share = 1.0
	Sfx.play(&"water_shot", -7.0)


func _shoot(target: Vector3, way: Vector3) -> void:
	var shot: WaterBoltShot = WaterBoltShot.new()
	shot.speed = value("speed", 32.0)
	shot.max_distance = value("range", 13.0) + _FLIES_PAST
	shot.bursts = int(value("pierce")) + 1
	shot.skips = int(value("skips"))
	shot.visual_radius = 0.17 * value("size", 1.0)
	if is_on("splinters"):
		shot.spray_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SPRAY_SHARE, value("force", 5.0) * 0.6)
	Level.of(self).add_child(shot)
	var hand: Vector3 = get_hand(way)
	shot.launch(hand, way, make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 5.0)))
	# Each of a fan flies as far as the one in its middle.
	var far: float = (target - hand).slide(Vector3.UP).length()
	shot.aim_at(Vector3(hand.x, target.y + _CHEST, hand.z) + way * far)
	WaterFx.hit(self, hand, way, 0.35)


## The bolts of one volley, without the extra ones.
func get_own_count() -> int:
	return maxi(roundi(value("bolts", 1.0)), 1)


func get_count() -> int:
	return get_own_count() + get_extra_count()
