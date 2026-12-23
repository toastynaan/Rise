class_name FireCarpet
extends Node3D
## Burning floor that Firelift rips up like a carpet, with everyone who
## stands on it (Kinetic Inferno). It peels off from the player's side
## outward, flies to where the player aims and lands still burning.
##
## Made in code by the skill: set the values below, then call rip(). The
## skill's `find_target` is asked at the moment of the throw.

const _RIP_TIME: float = 0.55
const _FLY_TIME: float = 0.8
const _SINK_TIME: float = 0.7
const _HEIGHT: float = 1.7
## The share of the rip that passes before its far end comes loose.
const _PEEL: float = 0.45
const _TILE: float = 0.95
const _MOST_TILES: int = 130
const _MOST_SHEETS: int = 26
## It lands bunched up: no piece lies further from the middle than this.
const _LANDING_REACH: float = 4.5
const _LEAST_TIME: float = 4.0
const _LEAST_GAP: float = 1.0
const _CARRY_SPEED: float = 30.0
const _WALL_FORCE: float = 20.0
## Pieces that pass this close to the line from the camera to the player
## shrink away, in meters.
const _CLEAR_NEAR: float = 0.8
const _CLEAR_FAR: float = 2.2
const _DAMAGE_PER_SHEET: float = 0.04
const _BODY_IMPACT: float = 0.4


## One fire that was taken off the floor.
class Sheet:
	var offset: Vector3
	var radius: float
	var time_left: float
	var hit: HitInfo
	var look: FirePatch.Look
	var flame_seed: float


var way: Vector3 = Vector3.FORWARD
## Asked for the place to land.
var find_target: Callable
## Dealt to what it lands on, and to those too heavy to lift.
var hit: HitInfo
var most_bodies: int = 25
## Called when it has landed, with the place.
var on_land: Callable

var _middle: Vector3 = Vector3.ZERO
var _sheets: Array[Sheet] = []
## Where each tile lies from the middle.
var _tiles: Array[Vector3] = []
## Bodies on it: serial to where each stands from the middle.
var _bodies: Dictionary = {}
var _extent: float = 1.0
var _age: float = 0.0
var _target: Vector3 = Vector3.INF
var _landed_age: float = -1.0
var _horde: HordeSim
var _stones: MultiMesh
var _glow: MultiMeshInstance3D
var _glow_buffer: PackedFloat32Array = PackedFloat32Array()
var _flames: FlameCards


func rip(source: Node, patches: Array[FirePatch]) -> void:
	_horde = HordeSim.find(source)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	patches = patches.slice(0, _MOST_SHEETS)
	for patch in patches:
		_middle += patch.position / patches.size()
	_middle.y = _horde.nav.height_at(_middle)
	Level.of(source).add_child(self)
	for patch in patches:
		_add_sheet(patch)
	_take_bodies()
	_build()
	DustClouds.puff(self, _middle + Vector3.UP * 0.3, 1.8)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"well")
	Sfx.play(&"blast", -10.0)


func get_body_count() -> int:
	return _bodies.size()


func get_sheet_count() -> int:
	return _sheets.size()


func _add_sheet(patch: FirePatch) -> void:
	var sheet: Sheet = Sheet.new()
	sheet.offset = (patch.position - _middle).slide(Vector3.UP)
	sheet.radius = patch.radius
	sheet.time_left = maxf(patch.time_left, _LEAST_TIME)
	sheet.hit = patch.hit
	sheet.look = patch.look
	sheet.flame_seed = patch.flame_seed
	_sheets.append(sheet)
	_extent = maxf(_extent, sheet.offset.length() + sheet.radius)
	FirePatches.find(self).put_out(patch)
	FireFx.glow(self, patch.position, patch.radius, 2.0)
	var steps: int = ceili(sheet.radius / _TILE)
	for x in range(-steps, steps + 1):
		for z in range(-steps, steps + 1):
			var spot: Vector3 = (sheet.offset / _TILE).round() * _TILE + Vector3(x, 0.0, z) * _TILE
			if _tiles.size() < _MOST_TILES and spot.distance_to(sheet.offset) <= sheet.radius and not _tiles.has(spot):
				_tiles.append(spot)


## Light enemies on the fire come along. The rest are hit as it goes.
func _take_bodies() -> void:
	var struck: Dictionary = {}
	for sheet in _sheets:
		for index in _horde.query_circle(_middle + sheet.offset, sheet.radius + 0.2):
			var serial: int = _horde.agents.serials[index]
			if _horde.is_agent_heavy(index):
				if not struck.has(serial):
					struck[serial] = true
					_horde.damage_agent(index, hit, way)
					_horde.bodies.put_down(index)
			elif _bodies.size() < most_bodies and _horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED == 0:
				_bodies[serial] = (_horde.get_agent_position(index) - _middle).slide(Vector3.UP)
				_horde.status.burn.ignite(index, _LEAST_TIME, hit.status_power, hit.source)
	for enemy in Hits.get_big_enemies(self):
		for sheet in _sheets:
			if enemy.get_flat_distance_to(_middle + sheet.offset) <= sheet.radius + enemy.radius:
				enemy.take_hit(hit, way)
				break


func _physics_process(delta: float) -> void:
	_age += delta
	if _landed_age >= 0.0:
		_landed_age += delta
		if _landed_age >= _SINK_TIME:
			queue_free()
	elif _age < _RIP_TIME:
		_lift_bodies()
	elif not _target.is_finite():
		_throw()
	elif _age >= _RIP_TIME + _FLY_TIME:
		_land()


