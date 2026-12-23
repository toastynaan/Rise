class_name HellMaw
extends Node3D
## The mouth of Hellmouth. It tears open, drinks the spilled blood around it
## for a second with the light enemies standing in that blood, then throws it
## all up as a column of burning blood. The more it drank, the bigger the
## column, up to `full_size` times.
##
## Made in code by the Hellmouth skill: set the values, add it to the level,
## then call open(). It frees itself. Bosses and heavy enemies are not
## carried, only hit.

const _OPEN_TIME: float = 0.22
const _POUR_TIME: float = 1.0
const _COLUMN_TIME: float = 0.85
const _CLOSE_TIME: float = 0.35
const _LOOK_TICKS: int = 5
const _CARRY_SPEED: float = 11.0
const _HALF_LENGTH: float = 2.6
const _HALF_WIDTH: float = 1.15
const _TEETH: int = 14
const _WIDEST: float = 5.2
const _GOUTS: int = 12
const _FULL_GOUTS: int = 34
const _RAIN_DROPS: int = 26
const _SHADER: Shader = preload("res://shaders/hell_maw.gdshader")

var hit: HitInfo
var reach: float = 10.0
var radius: float = 2.0
var height: float = 4.5
var full_blood: float = 110.0
var full_size: float = 3.0
var full_damage: float = 2.5
var most_bodies: int = 30
## True: wet blood rains back on the floor around it.
var rains_back: bool = false

## Cells of blood it has swallowed.
var drunk: int = 0
## How many times its smallest size the column was. 0 before it erupts.
var size_reached: float = 0.0

var _age: float = 0.0
var _tick: int = 0
var _horde: HordeSim
var _blood: SpilledBlood
var _first_count: int = 0
## Serials of the enemies the blood carries.
var _carried: Dictionary = {}
var _mouth: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()
var _teeth: Array[MeshInstance3D] = []
var _columns: Array[MeshInstance3D] = []
var _light: OmniLight3D


func open(place: Vector3, way: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_blood = SpilledBlood.of(self)
	global_transform = Transform3D(Basis.looking_at(way), place)
	_first_count = _blood.get_places(place, reach).size()
	_add_visuals()
	DustClouds.puff(self, place + Vector3.UP * 0.3, 1.6)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"breach", -7.0)


func get_share() -> float:
	return clampf(drunk / full_blood, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	if size_reached > 0.0:
		if _age >= _POUR_TIME + _COLUMN_TIME + _CLOSE_TIME:
			queue_free()
		return
	_pour(delta)
	_carry()
	if _age >= _POUR_TIME:
		_erupt()


## The blood crawls in from all sides, and ropes of it leap ahead.
func _pour(delta: float) -> void:
	var before: int = _blood.get_places(global_position, reach).size()
	_blood.crawl(global_position, reach / _POUR_TIME * 1.15 * delta, reach)
	var places: PackedVector3Array = _blood.get_places(global_position, reach)
	drunk += maxi(before - places.size(), 0)
	if _tick % 2 == 0 and not places.is_empty():
		var from: Vector3 = places[randi() % places.size()]
		var in_way: Vector3 = (global_position - from).limit_length(3.0)
		BloodFx.tendril(self, from + Vector3.UP * 0.08, from + in_way + Vector3.UP * 0.12, 0.22)


func _carry() -> void:
	if _tick % _LOOK_TICKS == 1:
		for index in _horde.query_circle(global_position, reach):
			if _carried.size() >= most_bodies:
				break
			if not _horde.is_agent_heavy(index) and _blood.is_wet(_horde.agents.positions[index]):
				_carried[_horde.agents.serials[index]] = true
	for serial: int in _carried.keys():
		var index: int = _horde.agents.find(serial)
		if index == -1:
			_carried.erase(serial)
			continue
		var spot: Vector3 = global_position + global_basis.x * (fmod(serial * 0.37, 1.0) - 0.5) * _HALF_LENGTH
		_horde.bodies.carry(index, spot + Vector3.UP * 0.12, _CARRY_SPEED)


func _erupt() -> void:
	# What is still on its way comes too.
	drunk = maxi(drunk + _blood.drink(global_position, reach), _first_count)
	var share: float = get_share()
	size_reached = lerpf(1.0, full_size, share)
	for serial: int in _carried:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.agents.throw_marks[index] &= ~ForceThrows.Mark.CARRIED
	var wide: float = minf(radius * lerpf(1.0, full_size * 0.8, share), _WIDEST)
	hit.damage *= lerpf(1.0, full_damage, share)
	Hits.circle(self, global_position, wide + 0.4, hit)
	HellfireRule.pour(self, global_position, wide)
	Destruction.blast(get_tree(), global_position, wide, hit.force * size_reached)
	_show_eruption(wide, share)


func _show_eruption(wide: float, share: float) -> void:
	var tall: float = height * size_reached
	_add_column(FireLook.tube(), HellfireLook.wall(5.0 + wide * 3.0, 1.2, 0.8), wide, tall)
	_add_column(FireLook.tube(), HellfireLook.wall(4.0 + wide * 2.0, -1.8, 1.0), wide * 0.62, tall * 1.1)
	_add_column(FireLook.funnel(), BloodLook.liquid(0.35, 0.0, 0.8), wide * 0.4, tall * 0.9)
	FireFx.ring(self, global_position, wide * 2.0)
	BloodFx.burst(self, global_position, wide * 1.8)
	DustClouds.puff(self, global_position + Vector3.UP * 0.4, 1.2, Color(0.1, 0.03, 0.03))
	var rain: BloodRain = BloodRain.of(self)
	for n in roundi(lerpf(_GOUTS, _FULL_GOUTS, share)):
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		rain.toss(global_position + Vector3.UP * tall * randf_range(0.3, 0.8), _on_floor(way * wide * randf_range(1.1, 2.2)), randf_range(0.6, 1.0), null, 0.9, randf_range(0.2, 0.38))
	if rains_back:
		var wet: HitInfo = HitInfo.new()
		wet.school = Schools.School.BLOOD
		wet.damage = hit.damage * 0.05
		wet.wounds = 1
		wet.is_secondary = true
		wet.source = hit.source
		for n in _RAIN_DROPS:
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _RAIN_DROPS)
			rain.toss(global_position + Vector3.UP * tall * 0.9, _on_floor(way * randf_range(2.0, reach * 0.9)), randf_range(1.5, 2.1), wet, 1.1, 0.26, false)
	GameEvents.camera_shake_requested.emit(0.45 + 0.35 * share)
	HitStop.stop(0.05)
	Sfx.play(&"blast", 1.0)
	Sfx.play(&"breach", -4.0)


