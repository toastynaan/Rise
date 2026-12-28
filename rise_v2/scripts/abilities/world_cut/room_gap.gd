class_name RoomGap
extends Node3D
## The black gap of The Divide. Those who stand where it opens drop in, those
## beside it are carried apart with the floor. While it is open, normal
## enemies that run into it hang in it. Heavy enemies and bosses stop at its
## edge for half a second at most. Then it slams shut and cuts all of them.
##
## Made by the_divide.gd, which sets the values and adds it to the level.

const _OPEN_TIME: float = 0.16
const _SHUT_TIME: float = 0.1
const _FADE_TIME: float = 0.35
## The floor this far from the gap moves with it.
const _FLOOR_REACH: float = 5.0
const _APART: float = 1.3
## How deep they hang, and how much deeper the next one may.
const _DEPTH: float = 0.75
const _DEPTH_STEP: float = 0.12
const _EDGE_STOP: float = 0.5
const _EDGE: float = 0.6
## Speed of the crumbling floor, and how far from the gap it moves.
const _CRUMBLE_SPEED: float = 4.5
const _CRUMBLE_REACH: float = 5.0
const _CROSSINGS: int = 3
const _CROSSING_SHARE: float = 0.45
const _CROSSING_GAP: float = 0.07
const _WALL_FORCE: float = 22.0
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

var from: Vector3
var to: Vector3
var width: float = 3.0
var seconds: float = 2.0
var most: int = 40
var cut: HitInfo
var slam: HitInfo
var crumbles: bool = false
var has_crossings: bool = false

## Serials of the enemies that hang in the gap.
var caught: Array[int] = []

var _age: float = 0.0
var _is_shut: bool = false
var _crossings_left: int = 0
var _stopped: Dictionary = {}
## Bosses that stand at the edge, and until when.
var _bosses: Dictionary = {}
var _horde: HordeSim
var _way: Vector3
var _look: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_way = (to - from).normalized()
	from = RiftSpots.on_floor(_horde, from)
	to = RiftSpots.on_floor(_horde, to)
	_add_look()
	Hits.strip(self, from, to, width * 0.5, cut, _way)
	SearingEdgeRule.leave(self, from + _CHEST, to + _CHEST, cut)
	SlashFlash.along(Level.of(self), (from + to) * 0.5 + _CHEST, _way, from.distance_to(to) + 2.0, 0.22, Schools.School.VOID)
	GameEvents.camera_shake_requested.emit(0.45)
	HitStop.stop(0.05)
	Sfx.play(&"judgement")
	_draw_apart()


func _exit_tree() -> void:
	for serial in caught:
		var index: int = _horde.agents.find(serial) if is_instance_valid(_horde) else -1
		if index != -1:
			_horde.bodies.set_on_floor(index)
	for boss: Variant in _bosses:
		if is_instance_valid(boss):
			(boss as BigEnemy).status.rift_pace = 1.0


func _physics_process(delta: float) -> void:
	_age += delta
	_step_bosses(delta)
	if not _is_shut:
		_catch()
		_hold()
		if crumbles:
			_crumble()
		if _age >= seconds:
			_shut()
	elif _crossings_left > 0:
		_cross()
	elif _age >= seconds + _FADE_TIME:
		queue_free()


## The floor on both sides moves away from the line.
func _draw_apart() -> void:
	var rift: RiftRules = _horde.status.rift
	var side: Vector3 = _way.cross(Vector3.UP)
	for index in rift.gather((from + to) * 0.5, from.distance_to(to) * 0.5 + _FLOOR_REACH):
		var place: Vector3 = _horde.agents.positions[index]
		var distance: float = Hits.distance_to_line(place, from, to)
		if distance > width * 0.5 and distance <= _FLOOR_REACH:
			rift.fold(index, place + side * signf((place - from).dot(side)) * _APART)


## Whoever is over the gap drops into it, or stops at its edge.
func _catch() -> void:
	var agents: HordeAgents = _horde.agents
	var half: float = width * 0.5
	for index in _horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5 + half + _EDGE):
		var serial: int = agents.serials[index]
		if agents.healths[index] <= 0.0 or agents.body_flags[index] & HordeSteering.IN_AIR:
			continue
		var distance: float = Hits.distance_to_line(agents.positions[index], from, to)
		if _horde.is_agent_heavy(index):
			if distance <= half + _EDGE and not _stopped.has(serial):
				_stopped[serial] = true
				_horde.bodies.hold(index, _EDGE_STOP)
		elif distance <= half and caught.size() < most and serial not in caught:
			caught.append(serial)
			_drop(index, caught.size())
	for boss in Hits.get_big_enemies(self):
		var key: int = -boss.get_instance_id()
		if not _stopped.has(key) and Hits.distance_to_line(boss.global_position, from, to) <= half + boss.radius:
			_stopped[key] = true
			_bosses[boss] = _EDGE_STOP