func _lift_bodies() -> void:
	for serial: int in _bodies.keys():
		var index: int = _horde.agents.find(serial)
		if index == -1:
			_bodies.erase(serial)
			continue
		var spot: Vector3 = _get_place(_bodies[serial], _age)
		_horde.bodies.carry(index, spot, _CARRY_SPEED)
		_horde.agents.positions[index].y = maxf(spot.y, _horde.agents.positions[index].y)
		_horde.agents.spins[index] = 0.0


func _throw() -> void:
	_target = find_target.call()
	_target.y = _horde.nav.height_at(_target)
	for serial: int in _bodies:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.force.lob(index, _target + _get_landing(_bodies[serial]), hit.damage * _BODY_IMPACT, 0.8, hit.source, _FLY_TIME)
	Sfx.play(&"grasp")


func _land() -> void:
	_landed_age = 0.0
	hit.damage *= 1.0 + _DAMAGE_PER_SHEET * (_sheets.size() - 1)
	hit.throws = true
	hit.impact_damage = hit.damage * 0.2
	Hits.circle(self, _target, _get_reach(), hit)
	Destruction.blast(get_tree(), _target, _get_reach(), _WALL_FORCE)
	var places: Array[Vector3] = []
	for sheet in _sheets:
		var place: Vector3 = _target + _get_landing(sheet.offset)
		# Fires that come to lie on each other burn as one.
		if places.any(func(other: Vector3) -> bool: return other.distance_to(place) < _LEAST_GAP):
			continue
		places.append(place)
		var patch: FirePatch = FirePatches.light(self, place, sheet.radius, sheet.time_left, sheet.hit, sheet.look)
		if patch != null:
			patch.flare_up()
	FireFx.burst(self, _target + Vector3.UP * 0.6, _get_reach())
	DustClouds.puff(self, _target + Vector3.UP * 0.4, 2.0)
	GameEvents.camera_shake_requested.emit(0.7)
	Sfx.play(&"blast")
	if on_land.is_valid():
		on_land.call(_target)


func _get_reach() -> float:
	return minf(_extent, _LANDING_REACH) + 1.0


func _get_landing(offset: Vector3) -> Vector3:
	return offset * minf(_LANDING_REACH / _extent, 1.0)


## Where a point of the carpet is after `age` seconds.
func _get_place(offset: Vector3, age: float) -> Vector3:
	# 0 at the player's side of the carpet, 1 at its far end.
	var along: float = clampf(offset.dot(way) / _extent * 0.5 + 0.5, 0.0, 1.0)
	var rip: float = clampf((age / _RIP_TIME - along * _PEEL) / (1.0 - _PEEL), 0.0, 1.0)
	var lift: float = _HEIGHT * smoothstep(0.0, 1.0, rip) + sin(rip * PI) * 0.9
	if not _target.is_finite():
		return _middle + offset + Vector3.UP * lift
	# The same arc as the bodies on it.
	var time: float = clampf(age - _RIP_TIME, 0.0, _FLY_TIME)
	var share: float = time / _FLY_TIME
	var place: Vector3 = _middle + offset + Vector3.UP * lift
	var goal: Vector3 = _target + _get_landing(offset)
	var ripple: float = sin(along * 7.0 - time * 14.0) * 0.35 * sin(share * PI)
	var rise: float = GibSim.GRAVITY * 0.5 * time * (_FLY_TIME - time)
	return place.lerp(goal, share) + Vector3.UP * (rise + ripple)


func _build() -> void:
	var tile: BoxMesh = BoxMesh.new()
	tile.size = Vector3(_TILE * 0.96, 0.16, _TILE * 0.96)
	_stones = PooledBatch.add_to(self, tile, ForceLook.stone(), _MOST_TILES, true)
	_glow = FirePatchesView.make_floor(_MOST_SHEETS)
	_glow_buffer.resize(_MOST_SHEETS * 16)
	add_child(_glow)
	_flames = FlameCards.make(_MOST_TILES)
	add_child(_flames)


func _process(_delta: float) -> void:
	if _stones == null:
		return
	_flames.clear()
	# Between two ticks the picture runs a little ahead.
	var age: float = _age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	var sunk: float = clampf(_landed_age / _SINK_TIME, 0.0, 1.0)
	for n in _tiles.size():
		var place: Vector3 = _get_place(_tiles[n], age)
		# The slope comes from the next point along the way.
		var ahead: Vector3 = _get_place(_tiles[n] + way * 0.3, age) - place
		var along: Vector3 = ahead.normalized()
		var side: Vector3 = way.cross(Vector3.UP)
		var turn: Basis = Basis(side, side.cross(along), -along)
		var size: float = ClearView.get_room(self, place, _CLEAR_NEAR, _CLEAR_FAR)
		_stones.set_instance_transform(n, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.01)), place + Vector3.DOWN * (0.02 + sunk * 0.3)))
		_stones.set_instance_color(n, Color.WHITE)
		if _landed_age < 0.0 and size > 0.1:
			var own: float = fmod(n * 0.379, 1.0)
			_flames.add(place, (0.8 + own * 0.4) * size, (0.9 + own * 0.7) * size, own, 1.0, 0.0, 0.3)
	_stones.visible_instance_count = _tiles.size()
	_flames.show_cards()
	_show_glow(age)


func _show_glow(age: float) -> void:
	var shown: int = 0
	if _landed_age < 0.0:
		for sheet in _sheets:
			var place: Vector3 = _get_place(sheet.offset, age)
			FirePatchesView.write_floor(_glow_buffer, shown, place + Vector3.UP * 0.12, sheet.radius * ClearView.get_room(self, place, _CLEAR_NEAR, _CLEAR_FAR), sheet.flame_seed, 1.4, 0.8, float(sheet.look))
			FireLights.offer(self, place, 0.8)
			shown += 1
		_glow.multimesh.buffer = _glow_buffer
	_glow.multimesh.visible_instance_count = shown