func _on_floor(offset: Vector3) -> Vector3:
	var place: Vector3 = global_position + offset
	place.y = _horde.nav.height_at(place)
	return place


func _process(_delta: float) -> void:
	var share: float = get_share()
	var opened: float = ease(clampf(_age / _OPEN_TIME, 0.0, 1.0), 0.35)
	var since: float = _age - _POUR_TIME
	if since > _COLUMN_TIME:
		opened = clampf(1.0 - (since - _COLUMN_TIME) / _CLOSE_TIME, 0.0, 1.0)
	var grown: float = 1.0 + 0.5 * share
	_material.set_shader_parameter("half_size", Vector2(_HALF_LENGTH, _HALF_WIDTH * maxf(opened, 0.02)) * grown)
	_material.set_shader_parameter("level", clampf(_age / _POUR_TIME, 0.0, 1.0) * (0.3 + 0.7 * share))
	_material.set_shader_parameter("heat", 0.35 + 0.65 * clampf(_age / _POUR_TIME, 0.0, 1.0))
	for n in _teeth.size():
		_place_tooth(n, opened, grown)
	_light.light_energy = opened * (0.8 + 1.2 * share)
	if size_reached > 0.0:
		var stand: float = smoothstep(0.0, 0.1, since) * (1.0 - smoothstep(_COLUMN_TIME * 0.45, _COLUMN_TIME, since))
		_light.light_energy += 4.0 * stand
		for column in _columns:
			var wide: float = column.get_meta(&"wide") * (0.55 + 0.45 * stand)
			var tall: float = column.get_meta(&"tall") * maxf(stand, 0.01)
			column.scale = Vector3(wide, tall, wide)
			column.position.y = tall * 0.5
			column.rotation.y += 0.05
			var material: ShaderMaterial = column.material_override
			var clear: float = _get_clearance(wide)
			column.visible = clear > 0.02
			material.set_shader_parameter("opacity", stand * clear)
			material.set_shader_parameter("solid", stand * clear)


## 0 when the camera is inside the column and 1 a few meters away from it, so
## that an eruption at the player's feet does not hide the fight.
func _get_clearance(wide: float) -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return 1.0
	var gap: float = (camera.global_position - global_position).slide(Vector3.UP).length() - wide
	return smoothstep(0.0, 3.5, gap)


## The teeth lean out as the mouth opens and snap shut with it.
func _place_tooth(n: int, opened: float, grown: float) -> void:
	var side: float = -1.0 if n % 2 == 0 else 1.0
	var along: float = (float(n / 2) + 0.5) / (_TEETH / 2) * 2.0 - 1.0
	var lip: float = _HALF_WIDTH * (1.0 - along * along) * opened * grown
	var size: float = (0.45 + 0.35 * fmod(n * 0.61, 1.0)) * smoothstep(0.0, 0.4, opened)
	_teeth[n].position = Vector3(along * _HALF_LENGTH * grown * 0.92, size * 0.3, side * (lip + 0.12))
	_teeth[n].rotation = Vector3(side * lerpf(-0.9, -0.15, opened), n * 1.3, 0.0)
	_teeth[n].scale = Vector3(size * 0.42, size * 1.5, size * 0.42) + Vector3.ONE * 0.001


func _add_visuals() -> void:
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2(_HALF_LENGTH * 3.4, _HALF_WIDTH * 5.0)
	_material.shader = _SHADER
	_mouth = BloodLook.make_visual(sheet, _material)
	_mouth.position.y = 0.09
	add_child(_mouth)
	var fang: CylinderMesh = CylinderMesh.new()
	fang.top_radius = 0.0
	fang.bottom_radius = 0.5
	fang.height = 1.0
	fang.radial_segments = 5
	fang.rings = 1
	var stone: ShaderMaterial = ForceLook.stone()
	for n in _TEETH:
		var tooth: MeshInstance3D = ForceLook.make_visual(fang, stone)
		add_child(tooth)
		_teeth.append(tooth)
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.omni_range = 9.0
	_light.position.y = 1.2
	add_child(_light)


func _add_column(mesh: Mesh, material: ShaderMaterial, wide: float, tall: float) -> void:
	var column: MeshInstance3D = BloodLook.make_visual(mesh, material)
	column.set_meta(&"wide", wide)
	column.set_meta(&"tall", tall)
	column.scale = Vector3.ONE * 0.01
	add_child(column)
	_columns.append(column)
