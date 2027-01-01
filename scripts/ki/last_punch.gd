class_name LastPunch
extends Node3D
## Flurry's Mythic. Every twenty seconds the player's fists turn white. The
## next heavy blow crosses the whole room where the camera looks and breaks
## marked walls. Normal enemies in the lane die. Heavy enemies and bosses take
## ten punches' worth.
##
## Flurry makes it, asks is_ready() before a heavy blow and calls strike().

const _HALF_WIDTH: float = 1.6
const _LENGTH: float = 45.0
const _STEP: float = 1.0
const _WORTH: float = 10.0
const _WALL_FORCE: float = 24.0
const _SHOW_TIME: float = 0.45

var ability: Ability

var _left: float = 0.0
var _fists: Array[MeshInstance3D] = []
var _lane: MeshInstance3D
var _light: OmniLight3D


func is_ready() -> bool:
	return _left <= 0.0


## Strikes down the lane. Returns its way.
func strike(punch_damage: float) -> Vector3:
	_left = ability.value("last_punch", 20.0)
	var way: Vector3 = SkillAim.get_flat_direction(ability.player)
	var from: Vector3 = ability.global_position
	var to: Vector3 = _cross_room(from, way)
	var width: float = ability.scaled_area(_HALF_WIDTH)
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, punch_damage * _WORTH, 22.0)
	hit.execute_below = 1.0
	KiRules.find(self).open_blow(hit, from, way)
	Hits.strip(self, from, to, width, hit, way)
	_show_lane(from, to, width)
	GameEvents.camera_shake_requested.emit(0.7)
	HitStop.stop(0.06)
	Sfx.play(&"judgement")
	return way


## Walks down the lane and breaks what is marked, up to a wall that holds.
func _cross_room(from: Vector3, way: Vector3) -> Vector3:
	var nav: NavGrid = HordeSim.find(self).nav
	var place: Vector3 = from
	for n in int(_LENGTH / _STEP):
		var next: Vector3 = place + way * _STEP
		if not nav.is_walkable_at(next) and Destruction.blast(get_tree(), next, _HALF_WIDTH, _WALL_FORCE) == 0:
			break
		place = next
		place.y = nav.height_at(place) if nav.is_walkable_at(place) else place.y
	return place


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look: ShaderMaterial = KiLook.ghost(1.0)
	look.set_shader_parameter("deep", Color.WHITE)
	look.set_shader_parameter("pale", Color.WHITE)
	for n in 2:
		var fist: MeshInstance3D = SoulLook.show(KiLook.fist(), look)
		_fists.append(fist)
		add_child(fist)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.85, 0.93, 1.0)
	_light.omni_range = 3.5
	_light.light_energy = 0.8
	add_child(_light)
	_lane = SoulLook.show(PlaneMesh.new(), KiLook.flow())
	_lane.top_level = true
	_lane.hide()
	add_child(_lane)


func _physics_process(delta: float) -> void:
	_left -= delta


func _process(_delta: float) -> void:
	var body: Node3D = ability.player.get_node("VisualRoot")
	var is_white: bool = is_ready() and body.visible
	_light.visible = is_white
	global_transform = Transform3D(body.global_basis.orthonormalized(), ability.player.get_global_transform_interpolated().origin)
	_light.position = Vector3(0.0, 1.0, -0.4)
	for n in _fists.size():
		_fists[n].visible = is_white
		_fists[n].position = Vector3(-0.33 + n * 0.66, 0.82, -0.05)
		_fists[n].scale = Vector3.ONE * (1.15 + 0.08 * sin(Time.get_ticks_msec() * 0.012))


## The lane lies flat on the floor, so it hides nobody.
func _show_lane(from: Vector3, to: Vector3, half_width: float) -> void:
	var length: float = maxf(from.distance_to(to), 1.0)
	_lane.global_transform = SoulLook.aim((from + to) * 0.5 + Vector3.UP * 0.12, to - from, Vector3(half_width, 1.0, length * 0.5))
	var look: ShaderMaterial = _lane.material_override
	look.set_shader_parameter("body", 0.35)
	look.set_shader_parameter("crest", Vector2(1.5, 2.0))
	look.set_shader_parameter("strength", 1.0)
	_lane.show()
	var tween: Tween = create_tween()
	tween.tween_property(look, "shader_parameter/strength", 0.0, _SHOW_TIME).from(1.0)
	tween.tween_callback(_lane.hide)
