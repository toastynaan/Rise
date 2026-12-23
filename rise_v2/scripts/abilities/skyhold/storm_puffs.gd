class_name StormPuffs
extends MultiMeshInstance3D
## Dark cloud around whatever strikes from the air. Every puff of Skyhold is
## in this one batch.
##
##   StormPuffs.of(self).show_at(key, place, 1.5)   call it every tick
##   StormPuffs.of(self).light_up(key)              it glows for a moment
##
## A puff grows while it is shown and thins out after the last call. The
## shader clears it away in front of the camera.

const _GROUP: String = "storm_puffs"
const _MOST: int = 70
const _CARDS: int = 3
const _GROW: float = 4.0
const _FADE: float = 2.2
const _DIM: float = 5.0
const _FOLLOW: float = 14.0
const _SHADER: Shader = preload("res://shaders/storm_puff.gdshader")


class Puff:
	var place: Vector3
	var shown: Vector3
	var size: float
	var life: float = 0.0
	var glow: float = 0.0
	var seed: float = randf()
	var tick: int = 0


var _puffs: Dictionary = {}


static func of(source: Node) -> StormPuffs:
	var puffs: StormPuffs = source.get_tree().get_first_node_in_group(_GROUP) as StormPuffs
	if puffs == null:
		puffs = StormPuffs.new()
		Level.of(source).add_child(puffs)
	return puffs


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = _MOST * _CARDS
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material_override = material


func show_at(key: int, place: Vector3, size: float) -> void:
	var puff: Puff = _puffs.get(key)
	if puff == null:
		if _puffs.size() >= _MOST:
			return
		puff = Puff.new()
		puff.shown = place
		_puffs[key] = puff
	puff.place = place
	puff.size = size
	puff.tick = Engine.get_physics_frames()


func light_up(key: int) -> void:
	if _puffs.has(key):
		(_puffs[key] as Puff).glow = 1.0


func _process(delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	var count: int = 0
	for key: int in _puffs.keys():
		var puff: Puff = _puffs[key]
		if now - puff.tick <= 2:
			puff.life = minf(puff.life + delta * _GROW, 1.0)
		else:
			puff.life -= delta * _FADE
			if puff.life <= 0.0:
				_puffs.erase(key)
				continue
		puff.glow = maxf(puff.glow - delta * _DIM, 0.0)
		puff.shown = puff.shown.lerp(puff.place, minf(_FOLLOW * delta, 1.0))
		for n in _CARDS:
			var angle: float = (puff.seed + n / float(_CARDS)) * TAU + puff.life
			var offset: Vector3 = Vector3(cos(angle), 0.35 * sin(angle * 2.0) + 0.25, sin(angle)) * puff.size * 0.36
			var card: Basis = Basis.from_scale(Vector3.ONE * puff.size * (0.8 + 0.4 * fposmod(puff.seed * (n + 3), 1.0)))
			multimesh.set_instance_transform(count, Transform3D(card, puff.shown + offset))
			multimesh.set_instance_custom_data(count, Color(fposmod(puff.seed * (n + 1.7), 1.0), puff.life, puff.glow))
			count += 1
	multimesh.visible_instance_count = count
