extends Ability
## Blade Orbit (Blade). Blades circle the player. Each one cuts everything
## between the player and itself as it sweeps round, so enemies pressed
## against the player are cut too.
##
## Values read from the data file: blades, damage, radius, spin (radians
## per second), cooldown (seconds between flares), flare (1 from the rank
## that flares).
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
const _BLADE_COLOR: Color = Color(0.86, 0.88, 0.95)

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

	# A blade cuts again once it has swept its own width, so nothing in
	# its path is skipped and nothing is cut twice in one pass.
	var interval: float = minf(2.0 * _BLADE_REACH / (value("spin", 3.2) * radius), _MAX_CUT_INTERVAL)
	if well != null:
		interval *= 0.5
	for index in _blades.size():
		var blade_angle: float = _angle + TAU * index / _blades.size()
		var outward: Vector3 = Vector3(cos(blade_angle), 0.0, sin(blade_angle))
		var blade: MeshInstance3D = _blades[index]
		blade.global_position = _center + outward * radius + Vector3.UP * _BLADE_HEIGHT
		blade.rotation.y = -blade_angle
		_cut_timers[index] -= delta
		if _cut_timers[index] <= 0.0:
			_cut_timers[index] = interval
			_cut_along(outward, radius)


## The cooldown is only used for the rank 5 flare.
func _activate() -> bool:
	if value("flare", 0.0) >= 1.0:
		_flare_left = _FLARE_TIME
	return true


func _on_rank_changed() -> void:
	var wanted: int = int(value("blades", 2.0))
	while _blades.size() < wanted:
		_add_blade()


## Cuts the strip from the middle of the orbit out to a blade. Bodies are
## thrown the way the blade is moving.
func _cut_along(outward: Vector3, radius: float) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	var moving: Vector3 = Vector3(-outward.z, 0.0, outward.x)
	Hits.strip(self, _center + outward * 0.5, _center + outward * radius, _BLADE_REACH, hit, moving)


func _find_well() -> Node3D:
	if not player.traits.has(&"orbit_follows_well"):
		return null
	return get_tree().get_first_node_in_group(Targeting.WELL_GROUP) as Node3D


func _add_blade() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.1, 0.45, 1.2)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = _BLADE_COLOR
	material.emission_enabled = true
	material.emission = _BLADE_COLOR
	material.emission_energy_multiplier = 0.6
	box.material = material
	var blade: MeshInstance3D = MeshInstance3D.new()
	blade.mesh = box
	add_child(blade)
	_blades.append(blade)
	# Spread the first cuts out so the blades do not all cut on one tick.
	_cut_timers.append(_MAX_CUT_INTERVAL * _blades.size() / 6.0)
