class_name ArmyRenderer
extends Node3D
## Draws the player's dead: one batch of bodies for each look in SummonLooks.
##
## Attach to a Node3D child of Army, named "Renderer".
##
## It also draws phantoms: shadows that strike once and fade, with no
## summon behind them. show_phantom() adds one. They are visual only.

const SUMMON_SHADER: Shader = preload("res://shaders/summon.gdshader")
const _CAPACITY: int = 64
const _MAX_PHANTOMS: int = 24
const _PHANTOM_TIME: float = 0.45
## How far below the floor a buried body starts, as a share of its height.
const _BURIED: float = 1.05
const _BODY_HEIGHT: float = 1.95
## From this speed on it takes whole strides, in m/s.
const _FULL_STRIDE: float = 4.0
const _PASSING_ALPHA: float = 0.25
## Arms flung up and a green edge, like one that climbs out of a grave.
const _THROWN_POSE: float = 1.45
## A thrown body turns around this height.
const _CHEST: float = 1.0
const _SHADOW_ALPHA: float = 0.8
const _PASSING_THRALL_ALPHA: float = 0.75

var _army: ArmySim
var _batches: Array[MultiMesh] = []
## The green shields of warded warriors.
var _wards: MultiMesh
var _ward_count: int = 0
var _written: PackedInt32Array = PackedInt32Array()
var _phantoms: Array[Dictionary] = []


func _ready() -> void:
	_army = get_parent() as ArmySim
	for look in SummonLooks.COUNT:
		_add_batch(look)
	_written.resize(SummonLooks.COUNT)
	var ward: QuadMesh = QuadMesh.new()
	ward.size = Vector2(1.0, 1.35)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/ward.gdshader")
	_wards = PooledBatch.add_to(self, ward, material, _CAPACITY, false)


## A shadow of `look` strikes at `place`, facing `direction`, and fades.
func show_phantom(look: SummonLooks.Look, place: Vector3, direction: Vector3, size: float = 1.0, tint: Color = Color.WHITE) -> void:
	if _phantoms.size() >= _MAX_PHANTOMS:
		_phantoms.pop_front()
	_phantoms.append({"look": look, "place": place, "yaw": atan2(-direction.x, -direction.z), "age": 0.0, "size": size, "tint": tint})


func _process(delta: float) -> void:
	_written.fill(0)
	_ward_count = 0
	var fraction: float = Engine.get_physics_interpolation_fraction()
	for summon in _army.summons:
		if summon.state != Summon.State.HIDDEN:
			_ease_stride(summon, delta)
			_write_summon(summon, fraction)
	for n in range(_phantoms.size() - 1, -1, -1):
		var phantom: Dictionary = _phantoms[n]
		phantom["age"] += delta
		if phantom["age"] >= _PHANTOM_TIME:
			_phantoms.remove_at(n)
			continue
		_write_phantom(phantom)
	for look in SummonLooks.COUNT:
		_batches[look].visible_instance_count = _written[look]
	_wards.visible_instance_count = _ward_count


## The legs come to rest when it stops, instead of halting in mid-air.
func _ease_stride(summon: Summon, delta: float) -> void:
	var pace: float = summon.position.distance_to(summon.previous_position) * Engine.physics_ticks_per_second
	summon.stride = move_toward(summon.stride, clampf(pace / _FULL_STRIDE, 0.0, 1.0), delta * 7.0)


