class_name PyreFire
extends Node3D
## The bonfire of Funeral Pyre: bones and logs, stacked and burning. It
## burns enemies that touch it, and it gives summons back: one of the
## standing army that dies within `reach` walks out of the flames a moment
## later, at no cost, and its grave closes.
##
## Made in code by the ability: set the values, then call light_up().

const _WALK_OUT_DELAY: float = 0.7
const _LOGS: int = 10
const _LOG_LENGTH: float = 2.0
const _FLAME_HEIGHT: float = 2.6
const _GROW_TIME: float = 0.4
const _FADE_TIME: float = 0.6
const _STEP_OUT: float = 1.1

var radius: float = 1.9
var reach: float = 8.0
var time_left: float = 8.0
## How many summons it may still give back.
var returns_left: int = 6
## Burning dead that step out when it is lit.
var first_dead: int = 0
var hit: HitInfo

## Summons it has given back so far.
var returned: int = 0

var _army: ArmySim
var _patch: FirePatch
## Who is on the way back: [unit, kind, grave, seconds].
var _waiting: Array[Array] = []
var _age: float = 0.0
var _flame: MeshInstance3D


func light_up(army: ArmySim, place: Vector3) -> void:
	_army = army
	Level.of(army).add_child(self)
	global_position = Vector3(place.x, army.horde.nav.height_at(place), place.z)
	reset_physics_interpolation()
	_build()
	_patch = FirePatches.light(self, global_position, radius, time_left, hit)
	army.fell.connect(_on_fell)
	for n in first_dead:
		BurningDead.of(army).raise(_get_spot())
	FireFx.pillar(self, global_position, radius * 0.7, 5.0, 0.6)
	FireFx.ring(self, global_position, radius * 2.0)
	Sfx.play(&"blast", -8.0)


func _exit_tree() -> void:
	if is_instance_valid(_army) and _army.fell.is_connected(_on_fell):
		_army.fell.disconnect(_on_fell)


func _on_fell(summon: Summon, grave: Grave) -> void:
	if returns_left <= 0 or summon.unit < 0 or summon.position.distance_to(global_position) > reach:
		return
	returns_left -= 1
	_waiting.append([summon.unit, summon.kind, grave, _WALK_OUT_DELAY])
	# A spark runs from the body to the fire.
	FlyingEmbers.toss(self, summon.position + Vector3.UP, global_position + Vector3.UP, _WALK_OUT_DELAY * 0.8, null, 0.0, 0.3)


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	for n in range(_waiting.size() - 1, -1, -1):
		_waiting[n][3] -= delta
		if _waiting[n][3] <= 0.0:
			var entry: Array = _waiting[n]
			_waiting.remove_at(n)
			_give_back(entry[0], entry[1], entry[2])
	if time_left <= -_FADE_TIME and _waiting.is_empty():
		queue_free()


func _give_back(unit: int, kind: int, grave: Grave) -> void:
	# Its ability may have raised another one meanwhile, or be gone.
	if _army.recruiter.count_missing(unit) == 0:
		return
	var summon: Summon = _army.raise(unit as ArmySim.Unit, _get_spot(), kind)
	if summon == null:
		return
	returned += 1
	if grave != null:
		_army.graves.use(grave)
	summon.face(summon.position - global_position)
	FireFx.burst(self, summon.position + Vector3.UP * 0.6, 1.2)
	Sfx.play(&"raise", -4.0)


## A place at the edge of the flames.
func _get_spot() -> Vector3:
	var nav: NavGrid = _army.horde.nav
	for attempt in 6:
		var spot: Vector3 = global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * _STEP_OUT
		if nav.is_walkable_at(spot):
			return spot
	return global_position


func _process(_delta: float) -> void:
	var share: float = clampf(_age / _GROW_TIME, 0.05, 1.0) * clampf(1.0 + time_left / _FADE_TIME, 0.0, 1.0)
	var room: float = ClearView.get_room(self, global_position + Vector3.UP, 0.8, 2.6)
	var tall: float = _FLAME_HEIGHT * share * lerpf(0.35, 1.0, room)
	_flame.scale = Vector3(radius * 0.62, maxf(tall, 0.01), radius * 0.62)
	_flame.position.y = tall * 0.5
	(_flame.material_override as ShaderMaterial).set_shader_parameter("opacity", share * lerpf(0.4, 1.0, room))
	FireLights.offer(self, global_position + Vector3.UP * 1.6, 4.0 * share)


## Logs leaned together like a tent, and a flame around them.
func _build() -> void:
	var log_mesh: CylinderMesh = CylinderMesh.new()
	log_mesh.top_radius = 0.09
	log_mesh.bottom_radius = 0.13
	log_mesh.height = _LOG_LENGTH
	log_mesh.radial_segments = 6
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = Color(0.09, 0.05, 0.035)
	wood.emission_enabled = true
	wood.emission = Color(0.8, 0.16, 0.02)
	wood.emission_energy_multiplier = 0.5
	for n in _LOGS:
		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.mesh = log_mesh
		beam.material_override = wood
		var angle: float = TAU * n / _LOGS
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		beam.basis = Basis(out.cross(Vector3.UP).normalized(), -0.62)
		beam.position = out * 0.62 + Vector3.UP * 0.7
		add_child(beam)
	_flame = FireLook.make_visual(FireLook.tube(), FireLook.wall(7.0, 0.6))
	add_child(_flame)
