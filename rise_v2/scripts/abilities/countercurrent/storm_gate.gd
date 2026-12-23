class_name StormGate
extends Node3D
## The two shields of Thunder Gate. Once the player has run between them the gate
## is awake: lightning crosses it, and each enemy that comes through is struck
## and goes numb. Bosses are only Shocked.
##
## Made in code by thunder_gate.gd: set the values below and add it to the level
## at the middle of the gate.

const _FALL: float = 0.18
const _HEIGHT: float = 9.0
const _SIZE: float = 2.3
const _FADE: float = 0.3
const _LINE: float = 0.75
const _LAND_RADIUS: float = 1.5
const _BOLT_GAP: float = 0.09

var player: PlayerController
var way: Vector3 = Vector3.FORWARD
var width: float = 4.0
var time_left: float = 5.0
var most: int = 30
var hit: HitInfo
var is_awake: bool = false
## Everybody it has struck.
var struck: Dictionary = {}

var _age: float = 0.0
var _has_landed: bool = false
var _last_side: float = 0.0
var _bolt_wait: float = 0.0
var _shields: Array[MeshInstance3D] = []
var _posts: Array[Vector3] = []
var _horde: HordeSim


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	var side: Vector3 = way.cross(Vector3.UP)
	for turn: float in [-0.5, 0.5]:
		_posts.append(RiftSpots.on_floor(_horde, global_position + side * width * turn))
		var plate: MeshInstance3D = SoulLook.show(AegisLook.tower(), AegisLook.light())
		add_child(plate)
		_shields.append(plate)
	_last_side = (player.global_position - global_position).dot(way)
	_place_shields()


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	if not _has_landed:
		if _age >= _FALL:
			_land()
		return
	if not is_awake:
		_watch_player()
	else:
		_strike_line(delta)


func _land() -> void:
	_has_landed = true
	for post in _posts:
		Hits.circle(self, post, _LAND_RADIUS, hit)
		AegisFx.ring(self, post, _LAND_RADIUS)
		DustClouds.puff(self, post, 0.8)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact", -3.0)


## True in the tick in which the player crosses the line between the shields.
func _watch_player() -> void:
	var offset: Vector3 = player.global_position - global_position
	var side: float = offset.dot(way)
	var has_crossed: bool = signf(side) != signf(_last_side) and absf(side - _last_side) < 3.0
	_last_side = side
	if has_crossed and absf(offset.dot(way.cross(Vector3.UP))) < width * 0.5:
		is_awake = true
		LightningFx.burst(self, global_position, width * 0.6)
		LightningFx.flash(self, global_position + Vector3.UP, 8.0)
		Sfx.play(&"blast", -6.0)


func _strike_line(delta: float) -> void:
	_bolt_wait -= delta
	if _bolt_wait <= 0.0:
		_bolt_wait = _BOLT_GAP
		LightningBolts.draw(self, _posts[0] + Vector3.UP * randf_range(0.3, 2.4), _posts[1] + Vector3.UP * randf_range(0.3, 2.4), 0.22, 0.2, 0.5, LightningBolts.COLD)
	if struck.size() >= most:
		return
	for foe in LightningTargets.along(self, _posts[0], _posts[1], _LINE, struck):
		var place: Vector3 = foe.get_position()
		foe.strike(hit, Vector3.ZERO)
		if foe.is_alive() and foe.get_index() != -1:
			_horde.status.shock.make_numb(foe.get_index())
		LightningFx.sparks(self, place + Vector3.UP)
		if struck.size() >= most:
			return


func _process(_delta: float) -> void:
	_place_shields()


func _place_shields() -> void:
	var fall: float = clampf(_age / _FALL, 0.0, 1.0)
	var fade: float = clampf(time_left / _FADE, 0.0, 1.0)
	for n in _shields.size():
		var place: Vector3 = _posts[n] + Vector3.UP * (_SIZE * 0.5 + _HEIGHT * (1.0 - fall * fall))
		_shields[n].global_transform = SoulLook.aim(place, way, Vector3.ONE * _SIZE)
		AegisLook.clear_view(_shields[n], _SIZE)
		if fade < 1.0:
			_shields[n].set_instance_shader_parameter(&"strength", fade)
