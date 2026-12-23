class_name BeatingHeart
extends Node3D
## The heart in the middle of a Gravity Well (Bloodgrip). At every beat the
## well pulls hard, and opens a wound in everything it holds.
##
## Made by ForceWell as its own child. The well asks get_pull() how hard to
## pull. The wounds count as a side effect, so a beat yanks nobody out of
## the well.

const _BEAT_EVERY: float = 0.55
const _MOST_WOUNDED: int = 50
## Above the bodies that float in the well.
const _HEIGHT: float = 3.7
## The pull just after a beat and just before the next, compared with that
## of a plain well.
const _STRONG: float = 1.9
const _WEAK: float = 0.35
const _SIZE: float = 1.25

## Dealt to everything inside at each beat. Opens one wound.
var hit: HitInfo
var radius: float = 3.5
var beat_count: int = 0

var _wait: float = 0.3
var _heart: Node3D
var _light: OmniLight3D


## The shape of a heart, about 1 m tall. Second Heart shows it too.
static func make_heart() -> Node3D:
	var heart: Node3D = Node3D.new()
	var material: ShaderMaterial = BloodLook.liquid(0.03, 0.0, 0.7)
	for side: float in [-1.0, 1.0]:
		var lobe: MeshInstance3D = BloodLook.make_visual(BloodLook.get_drop(), material)
		lobe.position = Vector3(side * 0.24, 0.16, 0.0)
		lobe.rotation.z = side * 0.55
		lobe.scale = Vector3(0.62, 1.0, 0.62)
		heart.add_child(lobe)
	return heart


func _ready() -> void:
	hit.wounds = 1
	hit.is_secondary = true
	_heart = make_heart()
	_heart.position = Vector3.UP * _HEIGHT
	add_child(_heart)
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.omni_range = radius * 1.8
	_light.light_energy = 0.0
	_heart.add_child(_light)


## The share of the well's pull to use in this tick.
func get_pull() -> float:
	return lerpf(_WEAK, _STRONG, _get_squeeze())


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT_EVERY
		_beat()


func _process(_delta: float) -> void:
	var squeeze: float = _get_squeeze()
	_heart.scale = Vector3.ONE * _SIZE * (0.8 + 0.5 * squeeze)
	_light.light_energy = 2.6 * squeeze
	# From the side it does not look like a heart.
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		_heart.global_rotation.y = camera.global_rotation.y


## 1 at a beat, then back to 0.
func _get_squeeze() -> float:
	if beat_count == 0:
		return 0.0
	return exp(-(_BEAT_EVERY - _wait) * 6.0)


func _beat() -> void:
	beat_count += 1
	var horde: HordeSim = HordeSim.find(self)
	var strings: int = 0
	for index in horde.query_circle(global_position, radius).slice(0, _MOST_WOUNDED):
		if strings < 6:
			strings += 1
			BloodFx.tendril(self, horde.get_agent_position(index) + Vector3.UP, _heart.global_position, 0.07)
		horde.damage_agent(index, hit, Vector3.ZERO)
		# So many white flashes at every beat would hide the well.
		horde.agents.flash_times[index] = 0.0
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= radius + enemy.radius:
			enemy.take_hit(hit, Vector3.ZERO)
	BloodFx.ring(self, global_position, radius)
	Sfx.play(&"impact", -7.0)
