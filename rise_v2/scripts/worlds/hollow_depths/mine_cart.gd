class_name MineCart
extends StaticBody3D
## A cart full of violet ore. Hit it, or slide into it, and it runs down its
## rails, over everyone in the way, off the end of the track, over the edge of
## the terrace, and bursts where it stops. After a while the next one comes out
## of the shaft.
##
## It never hurts the player.
##
##   MineCart.stand(world, track)     places in the world, from the top down

const FORCE: float = 6.0
const _START: float = 11.0
const _FASTEST: float = 26.0
const _DOWNHILL: float = 34.0
const _DRAG: float = 1.0
## On bare ground it loses this much more, in m/s every second.
const _ROUGH: float = 4.5
const _SLOWEST: float = 4.0
const _GRAVITY: float = 28.0
const _SLIDE_SPEED: float = 6.0
const _TOUCH: float = 2.6
const _HALF_WIDTH: float = 2.7
const _BURST: float = 6.5
const _SHARE: float = 1.2
const _NEXT_AFTER: float = 22.0
const _TALL: float = 1.8

var track: PackedVector3Array = PackedVector3Array()

var _is_rolling: bool = false
var _speed: float = 0.0
var _rise: float = 0.0
var _part: int = 0
var _way: Vector3 = Vector3.FORWARD
var _seen: Dictionary = {}
var _visual: Node3D
var _box: BoxShape3D
var _collider: CollisionShape3D
var _player: PlayerController
var _horde: HordeSim


static func stand(world: WorldFloor, places: PackedVector3Array) -> MineCart:
	var cart: MineCart = MineCart.new()
	cart.track = places
	return world.add(cart, "MineCart") as MineCart


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	_visual = Node3D.new()
	add_child(_visual)
	for part: Array in [[MineShapes.get_cart(), DepthsLook.get_wood()], [MineShapes.get_ore(), DepthsLook.get_burst_crystal()]]:
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.material_override = part[1]
		_visual.add_child(mesh)
	_box = BoxShape3D.new()
	# Tall until the swarm has read its map, or it would try to climb the cart.
	_box.size = Vector3(1.9, 3.6, 2.5)
	_collider = CollisionShape3D.new()
	_collider.shape = _box
	_collider.position.y = 1.8
	add_child(_collider)
	_go_to_start()
	_connect.call_deferred()


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)
	if _horde != null:
		_horde.nav.changed.connect(func() -> void:
			_box.size.y = _TALL
			_collider.position.y = _TALL * 0.5, CONNECT_ONE_SHOT)


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if _is_rolling or not visible or force < FORCE or global_position.distance_to(origin) > radius + 1.4:
		return false
	_start(_START)
	return true


func _physics_process(delta: float) -> void:
	if _player == null or _horde == null or not visible:
		return
	if not _is_rolling:
		var gap: Vector3 = global_position - _player.global_position
		if gap.length() < _TOUCH and _player.slide.is_sliding and _player.get_horizontal_speed() > _SLIDE_SPEED:
			_start(maxf(_player.get_horizontal_speed() * 1.3, _START))
		return
	var from: Vector3 = global_position
	_move(delta)
	_look(from, delta)
	Crush.line(self, from, global_position, _HALF_WIDTH, _SHARE, &"mine_cart", _seen, 12.0)
	if Engine.get_physics_frames() % 3 == 0:
		Destruction.blast(get_tree(), global_position + _way * 1.4 + Vector3.UP, 1.4, 12.0)


func _start(speed: float) -> void:
	_is_rolling = true
	_collider.disabled = true
	_speed = speed
	_seen = {}
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"impact")


## Along the rails first, then straight on over the ground.
func _move(delta: float) -> void:
	var next: Vector3 = global_position
	if _part < track.size() - 1:
		var goal: Vector3 = track[_part + 1]
		_way = (goal - next).slide(Vector3.UP).normalized()
		_speed = minf(_speed + (_get_drop() * _DOWNHILL - _DRAG) * delta, _FASTEST)
		next = next.move_toward(goal, _speed * delta)
		if next.distance_to(goal) < 0.05:
			_part += 1
		global_position = next
		return
	next += _way * _speed * delta
	var floor_height: float = _horde.nav.ground.get_height(next)
	_rise -= _GRAVITY * delta
	next.y += _rise * delta
	if next.y <= floor_height:
		if _rise < -9.0:
			GameEvents.camera_shake_requested.emit(0.3)
			DustClouds.puff(self, next, 2.0, Color(0.46, 0.52, 0.58))
		_rise = 0.0
		next.y = floor_height
		_speed -= _ROUGH * delta
	global_position = next
	var cell_is_shut: bool = not _horde.nav.is_walkable_at(next) and not _horde.nav.is_water_at(next)
	if _speed < _SLOWEST or cell_is_shut or (_horde.nav.is_water_at(next) and next.y < 0.0):
		_burst()


func _get_drop() -> float:
	var step: Vector3 = track[_part + 1] - track[_part]
	return -step.y / maxf(step.length(), 0.1)


func _look(from: Vector3, delta: float) -> void:
	var step: Vector3 = global_position - from
	if step.length() > 0.01:
		var turn: Basis = Basis.looking_at(step.normalized(), Vector3.UP)
		_visual.global_basis = _visual.global_basis.slerp(turn, 1.0 - exp(-14.0 * delta)).orthonormalized()
	_visual.position.y = 0.03 * sin(Time.get_ticks_msec() * 0.06)


func _burst() -> void:
	_is_rolling = false
	hide()
	var here: Vector3 = global_position
	Crush.line(self, here, here + _way * 0.1, _BURST, _SHARE, &"mine_cart", _seen, 13.0)
	RockPieces.throw(self, here + Vector3.UP, 1.4, 6, _way * _speed * 0.5, DepthsLook.get_wood())
	RockPieces.throw(self, here + Vector3.UP, 1.1, 5, _way * _speed * 0.5, DepthsLook.get_burst_crystal())
	DustClouds.puff(self, here + Vector3.UP, 2.6, DepthsLook.VIOLET.lerp(Color.WHITE, 0.4))
	BlastRing.spawn(Level.of(self), here, _BURST, DepthsLook.VIOLET)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast")
	Destruction.blast(get_tree(), here + Vector3.UP, _BURST * 0.8, 13.0)
	if _seen.size() >= 10:
		GameEvents.announced.emit("The cart crushed %d" % _seen.size())
	get_tree().create_timer(_NEXT_AFTER, false).timeout.connect(_come_back)


func _come_back() -> void:
	_go_to_start()
	show()
	_visual.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_collider.disabled = false


func _go_to_start() -> void:
	_part = 0
	_speed = 0.0
	_rise = 0.0
	global_position = track[0]
	reset_physics_interpolation()
	_way = (track[1] - track[0]).slide(Vector3.UP).normalized()
	_visual.basis = Basis.looking_at((track[1] - track[0]).normalized(), Vector3.UP)
