class_name FallingTower
extends Node3D
## A fallen Bone Colossus topples over and crushes a strip ten metres
## long. Four of the passing dead climb out of the wreck.
##
## Made in code with FallingTower.spawn(). It frees itself when done.

const _FALL_TIME: float = 0.6
const _LENGTH: float = 10.0
const _HALF_WIDTH: float = 1.7
const _DAMAGE: float = 60.0
const _FORCE: float = 14.0
const _WALL_FORCE: float = 20.0
const _DEAD: int = 4
const _DEAD_LIFE: float = 8.0

var _army: ArmySim
var _way: Vector3
var _hit: HitInfo
var _size: float


static func spawn(army: ArmySim, giant: Summon, way: Vector3) -> void:
	var tower: FallingTower = FallingTower.new()
	tower._army = army
	tower._way = way
	tower._size = giant.size
	tower._hit = army.make_hit(giant, _DAMAGE)
	tower._hit.force = _FORCE
	tower._hit.throws = true
	tower._hit.lift = 0.5
	Level.of(army).add_child(tower)
	tower.global_position = giant.position
	tower._play(giant.type.tint)


func _play(tint: Color) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rotation.y = atan2(-_way.x, -_way.z)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ArmyRenderer.SUMMON_SHADER
	var uniforms: Dictionary = SummonLooks.UNIFORMS[SummonLooks.Look.COLOSSUS]
	for uniform_name: String in uniforms:
		material.set_shader_parameter(uniform_name, uniforms[uniform_name])
	var body: MultiMesh = PooledBatch.add_to(self, MannequinMesh.build(MannequinSpec.ALL_PARTS), material, 1, true)
	body.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * _size), Vector3.ZERO))
	body.set_instance_color(0, tint.srgb_to_linear())
	# Arms thrown forward, as far as a strike raises them.
	body.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.5))
	body.visible_instance_count = 1
	var tween: Tween = create_tween()
	tween.tween_property(self, "rotation:x", -PI * 0.48, _FALL_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_crash)


func _crash() -> void:
	var from: Vector3 = global_position
	Hits.strip(_army, from, from + _way * _LENGTH, _HALF_WIDTH, _hit, _way)
	var level: Node = Level.of(_army)
	for n in 5:
		var place: Vector3 = from + _way * (n + 0.5) * _LENGTH / 5.0
		if not _army.horde.nav.is_walkable_at(place):
			break
		_army.bones.burst(place, 12, _way * 3.0 + Vector3.UP * 5.0, 1.8)
		_army.bones.dirt(place, 8, 6.0, 1.4)
		Destruction.blast(_army.get_tree(), place, _HALF_WIDTH, _WALL_FORCE)
		if n % 2 == 0:
			GraveFlash.spawn(level, place, 2.6, 1.0)
		if n < _DEAD:
			_army.raise_passing(place, _DEAD_LIFE, &"bone_colossus")
	GameEvents.camera_shake_requested.emit(0.7)
	Sfx.play(&"blast", -2.0)
	queue_free()
