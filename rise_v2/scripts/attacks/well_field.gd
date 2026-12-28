class_name WellField
extends Node3D
## One open gravity well. It drags swarm enemies to its middle until its
## time runs out, then closes.
##
## Made in code by the well abilities (common/well_ability.gd): create it, set the values
## below, add it to the level at the well's position.
##
## While open it is in the group "gravity_wells". Other abilities look for
## that group: anything that aims at the thickest group of enemies aims at
## an open well.

## Every open well is in this group.
const GROUP: String = "gravity_wells"

var radius: float = 5.0
var color: Color = Color(0.85, 0.7, 0.4)
var duration: float = 3.0
## How fast enemies are dragged inward, in m/s.
var pull_speed: float = 9.0
## Hit dealt to everything near the middle when the well closes. Optional.
var crush_hit: HitInfo
## Hit that throws everything outward when the well closes. Optional.
var release_hit: HitInfo

var _time_left: float = 0.0
var _horde: HordeSim
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUP)
	_time_left = duration
	_horde = HordeSim.find(self)
	_add_visual()
	Sfx.play(&"well")


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _horde != null:
		_horde.pull_circle(global_position, radius, pull_speed)
	if _time_left <= 0.0:
		_close()


func _process(delta: float) -> void:
	_ring.rotate_y(delta * 3.0)
	# The ring tightens as the well runs down.
	var size: float = radius * lerpf(0.35, 1.0, clampf(_time_left / duration, 0.0, 1.0))
	_ring.scale = Vector3(size, 1.0, size)


func _close() -> void:
	if crush_hit != null:
		Hits.circle(self, global_position, radius * 0.7, crush_hit)
	if release_hit != null:
		Hits.circle(self, global_position, radius, release_hit)
		Destruction.blast(get_tree(), global_position, radius, release_hit.force)
		BlastRing.spawn(Level.of(self), global_position, radius)
		Sfx.play(&"blast")
	queue_free()


func _add_visual() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 5
	var material: ShaderMaterial = ForceLook.glow(0.8)
	SchoolPaint.fill_with(material, color)
	torus.material = material
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.position = Vector3.UP * 0.2
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	var core: SphereMesh = SphereMesh.new()
	core.radius = 0.6
	core.height = 1.2
	var core_material: ShaderMaterial = ForceLook.glow(1.0)
	SchoolPaint.fill_with(core_material, color)
	core.material = core_material
	var core_visual: MeshInstance3D = MeshInstance3D.new()
	core_visual.mesh = core
	core_visual.position = Vector3.UP * 1.6
	add_child(core_visual)
