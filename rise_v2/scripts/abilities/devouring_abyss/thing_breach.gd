class_name ThingBreach
extends Node3D
## One breach of The Thing Below: a long black body comes up out of the hole,
## goes over the crowd in an arc and dives where the thickest group stands.
## It takes the Fading beneath it and hurts everybody else once. The hole
## moves to where it dived.
##
## The body shrinks where it would stand between the camera and the player.
##
## Made by the ability: set the values and add it to the level.

const _SEGMENTS: int = 20
const _GAP: float = 0.034
const _HEIGHT: float = 3.6
const _TIME: float = 1.15
const _DEEP: float = 2.6
const _HIT_TICKS: int = 3
const _CRASH: float = 1.4
const _TEETH: int = 12
const _BONE: Color = Color(0.86, 0.8, 0.95)

static var _ball: SphereMesh

var from: Vector3
var to: Vector3
var radius: float = 2.2
var hit: HitInfo
var crash_hit: HitInfo

var _age: float = 0.0
var _tick: int = 0
var _struck: Dictionary = {}
var _has_dived: bool = false
var _horde: HordeSim
var _body: Array[Node3D] = []
var _skin: StandardMaterial3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_skin = _make_skin()
	for n in _SEGMENTS:
		_body.append(_make_segment(n))
		add_child(_body[n])
	_place_body()
	_splash(from)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	var head: float = _age / _TIME
	if head < 1.0 and _tick % _HIT_TICKS == 0:
		_pass_over(_get_place(head))
	if head >= 1.0 and not _has_dived:
		_dive()
	if head >= 1.0 + _GAP * _SEGMENTS:
		queue_free()


func _pass_over(place: Vector3) -> void:
	var rule: AbyssRule = AbyssRule.find(self)
	for index in _horde.query_circle(place, radius):
		if rule == null or not rule.swallow(index):
			_strike(Foe.from_swarm(_horde, index), hit)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= radius + enemy.radius:
			_strike(Foe.from_boss(enemy), hit)


func _strike(foe: Foe, dealt: HitInfo) -> void:
	if _struck.has(foe.get_key()):
		return
	_struck[foe.get_key()] = true
	foe.strike(dealt, RiftSpots.flat(to - from).normalized())


func _dive() -> void:
	_has_dived = true
	_struck.clear()
	_pass_over(to)
	Hits.circle(self, to, radius * _CRASH, crash_hit)
	var hole: HungryHole = AbyssRule.get_hole(self)
	if hole != null and not hole.is_held():
		hole.jump_to(to)
	_splash(to)
	GameEvents.camera_shake_requested.emit(0.35)


func _splash(place: Vector3) -> void:
	VoidFx.ring(self, place, radius * _CRASH)
	SoulFx.ring(self, place, radius)
	Sfx.play(&"breach", -7.0)


## Where a part of it is, from 0 (it leaves the hole) to 1 (it is under).
func _get_place(share: float) -> Vector3:
	var place: Vector3 = from.lerp(to, share)
	# Out of the floor and back into it, with the top in the middle.
	place.y += (_HEIGHT + _DEEP) * sin(clampf(share, 0.0, 1.0) * PI) - _DEEP
	return place


func _process(_delta: float) -> void:
	_place_body()


func _place_body() -> void:
	var time: float = _age + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	for n in _SEGMENTS:
		var share: float = maxf(time, 0.0) / _TIME - n * _GAP
		var segment: Node3D = _body[n]
		segment.visible = share > 0.0 and share < 1.0
		if not segment.visible:
			continue
		var place: Vector3 = _get_place(share)
		var way: Vector3 = _get_place(share + 0.02) - place
		segment.global_position = place
		segment.basis = Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.FORWARD)
		var wide: float = _get_width(n) * lerpf(0.15, 1.0, ClearView.get_room(self, place, 0.7, 2.6))
		segment.scale = Vector3(wide, wide * 0.86, wide * 1.25)


## Thick behind the head, thin at the tail.
func _get_width(n: int) -> float:
	var along: float = float(n) / (_SEGMENTS - 1)
	return 0.95 * (1.0 - along * along * 0.86) * (0.9 if n == 0 else 1.0)


func _make_segment(n: int) -> Node3D:
	var segment: Node3D = Node3D.new()
	segment.add_child(SoulLook.show(_get_ball(), _skin))
	if n == 0:
		_add_teeth(segment)
	elif n % 3 == 0:
		_add_fin(segment)
	return segment


## Wet black skin that catches a violet light along its edge.
func _make_skin() -> StandardMaterial3D:
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.albedo_color = Color(0.05, 0.025, 0.09)
	skin.roughness = 0.3
	skin.rim_enabled = true
	skin.rim = 1.0
	skin.emission_enabled = true
	skin.emission = VoidLook.TINT
	skin.emission_energy_multiplier = 0.05
	return skin


func _get_ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 20
		_ball.rings = 10
	return _ball


## Two eyes and a round mouth full of pale teeth.
func _add_teeth(head: Node3D) -> void:
	var tooth: CylinderMesh = CylinderMesh.new()
	tooth.top_radius = 0.0
	tooth.bottom_radius = 0.1
	tooth.height = 0.55
	tooth.radial_segments = 5
	var bone: StandardMaterial3D = StandardMaterial3D.new()
	bone.albedo_color = _BONE
	bone.emission_enabled = true
	bone.emission = VoidLook.TINT
	bone.emission_energy_multiplier = 0.35
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.86, 0.5, 1.0)
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = SoulLook.show(_get_ball(), glow)
		eye.scale = Vector3(0.11, 0.15, 0.2)
		eye.position = Vector3(side * 0.78, 0.5, -0.42)
		head.add_child(eye)
	for n in _TEETH:
		var angle: float = TAU * n / _TEETH
		var visual: MeshInstance3D = SoulLook.show(tooth, bone)
		var out: Vector3 = Vector3(cos(angle), sin(angle), 0.0)
		visual.position = out * 0.62 + Vector3.FORWARD * 0.86
		visual.basis = Basis(Quaternion(Vector3.UP, (Vector3.FORWARD - out * 0.35).normalized()))
		head.add_child(visual)


func _add_fin(segment: Node3D) -> void:
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.9, 0.8, 0.07)
	prism.left_to_right = 1.0
	var fin: MeshInstance3D = SoulLook.show(prism, _skin)
	fin.rotation.y = PI * 0.5
	fin.position.y = 1.1
	segment.add_child(fin)