func _write_summon(summon: Summon, fraction: float) -> void:
	var type: SummonType = summon.type
	var place: Vector3 = summon.previous_position.lerp(summon.position, fraction)
	var pose: float = 0.0
	var depth: float = summon.get_depth()
	if depth > 0.0:
		place.y -= depth * _BODY_HEIGHT * _BURIED * summon.size
		pose = 1.0 + depth
	elif summon.state == Summon.State.THROWN:
		pose = _THROWN_POSE
	elif summon.arms > 0.0:
		pose = summon.arms
	elif summon.strike_age >= 0.0:
		pose = clampf(summon.strike_age / (type.wind_up + Summon.FOLLOW_THROUGH) * 0.98 + 0.01, 0.0, 1.0)
	var tint: Color = type.tint.srgb_to_linear()
	var flash: float = clampf(summon.flash_left / MannequinSpec.FLASH_TIME, 0.0, 1.0)
	var look: SummonLooks.Look = _army.get_look(summon)
	if look == SummonLooks.Look.WRAITH:
		tint = SummonLooks.WRAITH_TINT.srgb_to_linear()
	elif summon.look == SummonLooks.Look.CHAMPION:
		# A dead enemy that got up. See DeathDominionRule.raise_shadow().
		tint = Color(SummonLooks.SHADOW_TINT.srgb_to_linear(), _SHADOW_ALPHA)
	elif summon.is_passing() and look != SummonLooks.Look.ABOMINATION:
		tint.a = _PASSING_THRALL_ALPHA if look == SummonLooks.Look.THRALL or look == SummonLooks.Look.EMBER else _PASSING_ALPHA
	_write(look, place, summon.yaw, summon.size, tint, Color(summon.walk_phase, summon.stride, flash, pose))
	var is_thrown: bool = summon.state == Summon.State.THROWN
	if is_thrown:
		_turn_last(look, summon, place)
	var is_warded: bool = look == SummonLooks.Look.WARDED or look == SummonLooks.Look.KNIGHT
	var is_warded_too: bool = (look == SummonLooks.Look.THRALL or look == SummonLooks.Look.EMBER) and not summon.is_passing() and _army.has_rule(&"shields")
	if depth <= 0.0 and not is_thrown and (is_warded or is_warded_too):
		_write_ward(summon, place, flash, SummonLooks.GLOW if is_warded else SummonLooks.get_glow(look))


## Turns the body that was written last around its chest.
func _turn_last(look: int, summon: Summon, place: Vector3) -> void:
	var turn: Basis = Basis(Vector3.UP, summon.yaw) * summon.tumble
	var chest: Vector3 = Vector3.UP * _CHEST * summon.size
	var turned: Transform3D = Transform3D(turn.scaled(Vector3.ONE * summon.size), place + chest - turn * chest)
	_batches[look].set_instance_transform(_written[look] - 1, turned)


## A shield of light before a warrior. It flares when it is struck.
func _write_ward(summon: Summon, place: Vector3, flash: float, color: Color) -> void:
	if _ward_count >= _CAPACITY:
		return
	var turn: Basis = Basis(Vector3.UP, summon.yaw)
	var middle: Vector3 = place + (turn * Vector3(-0.1, 1.0, -0.5)) * summon.size
	_wards.set_instance_transform(_ward_count, Transform3D(turn.scaled(Vector3.ONE * summon.size), middle))
	_wards.set_instance_color(_ward_count, color)
	_wards.set_instance_custom_data(_ward_count, Color(flash, summon.home_angle, 0.0, 0.0))
	_ward_count += 1


func _write_phantom(phantom: Dictionary) -> void:
	var share: float = phantom["age"] / _PHANTOM_TIME
	var size: float = phantom["size"] * (1.0 - smoothstep(0.6, 1.0, share))
	_write(phantom["look"], phantom["place"], phantom["yaw"], size, Color(phantom["tint"], 0.3), Color(0.0, 0.0, 0.0, clampf(share * 1.3 + 0.2, 0.0, 0.99)))


func _write(look: int, place: Vector3, yaw: float, size: float, tint: Color, custom: Color) -> void:
	var slot: int = _written[look]
	if slot >= _CAPACITY:
		return
	_written[look] += 1
	var batch: MultiMesh = _batches[look]
	batch.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), place))
	batch.set_instance_color(slot, tint)
	batch.set_instance_custom_data(slot, custom)


## The material of a look, for whoever draws more of that body.
static func make_material(look: int) -> ShaderMaterial:
	var uniforms: Dictionary = SummonLooks.UNIFORMS[look]
	var body: RaisedBodies.Body = SummonLooks.BODIES[look]
	if body != RaisedBodies.Body.NONE:
		var fire: Color = SummonLooks.get_glow(look)
		var more: Dictionary = uniforms.duplicate()
		more.erase("glow_color")
		more["fire_color"] = fire
		more["fire_hot"] = fire.lerp(Color.WHITE, 0.5)
		return RaisedBodies.make_material(body, more)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SUMMON_SHADER
	for uniform_name: String in uniforms:
		material.set_shader_parameter(uniform_name, uniforms[uniform_name])
	return material


func _add_batch(look: int) -> void:
	var body: RaisedBodies.Body = SummonLooks.BODIES[look]
	var mesh: Mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS)
	if body != RaisedBodies.Body.NONE:
		mesh = RaisedBodies.get_mesh(body)
	_batches.append(PooledBatch.add_to(self, mesh, make_material(look), _CAPACITY, true))
