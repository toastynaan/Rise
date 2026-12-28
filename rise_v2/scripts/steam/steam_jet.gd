class_name SteamJet
extends Node3D
## The jet of Pressure Jet. For a moment the steam rushes to the player, then
## it shoots out the way the camera looks. The front hits everyone it reaches
## once and throws the light ones along. Walls stop it.
##
## Made in code by pressure_jet.gd: set the values, then add it to the level.
## It frees itself.

const _GATHER_TIME: float = 0.3
const _SPEED: float = 42.0
const _HOLD_TIME: float = 0.5
const _STEP: float = 0.5
## It starts this far in front of the player.
const _START_GAP: float = 0.8
const _HEIGHT: float = 1.1
const _WALL_FORCE: float = 24.0
const _FREEZE_DELAY: float = 1.0
const _SHEET_GAP: float = 2.2
const _SHEET_TIME: float = 3.0
const _END_CLOUD: float = 2.8
const _WIND_LENGTH: float = 4.0

var player: PlayerController
var hit: HitInfo
var length: float = 10.0
var half_width: float = 1.3
## Where the steam comes from.
var sources: Array[Vector3] = []
var leaves_cloud: bool = false
## Given: its path freezes a second later.
var freeze_hit: HitInfo

var _age: float = 0.0
var _origin: Vector3
var _way: Vector3 = Vector3.ZERO
var _reached: float = 0.0
var _is_out: bool = false
var _hold: float = _HOLD_TIME
var _freeze_wait: float = _FREEZE_DELAY
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)
	Sfx.play(&"well", -5.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _GATHER_TIME:
		_gather()
		return
	if _way == Vector3.ZERO:
		_start()
	if not _is_out:
		_advance(delta)
	elif _hold > 0.0:
		_hold -= delta
		_cuts.strip(self, _origin, _get_tip(), half_width, hit, _way)
	elif freeze_hit != null and _freeze_wait > 0.0:
		_freeze_wait -= delta
		if _freeze_wait <= 0.0:
			_freeze_path()
		return
	else:
		queue_free()
		return
	_show(delta)


func _gather() -> void:
	var goal: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	for place in sources:
		var from: Vector3 = place + Vector3(randf_range(-1.8, 1.8), randf_range(0.3, 1.4), randf_range(-1.8, 1.8))
		var left: float = maxf(_GATHER_TIME - _age, 0.12)
		SteamPuffs.jet(self, from, (goal - from) / left * 0.85, 0.7, left)


func _start() -> void:
	_way = SkillAim.get_flat_direction(player)
	_origin = player.global_position + _way * _START_GAP
	GameEvents.camera_shake_requested.emit(0.25 + 0.06 * sources.size())
	Sfx.play(&"blast", -1.0)


func _advance(delta: float) -> void:
	var goal: float = minf(_reached + _SPEED * delta, length)
	while _reached < goal:
		var next: float = minf(_reached + _STEP, goal)
		if not _horde.nav.is_walkable_at(_origin + _way * next):
			_is_out = true
			Destruction.blast(get_tree(), _origin + _way * next, half_width + 0.6, _WALL_FORCE)
			break
		_reached = next
	_cuts.strip(self, _origin, _get_tip(), half_width, hit, _way)
	if _reached >= length:
		_is_out = true
	if _is_out:
		SteamPuffs.burst(self, _get_tip(), half_width * 1.6)
		DustClouds.puff(self, _get_tip() + Vector3.UP * 0.5, 1.4)
		if leaves_cloud:
			SteamClouds.lay(self, _get_tip(), _END_CLOUD)


## The streaks fly from the player to the tip, denser in the middle.
func _show(_delta: float) -> void:
	var side: Vector3 = _way.cross(Vector3.UP)
	var streaks: int = 3 + sources.size()
	for n in streaks:
		var across: float = randf_range(-1.0, 1.0)
		var along: float = randf() * _reached
		# A cone: narrow at the hand.
		var spread: float = half_width * lerpf(0.25, 0.9, along / maxf(length, 1.0))
		var from: Vector3 = _origin + _way * along + side * across * spread + Vector3.UP * randf_range(0.5, 0.7 + spread)
		var speed: float = _SPEED * (0.8 - 0.3 * absf(across))
		SteamPuffs.jet(self, from, _way * speed + side * across * 3.0, 0.45 + 0.35 * spread, clampf((_reached - along) / speed, 0.14, 0.32))
	_draw_wind(side)
	# Seen from behind the streaks are short. These round ones fill the cone.
	for n in 3:
		var along: float = sqrt(randf()) * _reached
		var spread: float = half_width * lerpf(0.25, 0.95, along / maxf(length, 1.0))
		SteamPuffs.add(self, _origin + _way * along + side * randf_range(-1.0, 1.0) * spread + Vector3.UP * randf_range(0.5, 1.2), _way * 14.0 + Vector3.UP * 0.8, 0.9 + spread * 0.7, 0.55, 1.0)


## One long stroke in every tick shows which way it blows.
func _draw_wind(side: Vector3) -> void:
	if _reached < _WIND_LENGTH * 0.5:
		return
	var along: float = randf_range(0.2, 0.9) * _reached
	var spread: float = half_width * lerpf(0.25, 0.9, along / maxf(length, 1.0))
	var middle: Vector3 = _origin + _way * along + side * randf_range(-1.0, 1.0) * spread + Vector3.UP * randf_range(0.5, 0.9 + spread)
	SlashStrokes.draw(self, middle, _way, _WIND_LENGTH, 0.07, 0.16, Schools.School.FROST)


## Elemental Cataclysm. What was scalding turns to ice from end to end.
func _freeze_path() -> void:
	_cuts.forget()
	_cuts.strip(self, _origin, _get_tip(), half_width, freeze_hit, _way)
	var side: Vector3 = _way.cross(Vector3.UP)
	var gone: float = _SHEET_GAP * 0.5
	while gone < _reached:
		var place: Vector3 = _origin + _way * gone
		IceSheets.lay(self, place, half_width, _SHEET_TIME, &"elemental_cataclysm", IceSheet.Look.ICE)
		for across: float in [-0.8, 0.8]:
			IceSpikes.raise(self, place + side * across * half_width, 1.1, 0.4, 0.6, side * across * 0.6)
		gone += _SHEET_GAP
	FrostFx.burst(self, _origin + _way * _reached * 0.5, 3.0)
	FrostFx.glint(self, _origin + _way * _reached * 0.5, 9.0)
	Sfx.play(&"judgement", -5.0)
	freeze_hit = null


func _get_tip() -> Vector3:
	return _origin + _way * _reached
