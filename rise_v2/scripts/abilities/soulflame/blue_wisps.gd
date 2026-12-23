class_name BlueWisps
extends Node3D
## Every blue wisp of the Soulflame Fusion, and what each one is doing.
##
##   FOLLOWING  one of a string of twelve behind the player. A sharp turn
##              swings the string out
##   WAITING    it stands in a Blue Hearth until the player comes
##   HUNTING    it flies at one enemy and bursts into flame there
##
##   var wisps: BlueWisps = BlueWisps.of(self)
##   wisps.born(place)            one more joins the string. False if it is full
##   wisps.wait_at(place)         one that waits. Returns it
##   wisps.hunt_from(place)       one that hunts at once
##   wisps.send_all()             the whole string hunts. Returns how many
##   wisps.take_all()             takes the string away. Returns the places
##   wisps.take_near(place, r)    the same for those near a place
##
## WispHunt moves the hunting ones. `make_hit` gives the hit of a hunting one. SoulflameRule sets it.

enum State { FOLLOWING, WAITING, HUNTING }

const MOST: int = 12
const _MOST_HUNTING: int = 40
const _GROUP: String = "blue_wisps"
const _FIRST_GAP: float = 1.3
const _GAP: float = 0.36
## The string is made of springs that swing a little too far.
const _PULL: float = 75.0
const _DRAG: float = 9.0
const _HEIGHT: float = 0.75
const TRAIL: int = 3


class Wisp:
	var state: State
	var place: Vector3
	var before: Vector3
	var velocity: Vector3 = Vector3.ZERO
	var age: float = 0.0
	var foe: Foe
	var look_seed: float = randf()
	var past: PackedVector3Array = PackedVector3Array()


## func() -> HitInfo
var make_hit: Callable

var following: Array[Wisp] = []
var waiting: Array[Wisp] = []
var hunting: Array[Wisp] = []

var _player: PlayerController


static func of(source: Node) -> BlueWisps:
	var wisps: BlueWisps = source.get_tree().get_first_node_in_group(_GROUP) as BlueWisps
	if wisps == null:
		wisps = BlueWisps.new()
		Level.of(source).add_child(wisps)
	return wisps


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = PlayerController.find(self)


func count() -> int:
	return following.size()


func born(place: Vector3) -> bool:
	if following.size() >= MOST:
		return false
	following.append(_make(place, State.FOLLOWING))
	return true


func wait_at(place: Vector3) -> Wisp:
	var wisp: Wisp = _make(place, State.WAITING)
	waiting.append(wisp)
	return wisp


func hunt_from(place: Vector3, way: Vector3 = Vector3.ZERO) -> bool:
	if hunting.size() >= _MOST_HUNTING:
		return false
	_send(_make(place, State.HUNTING), way)
	return true


func send_all() -> int:
	var sent: int = following.size()
	for wisp in following:
		_send(wisp, Vector3.ZERO)
	following.clear()
	return sent


## Those of a hearth rise together.
func send(some: Array[Wisp]) -> void:
	for wisp in some:
		waiting.erase(wisp)
		_send(wisp, Vector3.ZERO)


func take_all() -> PackedVector3Array:
	var places: PackedVector3Array = PackedVector3Array()
	for wisp in following:
		places.append(wisp.place)
	following.clear()
	return places


func take_near(place: Vector3, reach: float) -> int:
	var taken: int = 0
	for list: Array[Wisp] in [following, waiting]:
		for n in range(list.size() - 1, -1, -1):
			if RiftSpots.flat_distance(list[n].place, place) <= reach:
				list.remove_at(n)
				taken += 1
	return taken


func clear() -> void:
	following.clear()
	waiting.clear()
	hunting.clear()


func _make(place: Vector3, state: State) -> Wisp:
	var wisp: Wisp = Wisp.new()
	wisp.state = state
	wisp.place = place + Vector3.UP * _HEIGHT
	wisp.before = wisp.place
	return wisp


func _send(wisp: Wisp, way: Vector3) -> void:
	if hunting.size() >= _MOST_HUNTING:
		return
	if way == Vector3.ZERO:
		way = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	wisp.state = State.HUNTING
	wisp.age = 0.0
	wisp.foe = null
	wisp.velocity = way * 7.0 + Vector3.UP * randf_range(5.0, 8.0)
	hunting.append(wisp)


# --- Moving -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_follow(delta)
	for wisp in waiting:
		wisp.age += delta
		wisp.before = wisp.place
	for n in range(hunting.size() - 1, -1, -1):
		if not WispHunt.move(self, hunting[n], delta):
			continue
		var wisp: Wisp = hunting[n]
		hunting.remove_at(n)
		if wisp.foe == null:
			_come_back(wisp)


## Each one hangs on the one before it.
func _follow(delta: float) -> void:
	var leader: Vector3 = _player.global_position + Vector3.UP * _HEIGHT
	var speed: Vector3 = _player.velocity
	var gap: float = _FIRST_GAP
	for wisp in following:
		wisp.age += delta
		wisp.before = wisp.place
		var away: Vector3 = wisp.place - leader
		if away.length_squared() < 0.0001:
			away = Vector3.BACK
		var goal: Vector3 = leader + away.normalized() * gap
		goal.y = leader.y
		# A new one flies in first. It must not whip.
		var drag: float = _DRAG if wisp.age > 0.6 else _DRAG * 2.5
		wisp.velocity += ((goal - wisp.place) * _PULL + (speed - wisp.velocity) * drag) * delta
		wisp.velocity = wisp.velocity.limit_length(26.0)
		wisp.place += wisp.velocity * delta
		leader = wisp.place
		speed = wisp.velocity
		gap = _GAP


## Nobody to hunt. It goes back to the player.
func _come_back(wisp: Wisp) -> void:
	wisp.state = State.FOLLOWING
	wisp.age = 0.0
	if following.size() < MOST:
		following.append(wisp)


# --- Drawing ----------------------------------------------------------------

func _process(_delta: float) -> void:
	if following.is_empty() and waiting.is_empty() and hunting.is_empty():
		return
	var fire: BlueFire = BlueFire.of(self)
	var fraction: float = Engine.get_physics_interpolation_fraction()
	for list: Array[Wisp] in [following, waiting, hunting]:
		for wisp in list:
			_show(fire, wisp, wisp.before.lerp(wisp.place, fraction))


func _show(fire: BlueFire, wisp: Wisp, place: Vector3) -> void:
	var size: float = 0.62 * smoothstep(0.0, 0.3, wisp.age + 0.1)
	if wisp.state == State.HUNTING:
		size = 0.8
	var bob: float = 0.08 * sin(wisp.age * 4.0 + wisp.look_seed * TAU)
	fire.add(place + Vector3.UP * (bob - 0.3 * size), size * 0.75, size * 1.35, wisp.look_seed, 1.2)
	for n in wisp.past.size():
		if wisp.state != State.HUNTING:
			break
		var share: float = 1.0 - (n + 1.0) / (TRAIL + 1.0)
		fire.add(wisp.past[n] + Vector3.DOWN * 0.3 * size, size * 0.6 * share, size * share, wisp.look_seed + n * 0.2, share)
