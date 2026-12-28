class_name SurgeBasin
extends Node3D
## Low ground that the tide floods. While the lava stands in it, everyone in it
## burns: enemies lose a share of their health on every beat, the player is
## burnt and thrown up, as by any lava. What stands higher stays dry.
##
## Put it in the middle of a shallow bowl, with its origin at the height of the
## rim. LavaTide says when it floods.

const GROUP: String = "surge_basins"
const _BEAT: float = 0.45
const _ENEMY_SHARE: float = 0.26
const _BURN_SECONDS: float = 3.0
const _PLAYER_SHARE: float = 0.08
const _PLAYER_UP: float = 11.0
## The lava stands this far below the rim, and hides this deep before.
const _BELOW_RIM: float = 0.10
const _HIDDEN: float = 1.7
const _RISE_SECONDS: float = 0.5
const _WARN_RANGE: float = 90.0

@export var radius: float = 9.0

var is_flooded: bool = false

var _beat: float = 0.0
var _lava: MeshInstance3D
var _horde: HordeSim
var _player: PlayerController


func _ready() -> void:
	add_to_group(GROUP)
	set_physics_process(false)
	_build()
	_connect.call_deferred()


## Shows how far and how high the lava will come.
func warn(seconds: float) -> void:
	if _player == null or _player.global_position.distance_to(global_position) > _WARN_RANGE:
		return
	Telegraph.circle(Level.of(self), global_position + Vector3.DOWN * (_BELOW_RIM + 0.10), radius, seconds)


func flood() -> void:
	is_flooded = true
	_beat = 0.0
	_lava.show()
	set_physics_process(true)
	create_tween().tween_property(_lava, "position:y", -_BELOW_RIM, _RISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _player != null and _player.global_position.distance_to(global_position) < _WARN_RANGE:
		for n in 3:
			var out: Vector2 = Vector2.from_angle(TAU * n / 3.0) * radius * 0.5
			FireFx.embers(self, global_position + Vector3(out.x, 0.0, out.y))


func ebb(seconds: float) -> void:
	is_flooded = false
	set_physics_process(false)
	var tween: Tween = create_tween()
	tween.tween_property(_lava, "position:y", -_HIDDEN, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_lava.hide)


func _physics_process(delta: float) -> void:
	if _player == null or _horde == null:
		return
	_burn_player()
	_beat -= delta
	if _beat <= 0.0:
		_beat = _BEAT
		_burn_swarm()


func _burn_player() -> void:
	var gap: Vector3 = _player.global_position - global_position
	if gap.slide(Vector3.UP).length() > radius or gap.y > -_BELOW_RIM + 0.05 or _player.velocity.y > 3.0:
		return
	DustClouds.puff(self, _player.global_position + Vector3.UP * 0.5, 1.2, EmberLook.EMBER)
	_player.health.take_damage(_player.health.max_health * _PLAYER_SHARE)
	_player.launch(Vector3.UP * _PLAYER_UP)
	GameEvents.camera_shake_requested.emit(0.25)


func _burn_swarm() -> void:
	var burn: BurnRules = BurnRules.find(self)
	for index in _horde.query_circle(global_position, radius):
		if burn != null and _horde.get_agent_position(index).y < global_position.y + 0.3:
			burn.ignite(index, _BURN_SECONDS, _horde.agents.max_healths[index] * 0.04, &"lava_tide")
	Crush.line(self, global_position, global_position + Vector3.RIGHT * 0.1, radius, _ENEMY_SHARE, &"lava_tide", {}, 1.0)


func _build() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 40
	_lava = MeshInstance3D.new()
	_lava.mesh = disc
	_lava.material_override = EmberLook.make_lava()
	_lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lava.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lava.position.y = -_HIDDEN
	_lava.hide()
	add_child(_lava)


func _connect() -> void:
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)
