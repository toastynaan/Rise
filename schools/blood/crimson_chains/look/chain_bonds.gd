class_name ChainBonds
extends Node3D
## The chains that hold an enemy down: one wound round its body, and three from its chest
## into the ground, each with a spike at its end. Visual only. Used by ChainHook.
##
##   bonds.nail(horde, spot, way, size)    they shoot out of the body
##   bonds.show_on(chest, age)             every frame, wherever the body strains to
##   bonds.pull_tight()                    each time they cut
##   bonds.let_go()                        they tear and are gone

const _CHAINS: int = 3
const _SPREAD: float = 1.15
const _SHOOT_TIME: float = 0.11
const _TIGHT_TIME: float = 0.16
const _LINK_WIDTH: float = 0.075
const _WRAP_WIDTH: float = 0.07
const _WRAP_POINTS: int = 20
const _WRAP_TURNS: float = 2.0
## From the chest down to the hips, and how far out from the middle of the body.
const _WRAP_DROP: float = 0.5
const _WRAP_RADIUS: float = 0.29
const _SPIKE: float = 0.42
## Heartstring: how high over the chest the heart beats.
const _HEART_HEIGHT: float = 1.25

## Heartstring: a heart of hard blood beats above them, until it breaks.
var has_heart: bool = false

var _size: float = 1.0
var _turn: float = 0.0
var _ends: PackedVector3Array = PackedVector3Array()
var _chains: Array[BloodStrand] = []
var _wrap: BloodStrand
var _spikes: MultiMeshInstance3D
var _heart: ChainHeart
var _tight: float = 0.0
var _shot_for: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	for n in _CHAINS:
		_chains.append(BloodStrand.make(_LINK_WIDTH, 2, 0.0))
		add_child(_chains[n])
	_wrap = BloodStrand.make(_WRAP_WIDTH, 2, 0.0)
	_wrap.is_smooth = false
	add_child(_wrap)
	_spikes = MultiMeshInstance3D.new()
	_spikes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spikes.material_override = BloodSpearLook.get_crystal()
	_spikes.multimesh = MultiMesh.new()
	_spikes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_spikes.multimesh.mesh = BloodCrystal.get_spike(1)
	_spikes.multimesh.instance_count = _CHAINS
	_spikes.set_instance_shader_parameter("heat", 0.6)
	add_child(_spikes)
	if has_heart:
		_heart = ChainHeart.new()
		add_child(_heart)


## Two go on past the body and one comes back, the way the hook flew.
func nail(horde: HordeSim, spot: Vector3, way: Vector3, size: float) -> void:
	_size = size
	_turn = atan2(way.z, way.x)
	move_to(horde, spot)


func move_to(horde: HordeSim, spot: Vector3) -> void:
	_ends.clear()
	for n in _CHAINS:
		var angle: float = _turn + PI / 3.0 + TAU * n / _CHAINS
		var end: Vector3 = spot + Vector3(cos(angle), 0.0, sin(angle)) * _SPREAD * _size
		if horde.nav.is_walkable_at(end):
			end.y = horde.nav.height_at(end)
		_ends.append(end)


## Where the chains go into the ground.
func get_ends() -> PackedVector3Array:
	return _ends


func pull_tight() -> void:
	_tight = _TIGHT_TIME


func _process(delta: float) -> void:
	_tight = maxf(_tight - delta, 0.0)
	_shot_for += delta


func show_on(chest: Vector3, age: float) -> void:
	var out: float = smoothstep(0.0, _SHOOT_TIME, _shot_for)
	var squeeze: float = _tight / _TIGHT_TIME
	for n in _CHAINS:
		_show_chain(n, chest, out, squeeze)
	_show_wrap(chest, squeeze)
	if _heart != null:
		_heart.position = chest + Vector3.UP * _HEART_HEIGHT * _size
		_heart.beat(age, ChainHook.WOUND_GAP)


func _show_chain(n: int, chest: Vector3, out: float, squeeze: float) -> void:
	const POINTS: int = 8
	var end: Vector3 = chest.lerp(_ends[n], out)
	var points: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for step in POINTS:
		var share: float = float(step) / (POINTS - 1)
		# It hangs a little, and is straight for a moment when it cuts.
		points.append(chest.lerp(end, share) + Vector3.DOWN * sin(share * PI) * 0.1 * (1.0 - squeeze))
		widths.append(1.0 + 0.25 * squeeze)
	_chains[n].show_path(points, widths)
	var away: Vector3 = (_ends[n] - chest).slide(Vector3.UP).normalized()
	var stand: Vector3 = (Vector3.UP + away * 0.7).normalized()
	var side: Vector3 = stand.cross(away.cross(Vector3.UP)).normalized()
	var tall: float = maxf(_SPIKE * _size * smoothstep(0.7, 1.0, out), 0.001)
	_spikes.multimesh.set_instance_transform(n, Transform3D(Basis(side * tall * 1.3, stand * tall, side.cross(stand) * tall * 1.3), _ends[n] + Vector3.DOWN * 0.06))


## Round the body, from the chest to the hips. What is behind the body is hidden by it.
func _show_wrap(chest: Vector3, squeeze: float) -> void:
	var grown: float = smoothstep(0.0, _SHOOT_TIME * 1.6, _shot_for)
	var radius: float = _WRAP_RADIUS * _size * (1.0 - 0.14 * squeeze)
	var points: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for n in _WRAP_POINTS:
		var share: float = float(n) / (_WRAP_POINTS - 1) * grown
		var angle: float = _turn + share * TAU * _WRAP_TURNS
		points.append(chest + Vector3(cos(angle) * radius, (0.12 - _WRAP_DROP * share) * _size, sin(angle) * radius))
		widths.append(1.0)
	_wrap.show_path(points, widths)


func let_go() -> void:
	for chain in _chains:
		chain.let_go(0.2)
	_wrap.let_go(0.2)
	for end in _ends:
		BloodSplash.shatter(self, end + Vector3.UP * 0.15, Vector3.UP, 3, 0.14)
	queue_free()
