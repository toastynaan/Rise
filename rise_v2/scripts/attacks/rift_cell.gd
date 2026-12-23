class_name RiftCell
extends Node3D
## One Rift Prison. Normal enemies on it are held, hurt twice a second and
## Corrupted. Heavy enemies and bosses are not held, but on it their
## Corruption can count twice.
##
## Made in code by the Rift Prison ability: create it, set the values below,
## add it to the level where it opens. It can also
##   refill    put a new prisoner in the place of one that died
##   pull in   the most wounded enemies in view. See RedCell
##   seal      let no attack out that is made inside, and nobody either
##
## A boss's attack asks stop() where it ends. EnemyAttacks, ShockwaveRing,
## BossCharge and the Mage do. Arrows ask through ArrowGuard.

const SEALED: StringName = &"sealed_cells"
const _BOSS_TIME: float = 2.0
const _BOSS_AGAIN: float = 12.0
const _REFILL_REACH: float = 12.0
const _MOST_REFILLS: int = 10
const _REFILLS_PER_TICK: int = 2
const _OPEN_TIME: float = 0.2
const _EDGE: float = 0.93
const _SHUT_TIME: float = 0.14

## The tick from which each boss can be sealed again, by instance id.
static var _sealed_again: Dictionary = {}

var radius: float = 3.2
var duration: float = 4.0
var interval: float = 0.5
## How fast prisoners are dragged inward, in m/s.
var hold_speed: float = 7.0
var tick_hit: HitInfo
## Dealt when the rift snaps shut (Maw). Null for nothing.
var snap_hit: HitInfo
var doubles_tough: bool = false
var refills: bool = false
var seals: bool = false
## Null without Red Cell.
var red_cell: RedCell

var _age: float = 0.0
var _tick_wait: float = 0.2
var _refills_left: int = _MOST_REFILLS
## Who is held: serial to the place where they stood last.
var _prisoners: Dictionary = {}
## Bosses that are sealed in, and seconds left for each.
var _bosses: Dictionary = {}
var _look: MeshInstance3D
var _wall: MeshInstance3D
var _horde: HordeSim
var _player: PlayerController


## Where an enemy's attack that goes from `from` to `to` ends: at the edge of
## the cell that `from` is sealed in, or at `to`.
static func stop(source: Node, from: Vector3, to: Vector3) -> Vector3:
	var cell: RiftCell = find_around(source, from)
	if cell == null or cell.is_inside(to):
		return to
	var way: Vector3 = RiftSpots.flat(to - from)
	var offset: Vector3 = RiftSpots.flat(from - cell.global_position)
	var forward: Vector3 = way.normalized()
	var middle: float = -offset.dot(forward)
	var half: float = sqrt(maxf(cell.radius * cell.radius - (offset + forward * middle).length_squared(), 0.0))
	return from + forward * minf(maxf(middle + half, 0.0), way.length())


## True if an attack made at `from` cannot reach `to`.
static func blocks(source: Node, from: Vector3, to: Vector3) -> bool:
	var cell: RiftCell = find_around(source, from)
	return cell != null and not cell.is_inside(to)


## The sealed cell that a place lies in, or null.
static func find_around(source: Node, place: Vector3) -> RiftCell:
	for node in source.get_tree().get_nodes_in_group(SEALED):
		if (node as RiftCell).is_sealing(place):
			return node as RiftCell
	return null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)
	_look = VoidLook.make_floor(0.85, 1.5)
	_look.position.y = 0.1
	add_child(_look)
	if red_cell != null:
		VoidLook.set_value(_look, &"tint", RedCell.TINT)
	if seals:
		add_to_group(SEALED)
		add_to_group(ArrowGuard.GROUP)
		VoidLook.set_value(_look, &"sealed", 1.0)
		_add_wall()
	_horde.status.rift.settlers.append(_keep_in)
	Sfx.play(&"well", -5.0)


func _exit_tree() -> void:
	if is_instance_valid(_horde):
		_horde.status.rift.settlers.erase(_keep_in)


func is_inside(place: Vector3) -> bool:
	return RiftSpots.flat_distance(place, global_position) <= radius


## True while attacks made at this place cannot leave. After two seconds a
## boss is free again, and so are its attacks.
func is_sealing(place: Vector3) -> bool:
	if not is_inside(place):
		return false
	# Untyped: a boss may have died and left since.
	for boss: Variant in _bosses:
		if is_instance_valid(boss) and (boss as BigEnemy).get_flat_distance_to(place) < 0.5:
			return _bosses[boss] > 0.0
	return true


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		_shut()
		return
	_hold_normals()
	_watch_tough(delta)
	if refills:
		_replace_dead()
	if red_cell != null:
		red_cell.step(self, delta)
	_tick_wait -= delta
	if _tick_wait <= 0.0:
		_tick_wait = interval
		Hits.circle(self, global_position, radius, tick_hit)


func _process(_delta: float) -> void:
	var open: float = clampf(_age / _OPEN_TIME, 0.0, 1.0) * clampf((duration - _age) / _SHUT_TIME, 0.0, 1.0)
	_look.scale = Vector3(radius * maxf(open, 0.02), 1.0, radius)
	if _wall != null:
		_wall.scale = Vector3(radius, open, radius)


