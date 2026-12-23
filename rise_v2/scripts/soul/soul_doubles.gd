class_name SoulDoubles
extends Node3D
## The Twinsoul's echo and doubles. A double fires every automatic ability
## that the player fires, a moment later, from where it stands and at 40%
## strength. Three at most, the echo counted when it fires.
##
##   var doubles: SoulDoubles = SoulDoubles.of(self)
##   doubles.plant(place, 8.0)       a double stands there for eight seconds
##   doubles.get_places()            where doubles stand now
##
## Doubles raise no summons, use no class skill and heal nothing. Their hits
## carry states but are side effects. Enemies do not see them. An ability that
## is always on and never fires, such as Blade Orbit, stays with the player.
##
## Each double holds its own copy of every ability it has fired. A copy never
## fires by itself. While it works, PlayerOffense.double_share is set and the
## player counts as standing where the double stands.
##
## With the trait the_way_back a double whose time is up runs to the player
## and executes the Fading on its way.

const MOST: int = 3
const SHARE: float = 0.4
const _GROUP: String = "soul_doubles"
const _SOURCE: StringName = &"the_way_back"
const _RUN_SPEED: float = 15.0
const _RUN_TIME: float = 2.5
const _RUN_WIDTH: float = 1.3
## Ticks between the player's attack and that of the first double.
const _LATE: int = 5


class Double:
	var place: Vector3
	var before: Vector3
	var left: float
	var is_running: bool = false
	var body: MeshInstance3D
	var look: ShaderMaterial
	var walk: float = 0.0
	var strength: float = 0.0
	## Holds the copies, where the double stands.
	var hands: Node3D
	## A copy of each ability it has fired, by the ability.
	var copies: Dictionary = {}


var _player: PlayerController
var _doubles: Array[Double] = []
var _echo: Double
var _echo_fires: bool = false
var _is_echo_shown: bool = false
## What still fires: [tick, ability, double].
var _queue: Array[Array] = []


static func of(source: Node) -> SoulDoubles:
	var doubles: SoulDoubles = find(source)
	if doubles == null:
		doubles = SoulDoubles.new()
		Level.of(source).add_child(doubles)
	return doubles


## Null when there never was an echo or a double.
static func find(source: Node) -> SoulDoubles:
	return source.get_tree().get_first_node_in_group(_GROUP) as SoulDoubles


## Called every tick by the Divided Soul rule.
func show_echo(place: Vector3, fires: bool) -> void:
	if _echo == null:
		_echo = _make(place, INF)
	_echo.before = _echo.place
	_echo.place = place
	_echo_fires = fires
	if not fires:
		_drop_copies(_echo)
	_is_echo_shown = true


func hide_echo() -> void:
	_is_echo_shown = false
	_echo_fires = false
	if _echo != null:
		_drop_copies(_echo)


## INF while there is no echo.
func get_echo_place() -> Vector3:
	return _echo.place if _is_echo_shown else Vector3.INF


func plant(place: Vector3, seconds: float) -> bool:
	if _count_firing() >= MOST:
		return false
	_doubles.append(_make(place, seconds))
	SoulFx.implode(self, place, 1.8)
	SoulFx.flash(self, place, 4.0)
	return true


func get_places() -> PackedVector3Array:
	var places: PackedVector3Array = PackedVector3Array()
	for double in _get_firing():
		places.append(double.place)
	return places


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = PlayerController.find(self)
	_player.offense.after_fire.append(_on_fired)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.offense.after_fire.erase(_on_fired)


func _count_firing() -> int:
	return _get_firing().size()


func _get_firing() -> Array[Double]:
	var firing: Array[Double] = []
	for double in _doubles:
		if not double.is_running:
			firing.append(double)
	if _echo_fires and _is_echo_shown:
		firing.append(_echo)
	return firing


func _on_fired(ability: Ability) -> void:
	if ability.definition.school == Schools.School.NECROMANCY:
		return
	var firing: Array[Double] = _get_firing()
	for n in mini(firing.size(), MOST):
		_queue.append([Engine.get_physics_frames() + _LATE * (n + 1), ability, firing[n]])


func _physics_process(delta: float) -> void:
	while not _queue.is_empty() and int(_queue[0][0]) <= Engine.get_physics_frames():
		var entry: Array = _queue.pop_front()
		if is_instance_valid(entry[1]) and not (entry[1] as Ability).is_queued_for_deletion():
			_fire(entry[2], entry[1])
	if _echo != null:
		_work(_echo, delta)
	for n in range(_doubles.size() - 1, -1, -1):
		var double: Double = _doubles[n]
		double.left -= delta
		double.before = double.place
		_work(double, delta)
		if double.is_running:
			_run(double, delta)
		if double.left > 0.0:
			continue
		if not double.is_running and _player.traits.has(_SOURCE):
			double.is_running = true
			double.left = _RUN_TIME
			SoulFx.ring(self, double.place, 1.6)
			Sfx.play(&"dash", -6.0)
			continue
		SoulFx.tear(self, double.place, 0.0)
		double.body.queue_free()
		double.hands.queue_free()
		_doubles.remove_at(n)


