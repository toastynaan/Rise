extends "res://tests/test_harness.gd"
## Not a test. It runs, hops and slides over a floor without enemies and
## counts everything that does not feel smooth: dead stops, feet that lose the
## ground for a moment, steps that throw the body up, and a camera that jumps.
## The last part runs through a crowd and measures how jerky that is.
##
##   tests/run_move_probe.sh          every floor
##   tests/run_move_probe.sh 3        one floor
##
## Run it before and after a change to how the player moves.

const _RUNS: int = 30
const _TICKS: int = 180
## Faster lost than this in one tick, in m/s, is a stop.
const _STOP: float = 3.0
const _SLIDE_SPEED: float = 15.0

enum Mode { RUN, HOP, SLIDE }

var _path: String = ""
var _luck: RandomNumberGenerator = RandomNumberGenerator.new()
var _rig: CameraRig
var _arm: CameraArm
var _walls: Dictionary = {}


func _get_scene_path() -> String:
	return _path


func _main() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var depth: int = 1
	if arguments.size() > 1:
		depth = int(arguments[1])
	_luck.seed = 11
	Ascent.depth = depth
	_path = Ascent.FLOORS[depth - 1]
	WorldFloor.next_seed = 7
	section("Floor %d" % depth)
	await _load_arena()
	_rig = player.get_node("CameraPivot")
	_arm = _rig.get_node("Arm")
	silence_abilities()
	for part: String in ["Run/Pacing", "Run/Parties"]:
		if arena.has_node(part):
			arena.get_node(part).set_physics_process(false)
	spawner.target_count = 0
	await frames(60)
	await clear_horde()
	for mode: Mode in [Mode.RUN, Mode.HOP, Mode.SLIDE]:
		await _probe(mode)
	await _probe_crowd()
	get_tree().quit(0)


func _probe(mode: Mode) -> void:
	_walls.clear()
	var count: Dictionary = {"stops": 0, "stuck": 0, "blips": 0, "long_air": 0, "throws": 0, "warps": 0, "arm_jumps": 0}
	var ticks: int = 0
	for run in _RUNS:
		var from: Vector3 = _pick_place()
		var yaw: float = _luck.randf() * TAU
		await _start(from, yaw, mode)
		ticks += await _watch(mode, yaw, count)
		player.slide.release()
		player.slide.cancel()
		release_all()
	var minutes: float = ticks / 3600.0
	var words: PackedStringArray = PackedStringArray()
	for key: String in count:
		words.append("%s %.1f" % [key, count[key] / minutes])
	info("%-5s a minute: %s" % [Mode.keys()[mode], ", ".join(words)])
	var names: Array = _walls.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _walls[a] > _walls[b])
	info("      stopped by: %s" % ", ".join(names.slice(0, 12).map(func(one: String) -> String: return "%s x%d" % [one, _walls[one]])))


func _start(from: Vector3, yaw: float, mode: Mode) -> void:
	_rig.set_look_angles(yaw, -0.35)
	await place(from + Vector3.UP * 0.1)
	# Or a fall into a pit brings the player back to where the last run was.
	var hazard: WorldHazard = WorldHazard.find(player)
	if hazard != null:
		hazard._dry_place = from
	_rig.global_position = from + _rig.target_offset
	Input.action_press("move_forward")
	await frames(20)
	if mode == Mode.SLIDE:
		player.slide.press()
		player.slide.carry(Vector3.FORWARD.rotated(Vector3.UP, yaw) * _SLIDE_SPEED)
		await physics_frame


