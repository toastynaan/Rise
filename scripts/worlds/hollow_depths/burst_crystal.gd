class_name BurstCrystal
extends StaticBody3D
## A bunch of violet crystals as tall as two men. A strong enough hit charges
## it, and a moment later it bursts: it tears apart who stands around it, and
## its blast sets off the next crystal, a hanging stone or a scaffold. So a
## field of them goes up one after the other.
##
## It never hurts the player. One who stands close is thrown up into the air,
## which is a way to reach high ground. After a while it grows back.
##
## Its origin is its foot. Made by the pieces with BurstCrystal.stand().

## What it takes to set one off. Any fast slide does.
const FORCE: float = 7.0
const _FUSE: float = 0.34
const _REACH: float = 6.5
const _SHARE: float = 1.0
const _PUSH: float = 13.0
## Strong enough for another crystal, too weak for old stone.
const _BLAST_FORCE: float = 13.0
const _THROW_REACH: float = 3.6
const _THROW_UP: float = 16.0
const _GROWS_BACK: float = 40.0
const _GROW_SECONDS: float = 2.5
const _WORTH_SAYING: int = 12

## Its size. 1 is about 3.6 m high.
var size: float = 1.0

var _is_whole: bool = true
var _visual: MeshInstance3D
var _collider: CollisionShape3D

## Enemies killed by one chain, for the message at its end.
static var _chain: int = 0
static var _chain_ends: int = 0


static func stand(world: WorldFloor, at: Vector2, yaw: float, wanted_size: float = 1.0) -> BurstCrystal:
	var crystal: BurstCrystal = BurstCrystal.new()
	crystal.size = wanted_size
	return world.put(world.add(crystal, "BurstCrystal"), at, yaw) as BurstCrystal


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.85 * size
	# Over 3 m, so that the swarm walks around it.
	shape.height = 3.8
	_collider = CollisionShape3D.new()
	_collider.shape = shape
	_collider.position.y = 1.7
	add_child(_collider)
	_visual = MeshInstance3D.new()
	_visual.mesh = CaveShapes.get_crystals(posmod(get_index(), 3), 7, 3.6)
	_visual.material_override = DepthsLook.get_burst_crystal()
	_visual.scale = Vector3.ONE * size
	add_child(_visual)


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if not _is_whole or force < FORCE or (_get_middle() - origin).length() > radius + 1.4 * size:
		return false
	_is_whole = false
	_charge()
	return true


func _charge() -> void:
	Telegraph.circle(Level.of(self), global_position, _REACH, _FUSE, DepthsLook.VIOLET)
	Sfx.play(&"spell")
	var tween: Tween = create_tween()
	tween.tween_method(_set_charge, 0.0, 1.0, _FUSE)
	tween.parallel().tween_property(_visual, "scale", Vector3(1.12, 0.92, 1.12) * size, _FUSE)
	tween.tween_callback(_burst)


func _burst() -> void:
	_visual.hide()
	_set_charge(0.0)
	_collider.disabled = true
	_tell_swarm()
	var here: Vector3 = global_position
	_note_chain(Crush.line(self, here, here + Vector3.FORWARD * 0.1, _REACH, _SHARE, &"burst_crystal", {}, _PUSH))
	RockPieces.throw(self, _get_middle(), 1.5 * size, 7, Vector3.ZERO, DepthsLook.get_burst_crystal())
	BlastRing.spawn(Level.of(self), here, _REACH, DepthsLook.VIOLET)
	DustClouds.puff(self, _get_middle(), 2.4, DepthsLook.VIOLET.lerp(Color.WHITE, 0.4))
	GameEvents.camera_shake_requested.emit(0.28)
	Sfx.play(&"blast")
	_throw_player()
	Destruction.blast(get_tree(), here + Vector3.UP, _REACH, _BLAST_FORCE)
	get_tree().create_timer(_GROWS_BACK, false).timeout.connect(_grow_back)


func _throw_player() -> void:
	var player: PlayerController = PlayerController.find(self)
	if player == null:
		return
	var gap: Vector3 = player.global_position - global_position
	if gap.slide(Vector3.UP).length() < _THROW_REACH and absf(gap.y) < 3.0:
		player.launch(Vector3.UP * _THROW_UP + gap.slide(Vector3.UP).normalized() * 3.0)


func _grow_back() -> void:
	# Never into the player.
	var player: PlayerController = PlayerController.find(self)
	if player != null and player.global_position.distance_to(global_position) < 5.0:
		get_tree().create_timer(3.0, false).timeout.connect(_grow_back)
		return
	_visual.scale = Vector3.ONE * 0.05
	_visual.show()
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE * size, _GROW_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_is_whole = true
		_collider.disabled = false
		_tell_swarm())


func _set_charge(share: float) -> void:
	_visual.set_instance_shader_parameter("charge", share)


func _tell_swarm() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.nav.queue_resample(AABB(global_position - Vector3(1.5, 0.0, 1.5), Vector3(3.0, 3.0, 3.0)))


## Crystals that burst within a second of one another are one chain.
func _note_chain(count: int) -> void:
	var now: int = Time.get_ticks_msec()
	if now > _chain_ends:
		_chain = 0
	var before: int = _chain
	_chain += count
	_chain_ends = now + 1000
	if before < _WORTH_SAYING and _chain >= _WORTH_SAYING:
		GameEvents.announced.emit("The crystals tore a crowd apart")


func _get_middle() -> Vector3:
	return global_position + Vector3.UP * 1.3 * size