## Lets a double fire its own copy of an ability.
func _fire(double: Double, ability: Ability) -> void:
	if not is_instance_valid(double.hands) or double.hands.is_queued_for_deletion():
		return
	var here: Vector3 = _enter(double)
	var copy: Ability = double.copies.get(ability)
	if copy == null:
		copy = (ability.definition.behaviour as GDScript).new() as Ability
		copy.setup(ability.definition, _player)
		copy.set("_cooldown_left", INF)
		double.hands.add_child(copy)
		copy.set_physics_process(false)
		double.copies[ability] = copy
	if copy.rank != ability.rank or copy.tier != ability.tier or copy.get_milestones().size() != ability.get_milestones().size():
		copy.restore(ability.get_steps(), ability.get_milestones(), ability.tier)
	copy._activate()
	_leave(here)


## What a copy does between two shots, such as a second cut.
func _work(double: Double, delta: float) -> void:
	if double.copies.is_empty():
		return
	var here: Vector3 = _enter(double)
	for ability: Variant in double.copies.keys():
		var copy: Ability = double.copies[ability]
		if is_instance_valid(ability) and not (ability as Ability).is_queued_for_deletion():
			copy._physics_process(delta)
		else:
			copy.queue_free()
			double.copies.erase(ability)
	_leave(here)


func _enter(double: Double) -> Vector3:
	var here: Vector3 = _player.global_position
	double.hands.global_position = double.place
	_player.offense.double_share = SHARE
	_player.global_position = double.place
	return here


func _leave(here: Vector3) -> void:
	_player.global_position = here
	_player.offense.double_share = 0.0


func _drop_copies(double: Double) -> void:
	for ability: Variant in double.copies:
		(double.copies[ability] as Ability).queue_free()
	double.copies.clear()


func _run(double: Double, delta: float) -> void:
	double.place = double.place.move_toward(_player.global_position, _RUN_SPEED * delta)
	var marks: MarkRules = MarkRules.find(self)
	if marks != null:
		marks.execute_near(double.place, _RUN_WIDTH, _SOURCE)
	if double.place.distance_to(_player.global_position) < 0.6:
		double.left = 0.0


func _make(place: Vector3, seconds: float) -> Double:
	var double: Double = Double.new()
	double.place = place
	double.before = place
	double.left = seconds
	double.hands = Node3D.new()
	add_child(double.hands)
	double.hands.global_position = place
	double.look = SoulLook.ghost_material(true)
	double.look.set_shader_parameter("leg_swing", 0.7)
	double.look.set_shader_parameter("fray", Vector2(-0.3, 0.5))
	double.look.set_shader_parameter("single_strength", 0.0)
	double.body = SoulLook.show(MannequinMesh.build(MannequinSpec.ALL_PARTS), double.look)
	add_child(double.body)
	double.body.global_position = place
	double.body.rotation.y = _player.get_facing_direction().signed_angle_to(Vector3.FORWARD, Vector3.DOWN)
	return double


func _process(delta: float) -> void:
	for double in _doubles:
		_show(double, delta, 1.0, 0.3)
	if _echo != null:
		_show(_echo, delta, 1.0 if _is_echo_shown else 0.0, 0.3 if _echo_fires else 0.08)


## `body` is how solid it looks. One that fires is brighter than the echo.
func _show(double: Double, delta: float, wanted: float, body: float) -> void:
	double.strength = move_toward(double.strength, wanted, delta * 4.0)
	double.body.visible = double.strength > 0.01
	var step_taken: Vector3 = double.place - double.before
	double.body.global_position = double.before.lerp(double.place, Engine.get_physics_interpolation_fraction())
	var flat: Vector3 = RiftSpots.flat(step_taken)
	var speed: float = flat.length() * Engine.physics_ticks_per_second
	if speed > 0.5:
		double.body.rotation.y = lerp_angle(double.body.rotation.y, atan2(-flat.x, -flat.z), minf(12.0 * delta, 1.0))
		double.walk += delta * minf(speed, 9.0) * 1.9
	double.look.set_shader_parameter("single_walk", double.walk)
	double.look.set_shader_parameter("single_strength", double.strength)
	double.look.set_shader_parameter("body", body)
