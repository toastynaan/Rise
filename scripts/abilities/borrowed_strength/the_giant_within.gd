extends Ability
## The Giant Within (Borrowed Strength, Soul + Ki). A spirit three stories
## tall stands up around the player for some seconds. Each time the player
## punches, its fist comes down ahead of them. Those are no heavy blows and
## take no souls.
##
## Values read from the data file: damage, cooldown, time, radius (of the
## fist), ahead (meters), status_time, status_power.

const _MOST_PER_SECOND: int = 3
const _FALL_TICKS: int = 5
const _SHOULDER: Vector3 = Vector3(0.0, 7.2, 0.0)
const _FORCE: float = 5.0

var _left: float = 0.0
var _side: float = 1.0
var _limit: PerSecond = PerSecond.new(_MOST_PER_SECOND)
var _look: GiantLook
## Fists on their way down: [place, ticks].
var _falling: Array[Array] = []


func is_standing() -> bool:
	return _left > 0.0


func _ready() -> void:
	# A double has no giant of its own.
	if player == null or get_parent() != player.loadout:
		return
	var watch: FistWatch = FistWatch.new()
	watch.player = player
	watch.ignored = self
	watch.struck.connect(_on_punched)
	add_child(watch)


func _physics_process(delta: float) -> void:
	super(delta)
	_left -= delta
	for n in range(_falling.size() - 1, -1, -1):
		_falling[n][1] -= 1
		if int(_falling[n][1]) <= 0:
			_land(_falling[n][0])
			_falling.remove_at(n)


func _activate() -> bool:
	if player.offense.double_share > 0.0 or not Targeting.found(Targeting.nearest(self, global_position, 12.0)):
		return false
	_left = value("time", 4.0) * player.stats.get_duration_multiplier()
	_look = GiantLook.new()
	_look.player = player
	_look.seconds = _left
	Level.of(self).add_child(_look)
	KiFx.ring(self, global_position, 3.5)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"grasp", -3.0)
	return true


func _on_punched(_way: Vector3) -> void:
	if not is_standing() or not _limit.claim():
		return
	_side = -_side
	var facing: Vector3 = player.get_facing_direction()
	var place: Vector3 = RiftSpots.on_floor(HordeSim.find(self), global_position + facing * value("ahead", 6.0))
	var shoulder: Vector3 = global_position + _SHOULDER + facing.cross(Vector3.UP) * 2.2 * _side
	KiFx.punch(self, shoulder, place + Vector3.UP * 0.8, 6.5, false)
	if is_instance_valid(_look):
		_look.swing()
	_falling.append([place, _FALL_TICKS])


func _land(place: Vector3) -> void:
	var radius: float = scaled_area(value("radius", 2.2))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	hit.is_secondary = true
	Hits.circle(self, place, radius, hit)
	KiFx.ring(self, place, radius)
	DustClouds.puff(self, place, 0.9)
	GameEvents.camera_shake_requested.emit(0.18)
	Sfx.play(&"blast", -11.0)
