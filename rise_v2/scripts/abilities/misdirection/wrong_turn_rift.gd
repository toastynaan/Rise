class_name WrongTurnRift
extends Node3D
## The rift that hangs in front of one enemy (Wrong Turn). Whatever that enemy
## strikes with goes in: its touch, its cleave, its slam and its shots. It
## comes out in the middle of the thickest group and cannot hurt the player.
## A ring that runs along the floor, a circle on the floor and a charge do not
## go in.
##
## EnemyAttacks and HordeStrikes ask before a blow lands:
##
##   WrongTurnRift.swallows(source, foe, style)

const _GROUP: String = "wrong_turn_rifts"
const _GROUP_REACH: float = 16.0
const _SHOT_LENGTH: float = 12.0
const _SHOT_WIDTH: float = 0.9
const _TURN_SPEED: float = 9.0
const _OPEN_SPEED: float = 8.0

var foe: Foe
var left: float = 4.0
var radius: float = 2.4
## func(worth: float) -> HitInfo
var make_blow: Callable
## Counted for tests.
var swallowed_count: int = 0

var _due: Array[EnemyAttacks.Style] = []
var _way: Vector3 = Vector3.FORWARD
var _open: float = 0.0
var _mouth: MeshInstance3D
var _player: PlayerController


## True if the blow of `striker` goes into its rift. Called in the middle of
## an attack, so it only notes the blow.
static func swallows(source: Node, striker: Foe, style: EnemyAttacks.Style) -> bool:
	if striker == null:
		return false
	for node in source.get_tree().get_nodes_in_group(_GROUP):
		var rift: WrongTurnRift = node as WrongTurnRift
		if rift.left > 0.0 and rift.foe.get_key() == striker.get_key():
			rift._due.append(style)
			return true
	return false


func _ready() -> void:
	add_to_group(_GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = PlayerController.find(self)
	_mouth = VoidLook.make_mouth(true)
	VoidLook.set_value(_mouth, &"darkness", 0.5)
	add_child(_mouth)
	_way = _get_way()
	_place()


func _physics_process(delta: float) -> void:
	left -= delta
	if not foe.is_alive():
		left = minf(left, 0.0)
	var due: Array[EnemyAttacks.Style] = _due
	_due = []
	for style in due:
		_come_out(style)
	_way = _way.slerp(_get_way(), minf(_TURN_SPEED * delta, 1.0)).normalized()
	_open = move_toward(_open, 1.0 if left > 0.0 else 0.0, _OPEN_SPEED * delta)
	_place()
	if left <= 0.0 and _open <= 0.0:
		queue_free()


func _get_way() -> Vector3:
	var way: Vector3 = RiftSpots.flat(_player.global_position - foe.get_position())
	return way.normalized() if way.length_squared() > 0.01 else _way


func _place() -> void:
	var size: float = 1.35
	var gap: float = 0.95
	if foe.get_boss() != null:
		size = foe.get_boss().body_scale
		gap = foe.get_boss().radius + 0.7
	_mouth.global_transform = SoulLook.aim(foe.get_position() + _way * gap + Vector3.UP * size, _way, Vector3(size * 0.85, size * 0.95, 1.0))
	VoidLook.set_value(_mouth, &"open", _open)


func _come_out(style: EnemyAttacks.Style) -> void:
	swallowed_count += 1
	var horde: HordeSim = HordeSim.find(self)
	var place: Vector3 = RiftSpots.find_group(horde, _player.global_position, 0.0, _GROUP_REACH)
	if not place.is_finite() or not foe.is_alive():
		return
	var chest: Vector3 = Vector3.UP * 1.2
	var hit: HitInfo = make_blow.call(AegisReflections.get_worth(foe, horde))
	# It comes out on the far side of the group, toward the player.
	var way: Vector3 = RiftSpots.flat(_player.global_position - place)
	way = way.normalized() if way.length_squared() > 0.25 else _way
	VoidFx.thread(self, _mouth.global_position, place + chest, 0.06)
	VoidFx.implode(self, place, radius * 1.2)
	match style:
		EnemyAttacks.Style.SHOT:
			var from: Vector3 = place - way * _SHOT_LENGTH * 0.5
			SpaceTear.open(self, from + chest, way, 1.6, 0.2)
			Hits.strip(self, from, from + way * _SHOT_LENGTH, _SHOT_WIDTH, hit, way)
			ArrowTrail.spawn(Level.of(self), from + chest, from + way * _SHOT_LENGTH + chest)
			Sfx.play(&"arrow", -4.0)
		EnemyAttacks.Style.CLEAVE:
			SpaceTear.open(self, place - way * radius + chest, way, 2.6, 0.25)
			Hits.circle(self, place, radius * 1.5, hit)
			SlashFlash.along(Level.of(self), place + Vector3.UP, way.cross(Vector3.UP), radius * 3.0, SlashFlash.THICKNESS, Schools.School.VOID)
			Sfx.play(&"cleave", -4.0)
		EnemyAttacks.Style.SLAM:
			SpaceTear.open(self, place + Vector3.UP * 3.0, way, 2.6, 0.25)
			Hits.circle(self, place, radius * 1.8, hit)
			AegisFx.ring(self, place, radius * 1.8)
			DustClouds.puff(self, place, 1.4)
			GameEvents.camera_shake_requested.emit(0.3)
			Sfx.play(&"blast", -6.0)
		_:
			SpaceTear.open(self, place - way * 1.3 + chest, way, 1.9, 0.2)
			Hits.circle(self, place, radius, hit)
			AegisFx.stamp(self, place, way, 2.4)
			AegisFx.ring(self, place, radius)
			Sfx.play(&"impact", -5.0)
