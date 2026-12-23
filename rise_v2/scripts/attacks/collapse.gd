class_name Collapse
extends Node3D
## One Spatial Collapse. In a blink everybody around its ends is folded onto
## the middle. Then the middle is crushed. Survivors may stay packed for a
## while, and the space may spring open again and scatter them.
##
## Made in code by the Spatial Collapse ability: create it, set the values
## below, add it to the level where the middle is.

const MOST_PRESSED: int = 15
const _WARN_TIME: float = 0.22
const _CRUSH_AFTER: float = 0.2
const _MOST: int = 110
const _WALL_FORCE: float = 30.0
const _SCATTER: float = 5.0
const _LEAST_PILE: float = 1.8

## Where the crowds stand that are folded. One of them may be the middle.
var ends: Array[Vector3] = []
var radius: float = 4.5
var hold: float = 0.0
## Above 0, those who were folded are shut in a SnowGlobe for so long, and
## crushed when it breaks.
var globe_time: float = 0.0
## A tough enemy that stands in the middle, or null.
var tough: Foe
var crush_hit: HitInfo
## What each body pressed into the tough enemy does to it. Null for nothing.
var press_hit: HitInfo
## Null if the space does not spring open again.
var release_hit: HitInfo
## Null without Snapback.
var snapback: Snapback
## Single File, with World Cut: they are folded into a line that points at
## this player, not onto a point. Null for a point.
var file_toward: PlayerController