func _drop(index: int, n: int) -> void:
	_horde.status.rift.release(index)
	_horde.bodies.hang(index, -_DEPTH - _DEPTH_STEP * (n % 4), maxf(seconds - _age, 0.0) + 0.3)
	_horde.agents.spins[index] = 0.0
	_horde.agents.tilts[index] = randf_range(-0.35, 0.35)


## Keeps those in the gap there, whatever else pushes them.
func _hold() -> void:
	var agents: HordeAgents = _horde.agents
	for n in range(caught.size() - 1, -1, -1):
		var index: int = agents.find(caught[n])
		if index == -1:
			caught.remove_at(n)
			continue
		agents.knock_x[index] = 0.0
		agents.knock_z[index] = 0.0
		if agents.body_flags[index] & HordeBodies.Flag.HANGING == 0:
			_drop(index, n)


## Dimensional Executioner: the floor beside the gap slides into it.
func _crumble() -> void:
	var agents: HordeAgents = _horde.agents
	var rift: RiftRules = _horde.status.rift
	for index in rift.gather((from + to) * 0.5, from.distance_to(to) * 0.5 + _CRUMBLE_REACH):
		var place: Vector3 = agents.positions[index]
		if agents.body_flags[index] & HordeSteering.IN_AIR or rift.is_folding(index):
			continue
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(place, from, to)
		var inward: Vector3 = RiftSpots.flat(near - place)
		if inward.length() <= _CRUMBLE_REACH and inward.length() > 0.1:
			inward = inward.normalized() * _CRUMBLE_SPEED
			agents.knock_x[index] = inward.x
			agents.knock_z[index] = inward.z


func _shut() -> void:
	_is_shut = true
	slam.execute_below = 1.0
	slam.cut_height = SliceRules.CUT_AT_HIPS
	var side: Vector3 = _way.cross(Vector3.UP)
	for serial in caught:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			# What the slam leaves of it must lie on the floor, not under it.
			_horde.bodies.set_on_floor(index)
	Hits.strip(self, from, to, width * 0.5 + _EDGE, slam, side)
	caught.clear()
	Destruction.blast(get_tree(), (from + to) * 0.5, 1.0, _WALL_FORCE)
	for n in 5:
		DustClouds.puff(self, from.lerp(to, (n + 0.5) / 5.0) + Vector3.UP * 0.2, 1.1)
	SlashFlash.along(Level.of(self), (from + to) * 0.5 + Vector3.UP * 0.5, _way, from.distance_to(to) + 1.0, 0.3, Schools.School.VOID)
	GameEvents.camera_shake_requested.emit(0.7)
	HitStop.stop(0.06)
	Sfx.play(&"blast")
	Sfx.play(&"cleave")
	if has_crossings:
		_crossings_left = _CROSSINGS


## The Edge of the World: lines run across the one that has just shut.
func _cross() -> void:
	var rule: WorldCutRule = WorldCutRule.find(self)
	var next: float = seconds + _CROSSING_GAP * (_CROSSINGS - _crossings_left + 1)
	if rule == null:
		_crossings_left = 0
	elif _age >= next:
		var n: int = _CROSSINGS - _crossings_left
		var way: Vector3 = _way.cross(Vector3.UP) * (1.0 if n % 2 == 0 else -1.0)
		rule.slip(from.lerp(to, (n + 0.5) / _CROSSINGS), way, WorldCutRule.LENGTH, PortalShots.copy_hit(slam, _CROSSING_SHARE))
		_crossings_left -= 1


func _step_bosses(delta: float) -> void:
	for boss: Variant in _bosses.keys():
		if not is_instance_valid(boss):
			_bosses.erase(boss)
			continue
		_bosses[boss] -= delta
		(boss as BigEnemy).status.rift_pace = 0.0 if _bosses[boss] > 0.0 else 1.0
		if _bosses[boss] <= 0.0:
			_bosses.erase(boss)


func _add_look() -> void:
	_look = VoidLook.make_seam()
	add_child(_look)
	# A value can only be tweened once it has been set.
	VoidLook.set_value(_look, &"fade", 1.0)
	global_transform = Transform3D(Basis.looking_at(-_way, Vector3.UP), (from + to) * 0.5 + Vector3.UP * 0.09)
	_look.scale = Vector3(0.1, 1.0, from.distance_to(to))
	var tween: Tween = create_tween()
	# The seam fills about 0.55 of its sheet.
	tween.tween_property(_look, "scale:x", width / 0.55, _OPEN_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(maxf(seconds - _OPEN_TIME - _SHUT_TIME * 0.5, 0.1))
	tween.tween_property(_look, "scale:x", 0.4, _SHUT_TIME).set_ease(Tween.EASE_IN)
	tween.tween_property(_look.material_override, "shader_parameter/fade", 0.0, _FADE_TIME)