func _watch(mode: Mode, yaw: float, count: Dictionary) -> int:
	var last_place: Vector3 = player.global_position
	var last_speed: float = player.get_horizontal_speed()
	var last_arm: float = _arm.get_length()
	var air: int = 0
	var slow: int = 0
	var is_hop: bool = false
	var turn: float = _luck.randf_range(-0.6, 0.6)
	for tick in _TICKS:
		yaw += turn / 60.0
		_rig.set_look_angles(yaw, -0.35)
		if mode == Mode.HOP and tick % 70 == 10:
			(player.get_node("Jump") as PlayerJump).request()
			is_hop = true
		await physics_frame
		var step: Vector3 = player.global_position - last_place
		var speed: float = step.slide(Vector3.UP).length() * 60.0
		var is_down: bool = player.is_on_floor()
		if last_speed - speed > _STOP:
			count["stops"] += 1
			_note_wall()
		if speed > maxf(last_speed, player.get_horizontal_speed()) * 1.5 + 2.0:
			count["warps"] += 1
		if is_down and step.y > 0.12 + 1.1 * step.slide(Vector3.UP).length():
			count["throws"] += 1
		slow += 1
		if speed > 1.0:
			slow = 0
		if slow == 20:
			count["stuck"] += 1
			_note_wall("STUCK ")
		if is_down:
			if air > 0 and not is_hop:
				if air <= 8:
					count["blips"] += 1
				else:
					count["long_air"] += 1
			if air > 0:
				is_hop = false
			air = 0
		else:
			air += 1
		var arm: float = _arm.get_length()
		if absf(arm - last_arm) > 0.4:
			count["arm_jumps"] += 1
		last_arm = arm
		last_speed = speed
		last_place = player.global_position
		if player.global_position.y < horde.nav.origin.y - 8.0 or slow > 40:
			return tick
	return _TICKS


## Adds up what stood in the way, and how high it was.
func _note_wall(prefix: String = "") -> void:
	var ahead: Vector3 = player.get_move_direction().normalized()
	for n in player.get_slide_collision_count():
		var hit: KinematicCollision3D = player.get_slide_collision(n)
		if hit.get_angle() <= player.floor_max_angle:
			continue
		var top: float = 9.0
		var from: Vector3 = player.global_position + ahead * 0.75 + Vector3.UP * 1.6
		var down: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.2, player.collision_mask, [player.get_rid()]))
		if not down.is_empty():
			top = down["position"].y - player.global_position.y
		var kind: String = "wall"
		if top < 0.65:
			kind = "ledge %.1f" % snappedf(top, 0.1)
		elif top < 1.5:
			kind = "low"
		var body: Node = hit.get_collider() as Node
		if body == null:
			break
		var name: String = "%s%s/%s %s" % [prefix, str(body.get_parent().name).rstrip("0123456789@"), str(body.name).rstrip("0123456789@"), kind]
		_walls[name] = _walls.get(name, 0) + 1
		return
	_walls[prefix + "nothing"] = _walls.get(prefix + "nothing", 0) + 1


func _pick_place() -> Vector3:
	var nav: NavGrid = horde.nav
	for n in 4000:
		var cell: int = _luck.randi_range(0, nav.width * nav.depth - 1)
		if nav.walkable[cell] == 0:
			continue
		var center: Vector3 = nav.get_cell_center(cell)
		var is_open: bool = true
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			is_open = is_open and nav.is_walkable_at(center + side * nav.cell_size) and absf(nav.height_at(center + side * nav.cell_size) - nav.height_at(center)) < 0.5
		if is_open:
			center.y = nav.height_at(center)
			return center
	return player.global_position


## Runs through a crowd that cannot die. How much the speed changes from one
## tick to the next is what the player feels as stutter.
func _probe_crowd() -> void:
	var changes: PackedFloat32Array = PackedFloat32Array()
	var speeds: PackedFloat32Array = PackedFloat32Array()
	var turns: int = 0
	for run in 3:
		await clear_horde()
		await _start(_pick_place(), _luck.randf() * TAU, Mode.RUN)
		for n in 60:
			var at: Vector3 = player.global_position + Vector3.FORWARD.rotated(Vector3.UP, _luck.randf() * TAU) * _luck.randf_range(3.0, 14.0)
			if horde.nav.is_walkable_at(at):
				at.y = horde.nav.height_at(at)
				horde.agents.healths[spawn_tough(at)] = TOUGH
		var last: Vector3 = player.global_position
		var last_step: Vector3 = Vector3.ZERO
		for tick in 360:
			_rig.set_look_angles(_rig.get_yaw() + 0.012, -0.35)
			await physics_frame
			var step: Vector3 = (player.global_position - last).slide(Vector3.UP) * 60.0
			last = player.global_position
			if tick > 30:
				changes.append((step - last_step).length())
				speeds.append(step.length())
				if step.dot(last_step) < -0.5:
					turns += 1
			last_step = step
	changes.sort()
	var total: float = 0.0
	for one in speeds:
		total += one
	info("CROWD speed %.1f m/s, change in one tick: middle %.2f, worst tenth %.2f, worst hundredth %.2f m/s, thrown back %d times" % [total / speeds.size(),
		changes[changes.size() / 2], changes[changes.size() * 9 / 10], changes[changes.size() * 99 / 100], turns])
