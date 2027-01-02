class_name IceSpike
extends Node3D
## Ice Spike, what Water Spout becomes as ice. One huge spike shoots up under an enemy.
## Those on it are struck and Frozen. It stands for a while and then breaks.
##
## Made in code by water_spout.gd: set the values and call rise().

const _HEIGHT: float = 3.0
const _HEIGHT_MOST: float = 4.2
## Smaller spikes around the tall one.
const _AROUND: int = 8
const _THORN_OUT: float = 1.9
const _THORN_REACH: float = 0.8
const _SHARD_RANGE: float = 6.0

var target: Foe
var delay: float = 0.26
var radius: float = 1.1
## Seconds it stands.
var stands: float = 0.9
## Crown of Thorns: smaller spikes around it.
var thorns: int = 0
## Breaking Point: shards that fly out when it breaks.
var breaks_into: int = 0
var hit: HitInfo
var thorn_hit: HitInfo
var shard_hit: HitInfo

var _place: Vector3
var _has_risen: bool = false
var _ripple: WaterPool
var _horde: HordeSim


func rise(source: Node) -> void:
	_horde = HordeSim.find(source)
	_place = target.get_position()
	position = _place
	Level.of(source).add_child(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ripple = WaterPool.circle(radius * 0.9)
	_ripple.position.y = 0.08
	add_child(_ripple)


func _physics_process(delta: float) -> void:
	delay -= delta
	if _has_risen:
		if delay <= 0.0:
			_break()
		return
	_place = target.get_position()
	_place.y = _horde.nav.height_at(_place)
	global_position = _place
	if delay <= 0.0:
		_shoot_up()


## The spray freezes as it rises, so the spike stands in a crown of smaller ones.
func _shoot_up() -> void:
	_has_risen = true
	delay = stands
	_ripple.let_go(0.15)
	Hits.circle(self, _place, radius, hit)
	var tall: float = minf(_HEIGHT * (0.75 + radius * 0.25), _HEIGHT_MOST)
	FrozenGround.crater(self, _place, radius * 1.35, stands + 0.4)
	IceSpikes.raise(self, _place, tall * 1.1, tall * 0.42, stands)
	for n in _AROUND:
		var out: Vector3 = WaterFx.around(TAU * (n + randf_range(-0.2, 0.2)) / _AROUND)
		IceSpikes.raise(self, _place + out * radius * 0.45, tall * randf_range(0.35, 0.68), tall * 0.24, stands, out * randf_range(0.5, 0.9))
		WaterShed.of(self).splinters.add(_place + Vector3.UP * tall * 0.4, out * randf_range(1.5, 4.5) + Vector3.UP * randf_range(3.0, 7.0), randf_range(0.12, 0.34), 0.0, _place.y + 0.05)
	if thorns > 0:
		_raise_thorns()
	WaterFx.hit(self, _place + Vector3.UP * 0.5, Vector3.UP, 1.0)
	FrostFx.chips(self, _place + Vector3.UP * 0.5)
	FrostFx.glint(self, _place, radius * 2.4)
	GameEvents.camera_shake_requested.emit(0.14)
	Sfx.play(&"ice_spike", -6.0)


func _raise_thorns() -> void:
	var struck: CutOnce = CutOnce.new()
	for n in thorns:
		var out: Vector3 = WaterFx.around(TAU * n / thorns)
		var spot: Vector3 = _place + out * radius * _THORN_OUT
		if not _horde.nav.is_walkable_at(spot):
			continue
		spot.y = _horde.nav.height_at(spot)
		struck.strip(self, spot, spot + out * 0.1, _THORN_REACH, thorn_hit, out)
		IceSpikes.raise(self, spot, 1.5, 0.5, stands, out * 0.45)


func _break() -> void:
	IceSpikes.clear(self, _place, radius * 0.8)
	IceShatter.throw(self, _place + Vector3.UP * 1.0, 6, Vector3.UP * 2.0, 0.9)
	FrostFx.chips(self, _place + Vector3.UP * 1.2)
	for n in breaks_into:
		var way: Vector3 = WaterFx.around(TAU * n / breaks_into)
		var shard: FrostShard = FrostShards.find(self).fly(_place + Vector3.UP * 1.1 + way * 0.4, way, shard_hit)
		if shard != null:
			shard.range_left = _SHARD_RANGE
			shard.pierce = 1
	queue_free()