## They are dragged inward a little. _keep_in() does the rest.
func _hold_normals() -> void:
	var agents: HordeAgents = _horde.agents
	var rift: RiftRules = _horde.status.rift
	for index in _horde.query_circle(global_position, radius):
		var serial: int = agents.serials[index]
		if not rift.can_fold(index) or agents.body_flags[index] & HordeSteering.IN_AIR:
			continue
		_prisoners[serial] = agents.positions[index]
		var inward: Vector3 = RiftSpots.flat(global_position - agents.positions[index])
		var pace: float = hold_speed * clampf(inward.length() / radius * 1.4 - 0.2, 0.0, 1.0)
		inward = inward.normalized() * pace
		agents.knock_x[index] = inward.x
		agents.knock_z[index] = inward.z


## Bosses and heavy enemies inside: twice as Corrupted, and sealed in.
func _watch_tough(delta: float) -> void:
	var rift: RiftRules = _horde.status.rift
	if doubles_tough:
		for index in _horde.query_circle(global_position, radius):
			if _horde.is_agent_heavy(index):
				rift.double_share(_horde.agents.serials[index])
	for enemy in Hits.get_big_enemies(self):
		if doubles_tough and enemy.get_flat_distance_to(global_position) <= radius + enemy.radius:
			rift.double_share(-enemy.get_instance_id())
		if not seals or not is_inside(enemy.global_position):
			continue
		if not _bosses.has(enemy):
			_bosses[enemy] = 0.0
			var now: int = Engine.get_physics_frames()
			if now >= int(_sealed_again.get(enemy.get_instance_id(), 0)):
				_bosses[enemy] = _BOSS_TIME
				_sealed_again[enemy.get_instance_id()] = now + roundi(_BOSS_AGAIN * Engine.physics_ticks_per_second)
		if _bosses[enemy] > 0.0:
			_bosses[enemy] -= delta
			_clamp_boss(enemy)
	if seals and not is_inside(_player.global_position):
		for index in _horde.query_circle(global_position, radius):
			_horde.agents.attack_cooldowns[index] = maxf(_horde.agents.attack_cooldowns[index], 0.1)


func _clamp_boss(enemy: BigEnemy) -> void:
	var offset: Vector3 = RiftSpots.flat(enemy.global_position - global_position)
	var most: float = maxf(radius - enemy.radius * 0.5, 0.5)
	if offset.length() <= most:
		return
	var place: Vector3 = global_position + offset.normalized() * most
	enemy.global_position = Vector3(place.x, enemy.global_position.y, place.z)


## Called by RiftRules once everybody has moved: nobody walks or is pushed
## out over the edge.
func _keep_in(_delta: float) -> void:
	var agents: HordeAgents = _horde.agents
	for serial: int in _prisoners:
		var index: int = agents.find(serial)
		if index != -1 and agents.body_flags[index] & HordeSteering.IN_AIR == 0:
			_push_in(index)
	if seals:
		for index in _horde.query_circle(global_position, radius):
			if _horde.is_agent_heavy(index):
				_push_in(index)


func _push_in(index: int) -> void:
	var agents: HordeAgents = _horde.agents
	var offset: Vector3 = RiftSpots.flat(agents.positions[index] - global_position)
	var distance: float = offset.length()
	# One that something else has moved away is no prisoner any more.
	if distance <= radius * _EDGE or distance > radius + 1.0:
		return
	var place: Vector3 = global_position + offset / distance * radius * _EDGE
	if _horde.nav.is_walkable_at(place):
		place.y = _horde.nav.height_at(place)
		agents.positions[index] = place


## No empty cells: the nearest enemy outside takes the place of one that died.
func _replace_dead() -> void:
	var agents: HordeAgents = _horde.agents
	var left: int = _REFILLS_PER_TICK
	for serial: int in _prisoners.keys():
		var index: int = agents.find(serial)
		if index != -1:
			if RiftSpots.flat_distance(agents.positions[index], global_position) > radius + 1.0:
				_prisoners.erase(serial)
			continue
		if left <= 0:
			return
		var place: Vector3 = _prisoners[serial]
		_prisoners.erase(serial)
		if _refills_left <= 0:
			continue
		left -= 1
		_bring(place)


func _bring(place: Vector3) -> void:
	var agents: HordeAgents = _horde.agents
	var best: int = -1
	var nearest: float = _REFILL_REACH
	for index in _horde.query_circle(global_position, _REFILL_REACH):
		var distance: float = RiftSpots.flat_distance(agents.positions[index], global_position)
		if distance > radius + 0.3 and distance < nearest and _horde.status.rift.can_relocate(index):
			nearest = distance
			best = index
	if best != -1 and _horde.status.rift.relocate(best, place):
		_refills_left -= 1
		_horde.status.rift.corrupt(best, tick_hit.status_time, tick_hit.status_power)


func _shut() -> void:
	if snap_hit != null:
		Hits.circle(self, global_position, radius, snap_hit)
		VoidFx.implode(self, global_position, radius)
		GameEvents.camera_shake_requested.emit(0.25)
		Sfx.play(&"blast", -4.0)
	queue_free()


## Called by ArrowGuard: an arrow shot inside ends at the edge.
func try_cut_arrow(from: Vector3, direction: Vector3, length: float) -> float:
	if not is_sealing(from):
		return -1.0
	var end: Vector3 = stop(self, from, from + direction * length)
	var flown: float = RiftSpots.flat_distance(from, end)
	return flown if flown < length - 0.05 else -1.0


## A low, thin fence of light. One can look over it.
func _add_wall() -> void:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.4
	tube.radial_segments = 40
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	_wall = MeshInstance3D.new()
	_wall.mesh = tube
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/void_fence.gdshader")
	_wall.material_override = material
	_wall.position.y = 0.7
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wall)
