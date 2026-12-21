extends Ability
## Blade Orbit (Blade). Blades circle the player. Each one cuts everything
## between the player and itself as it sweeps round, so enemies pressed
## against the player are cut too.
##
## Values read from the data file: blades, damage, radius, spin (radians
## per second), cooldown (seconds between flares), flare (1 once the
## circle flares), rings (2 with the Outer Ring form: a second ring of as
## many blades circles further out, the other way round).
##
## With the "orbit_follows_well" trait the blades leave the player and
## circle an active gravity well, cutting twice as often.

## Half the width of the strip a blade cuts, in meters.
const _BLADE_REACH: float = 0.9
## The longest a blade waits between cuts, in seconds.
const _MAX_CUT_INTERVAL: float = 0.3
const _BLADE_HEIGHT: float = 1.0
const _FLARE_TIME: float = 0.7
const _FLARE_REACH: float = 2.1
const _CUT_FORCE: float = 3.0
const _BLADE_COLOR: Color = Color(0.62, 0.68, 0.85)
## How much wider each further ring is than the one inside it.
const _RING_STEP: float = 0.9

var _blades: Array[MeshInstance3D] = []
var _cut_timers: Array[float] = []
var _angle: float = 0.0
var _flare_left: float = 0.0
var _center: Vector3 = Vector3.ZERO


func _ready() -> void:
	# The blades are placed in world space so they can leave the player.
	top_level = true
	_center = player.global_position


func _physics_process(delta: float) -> void:
	super(delta)
	_flare_left = maxf(_flare_left - delta, 0.0)
	_angle += value("spin", 3.2) * delta

	var well: Node3D = _find_well()
	var goal: Vector3 = player.global_position
	var radius: float = scaled_area(value("radius", 2.6))
	if well != null:
		goal = well.global_position
	elif _flare_left > 0.0:
		radius *= lerpf(1.0, _FLARE_REACH, sin(PI * _flare_left / _FLARE_TIME))
	_center = _center.lerp(goal, 1.0 - exp(-12.0 * delta))

	var rings: int = _get_rings()
	var per_ring: float = maxf(float(_blades.size()) / rings, 1.0)
	for index in _blades.size():
		# Blades are dealt to the rings in turn. Odd rings turn the other way.
		var ring: int = index % rings
		var turn: float = 1.0
		if ring % 2 == 1:
			turn = -1.0
		var ring_radius: float = radius * (1.0 + _RING_STEP * ring)
		var place_in_ring: float = floorf(float(index) / rings)
		var blade_angle: float = turn * _angle + TAU * place_in_ring / per_ring
		var outward: Vector3 = Vector3(cos(blade_angle), 0.0, sin(blade_angle))
		var blade: MeshInstance3D = _blades[index]
		blade.global_position = _center + outward * ring_radius + Vector3.UP * _BLADE_HEIGHT
		blade.rotation.y = -blade_angle
		_cut_timers[index] -= delta
		if _cut_timers[index] <= 0.0:
			# A blade cuts again once it has swept its own width, so nothing
			# in its path is skipped and nothing is cut twice in one pass.
			_cut_timers[index] = minf(2.0 * _BLADE_REACH / (value("spin", 3.2) * ring_radius), _MAX_CUT_INTERVAL)
			if well != null:
				_cut_timers[index] *= 0.5
			# The inner ring cuts from the player out. A further ring cuts
			# the band beyond the ring inside it.
			var inner: float = 0.5
			if ring > 0:
				inner = radius * (1.0 + _RING_STEP * (ring - 1))
			_cut_along(outward * turn, outward * inner, outward * ring_radius)


## The cooldown is only used for the flare.
func _activate() -> bool:
	if value("flare", 0.0) >= 1.0:
		_flare_left = _FLARE_TIME
	return true


func _on_upgraded() -> void:
	var wanted: int = int(value("blades", 1.0)) * _get_rings()
	while _blades.size() < wanted:
		_add_blade()


func _get_rings() -> int:
	return maxi(int(value("rings", 1.0)), 1)


## Cuts the strip between two points given from the middle of the orbit.
## Bodies are thrown the way the blade is moving: `heading` is the blade's
## outward direction, turned round for a ring that spins backwards.
func _cut_along(heading: Vector3, from: Vector3, to: Vector3) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	var moving: Vector3 = Vector3(-heading.z, 0.0, heading.x)
	Hits.strip(self, _center + from, _center + to, _BLADE_REACH, hit, moving)


func _find_well() -> Node3D:
	if not player.traits.has(&"orbit_follows_well"):
		return null
	return get_tree().get_first_node_in_group(WellField.GROUP) as Node3D


func _add_blade() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.05, 0.22, 1.3)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = _BLADE_COLOR
	material.emission_enabled = true
	material.emission = _BLADE_COLOR
	material.emission_energy_multiplier = 0.25
	box.material = material
	var blade: MeshInstance3D = MeshInstance3D.new()
	blade.mesh = box
	add_child(blade)
	_blades.append(blade)
	# Spread the first cuts out so the blades do not all cut on one tick.
	_cut_timers.append(_MAX_CUT_INTERVAL * _blades.size() / 6.0)
