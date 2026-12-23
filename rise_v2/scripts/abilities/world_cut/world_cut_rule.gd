class_name WorldCutRule
extends TraitRule
## The rule of the World Cut Fusion (Void + Blade). Runs while the player has
## the "world_cut" trait. See VoidRules.
##
## When one cut hits three Corrupted enemies, it cuts the room as well. A
## black line opens along the cut. The normal enemies on its left slide
## forward and those on its right slide back, as if the picture had slipped.
## Whoever stands on the line is cut again. Heavy enemies and bosses do not
## slide. Once every four seconds.
##
## The three hits must come from one HitInfo within half a second. The
## second cut is a side effect, so it opens no line.
##
## The class skill opens lines of its own with slip().

const SOURCE: StringName = &"world_cut"
const NEEDED: int = 3
const EVERY: float = 4.0
const LENGTH: float = 12.0
const SLIDE: float = 4.0
const REACH: float = 6.0
const MOST: int = 40
const _LINE_HALF_WIDTH: float = 1.0
## Seconds in which one cut has to find its three.
const _WINDOW: float = 0.5
## Nobody is set down closer to the player than this.
const _PLAYER_GAP: float = 1.4
## Somebody who has just slid needs a moment before they strike.
const _DAZE: float = 0.5
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)


## What one cut has hit so far.
class Tally:
	var serials: Dictionary = {}
	var places: Vector3 = Vector3.ZERO
	var ways: Vector3 = Vector3.ZERO
	var time_left: float = _WINDOW


## Lines opened since the level began, and enemies the last one moved.
var line_count: int = 0
var last_moved: int = 0

var _tallies: Dictionary = {}
var _wait: float = 0.0


## The rule, or null without the Fusion.
static func find(source: Node) -> WorldCutRule:
	return source.get_tree().get_first_node_in_group(SOURCE) as WorldCutRule


func _enter_tree() -> void:
	add_to_group(SOURCE)


func _on_horde_ready() -> void:
	horde.status.rift.hit_listeners.append(_on_hit)


func _end() -> void:
	horde.status.rift.hit_listeners.erase(_on_hit)


## Seconds until a cut can open the next line.
func get_wait() -> float:
	return maxf(_wait, 0.0)


func make_ready() -> void:
	_wait = 0.0


func _on_hit(index: int, hit: HitInfo) -> void:
	if _wait > 0.0 or hit.kind != HitInfo.Kind.CUT or not horde.status.rift.is_corrupted(index):
		return
	var tally: Tally = _tallies.get(hit)
	if tally == null:
		tally = Tally.new()
		_tallies[hit] = tally
	var serial: int = horde.agents.serials[index]
	if tally.serials.has(serial):
		return
	tally.serials[serial] = true
	tally.places += horde.agents.positions[index]
	tally.ways += horde.status.rift.hit_way


func _step(delta: float) -> void:
	_wait -= delta
	for hit: HitInfo in _tallies.keys():
		var tally: Tally = _tallies[hit]
		if tally.serials.size() >= NEEDED:
			_open(tally, hit)
			_tallies.clear()
			return
		tally.time_left -= delta
		if tally.time_left <= 0.0:
			_tallies.erase(hit)


## The line runs the way the blade went, through the middle of those it hit.
func _open(tally: Tally, hit: HitInfo) -> void:
	var count: int = tally.serials.size()
	var middle: Vector3 = tally.places / count
	var way: Vector3 = RiftSpots.flat(tally.ways)
	if way.length() < 0.3 * count:
		way = RiftSpots.flat(middle - player.global_position)
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	_wait = EVERY
	slip(middle, way.normalized(), LENGTH, PortalShots.copy_hit(hit, 1.0))


## Opens a line of `length` meters through `middle` and lets the room slip
## along it. `hit` is what those on the line take. `way` is flat.
func slip(middle: Vector3, way: Vector3, length: float, hit: HitInfo) -> void:
	line_count += 1
	middle = RiftSpots.on_floor(horde, middle)
	var from: Vector3 = middle - way * length * 0.5
	var to: Vector3 = middle + way * length * 0.5
	hit.is_secondary = true
	hit.strikes_back = false
	hit.strikes_twice = false
	hit.source = SOURCE
	Hits.strip(self, from, to, _LINE_HALF_WIDTH, hit, way)
	last_moved = _slide(from, to, way)
	SearingEdgeRule.leave(self, from + _CHEST, to + _CHEST, hit)
	RoomSlip.show_at(self, from, to)
	GameEvents.camera_shake_requested.emit(0.22)
	Sfx.play(&"cleave", -3.0)


## Moves the nearest MOST normal enemies along the line. Returns how many.
func _slide(from: Vector3, to: Vector3, way: Vector3) -> int:
	var rift: RiftRules = horde.status.rift
	var agents: HordeAgents = horde.agents
	var right: Vector3 = way.cross(Vector3.UP)
	var near: Array[Vector2] = []
	for index in rift.gather((from + to) * 0.5, from.distance_to(to) * 0.5 + REACH):
		var distance: float = Hits.distance_to_line(agents.positions[index], from, to)
		if distance <= REACH:
			near.append(Vector2(distance, index))
	if near.size() > MOST:
		near.sort()
	var count: int = 0
	for entry in near:
		if count >= MOST:
			break
		var index: int = int(entry.y)
		var place: Vector3 = agents.positions[index]
		var side: float = -1.0 if (place - from).dot(right) > 0.0 else 1.0
		if rift.fold(index, _keep_off(place + way * SLIDE * side, right * -side)):
			agents.attack_cooldowns[index] = maxf(agents.attack_cooldowns[index], _DAZE)
			count += 1
	return count


## The same place, or one beside the player if that is where they stand.
func _keep_off(place: Vector3, outward: Vector3) -> Vector3:
	if RiftSpots.flat_distance(place, player.global_position) >= _PLAYER_GAP:
		return place
	return player.global_position + outward * _PLAYER_GAP
