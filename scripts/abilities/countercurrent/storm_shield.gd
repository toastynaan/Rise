class_name StormShield
extends Node3D
## The shield the player raises with Take the Bolt. It hangs above them and is
## struck by lightning. With `seconds` above the first moment it goes on: each
## blow the player takes, and each numb enemy they run through, calls one more
## bolt into it, which strikes and numbs everyone near (The Shield of Storms).
##
##   var shield: StormShield = StormShield.raise(player, 0.7)
##   shield.hit = hit        only for the longer one

const _HEIGHT: float = 2.75
const _SKY: float = 17.0
const _GAP: float = 0.8
const _RADIUS: float = 5.0
const _FADE: float = 0.25

var hit: HitInfo
var time_left: float = 0.7
var bolts: int = 0

var _player: PlayerController
var _wait: float = 0.0
var _is_called: bool = false
var _flash: float = 1.0
var _plate: MeshInstance3D


static func raise(player: PlayerController, seconds: float) -> StormShield:
	var shield: StormShield = StormShield.new()
	shield._player = player
	shield.time_left = seconds
	Level.of(player).add_child(shield)
	return shield


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plate = SoulLook.show(AegisLook.kite(), AegisLook.light())
	add_child(_plate)
	_player.barrier.struck.connect(_on_struck)
	var rule: CountercurrentRule = CountercurrentRule.find(self)
	if rule != null:
		rule.ran_through.connect(_on_ran_through)
	_follow()
	_draw_bolt()
	_wait = _GAP


func _physics_process(delta: float) -> void:
	time_left -= delta
	_wait -= delta
	if time_left <= 0.0 or not is_instance_valid(_player):
		queue_free()
		return
	if _is_called and _wait <= 0.0 and hit != null:
		_is_called = false
		_wait = _GAP
		_strike()


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, 3.0 * delta)
	_follow()


func _on_struck(_blow: AegisBlow) -> void:
	_is_called = true


func _on_ran_through(_foe: Foe) -> void:
	_is_called = true


func _strike() -> void:
	bolts += 1
	_draw_bolt()
	var here: Vector3 = _player.global_position
	Hits.circle(self, here, _RADIUS, hit)
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(here, _RADIUS):
		horde.status.shock.make_numb(index)
	LightningFx.burst(self, here, _RADIUS)


func _draw_bolt() -> void:
	_flash = 1.0
	var top: Vector3 = global_position + Vector3(randf_range(-2.0, 2.0), _SKY, randf_range(-2.0, 2.0))
	LightningBolts.draw(self, top, _plate.global_position, 0.75, 0.3, 0.8)
	LightningFx.flash(self, _player.global_position, 10.0, 0.7)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"bolt", -3.0)


## Flat above the head, its face to the sky.
func _follow() -> void:
	global_position = _player.global_position
	var fade: float = clampf(time_left / _FADE, 0.0, 1.0)
	var turn: Basis = Basis(Vector3.RIGHT, PI * 0.5)
	_plate.global_transform = Transform3D(turn * Basis.from_scale(Vector3.ONE * (1.5 + 0.25 * _flash)), global_position + Vector3.UP * _HEIGHT)
	AegisLook.clear_view(_plate, 1.0)
	if fade < 1.0:
		_plate.set_instance_shader_parameter(&"strength", fade)