var _age: float = 0.0
var _stage: int = 0
var _packed: Array[int] = []
var _file_way: Vector3
var _file_front: Vector3
var _horde: HordeSim
var _looks: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_show_floors.call_deferred()
	Sfx.play(&"well", -3.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _stage == 0 and _age >= _WARN_TIME:
		_stage = 1
		_fold()
	elif _stage == 1 and _age >= _WARN_TIME + _CRUSH_AFTER:
		_stage = 2
		if globe_time > 0.0:
			_shut_in()
		else:
			_crush()
	elif _stage == 2 and _age >= _WARN_TIME + _CRUSH_AFTER + hold:
		if release_hit != null:
			_spring_open()
		queue_free()


func _exit_tree() -> void:
	# It ended before the fold.
	if snapback != null and is_instance_valid(snapback) and not snapback.is_inside_tree():
		snapback.free()


func _process(_delta: float) -> void:
	for look in _looks:
		var size: float = radius * lerpf(1.0, 0.35, clampf((_age - _WARN_TIME * 0.5) / 0.25, 0.0, 1.0))
		look.scale = Vector3(size, 1.0, size)
		var fade: float = clampf(_age / 0.08, 0.0, 1.0)
		if hold <= 0.0 or _stage < 2:
			fade *= clampf((_WARN_TIME + _CRUSH_AFTER + 0.02 - _age) / 0.1, 0.0, 1.0) if hold <= 0.0 else 1.0
		VoidLook.set_value(look, &"fade", fade)


func _fold() -> void:
	var rift: RiftRules = _horde.status.rift
	if tough != null and tough.is_alive():
		global_position = tough.get_position()
	if file_toward != null:
		_fold_into_file(rift)
		return
	for end in ends:
		_break_walls(end)
		var most: int = SnowGlobe.MOST if globe_time > 0.0 else _MOST
		var found: PackedInt32Array = rift.gather(end, radius, maxi(most - _packed.size(), 0))
		if snapback != null:
			snapback.note(_horde, found)
		_packed.append_array(rift.pack(found, global_position, _CRUSH_AFTER + maxf(hold, globe_time), _packed.size()))
		rift.burden_tough(end, radius)
	if snapback != null:
		snapback.start(self, global_position)
	GameEvents.camera_shake_requested.emit(0.12)


func _crush() -> void:
	if file_toward != null:
		_crush_file()
		return
	var pile: float = maxf(_LEAST_PILE, sqrt(float(_packed.size())) * RiftRules.PILE_SPACING + 0.8)
	Hits.circle(self, global_position, pile, crush_hit)
	if press_hit != null and tough != null and tough.is_alive():
		var bodies: int = mini(_packed.size(), MOST_PRESSED)
		if bodies > 0:
			tough.strike(PortalShots.copy_hit(press_hit, float(bodies)), Vector3.ZERO)
			GameEvents.camera_shake_requested.emit(0.2)
	VoidFx.implode(self, global_position, pile + 1.2)
	Sfx.play(&"blast", -4.0)


## Everybody from every end stands in one line.
func _fold_into_file(rift: RiftRules) -> void:
	hold = maxf(hold, SingleFile.HOLD)
	var all: PackedInt32Array = PackedInt32Array()
	for end in ends:
		_break_walls(end)
		for index in rift.gather(end, radius, _MOST - all.size()):
			if index not in all:
				all.append(index)
		rift.burden_tough(end, radius)
	_file_way = SingleFile.find_way(global_position, file_toward)
	_file_front = SingleFile.find_front(global_position, _file_way, all.size(), file_toward)
	_packed = SingleFile.pack(rift, _horde, all, _file_front, _file_way, _CRUSH_AFTER + hold)
	GameEvents.camera_shake_requested.emit(0.12)


func _crush_file() -> void:
	var back: Vector3 = _file_front + _file_way * SingleFile.get_length(_packed.size())
	Hits.strip(self, _file_front, back, 1.0, crush_hit, Vector3.ZERO)
	if press_hit != null and tough != null and tough.is_alive() and not _packed.is_empty():
		tough.strike(PortalShots.copy_hit(press_hit, float(mini(_packed.size(), MOST_PRESSED))), Vector3.ZERO)
	SingleFile.share_cuts(self, _packed, _file_front, back, hold)
	for n in 3:
		VoidFx.implode(self, _file_front.lerp(back, n * 0.5), 1.6, n == 1)
	Sfx.play(&"blast", -4.0)


## Snow Globe. The ball of ice crushes them when it breaks.
func _shut_in() -> void:
	var globe: SnowGlobe = SnowGlobe.new()
	globe.prisoners = _packed.duplicate()
	globe.radius = maxf(_LEAST_PILE, sqrt(float(_packed.size())) * RiftRules.PILE_SPACING + 0.8)
	globe.time_left = globe_time
	globe.hit = crush_hit
	Level.of(self).add_child(globe)
	globe.global_position = global_position


## Aftermath. Whoever is left stands somewhere around, hurt.
func _spring_open() -> void:
	var rift: RiftRules = _horde.status.rift
	var agents: HordeAgents = _horde.agents
	for serial in _packed:
		var index: int = agents.find(serial)
		if index == -1:
			continue
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		rift.release(index)
		_horde.damage_agent(index, release_hit, way)
		if agents.healths[index] > 0.0:
			rift.fold(index, global_position + way * randf_range(2.5, _SCATTER))
	if tough != null and tough.is_alive():
		tough.strike(release_hit, Vector3.ZERO)
	VoidFx.ring(self, global_position, _SCATTER)
	Sfx.play(&"blast", -7.0)


## Folded Room: a marked wall between two crowds does not stop them.
func _break_walls(from: Vector3) -> void:
	if ends.size() < 2:
		return
	var steps: int = ceili(from.distance_to(global_position) / 1.5)
	for n in steps:
		var place: Vector3 = from.lerp(global_position, float(n) / steps)
		if not _horde.nav.is_walkable_at(place):
			Destruction.blast(get_tree(), place + Vector3.UP, 1.6, _WALL_FORCE)


func _show_floors() -> void:
	for end in ends:
		var look: MeshInstance3D = VoidLook.make_floor(0.7, 5.0)
		VoidLook.set_value(look, &"fade", 0.0)
		add_child(look)
		look.global_position = end + Vector3.UP * 0.1
		_looks.append(look)
		if ends.size() > 1:
			VoidFx.thread(self, end + Vector3.UP * 0.6, global_position + Vector3.UP * 0.6, 0.12)
