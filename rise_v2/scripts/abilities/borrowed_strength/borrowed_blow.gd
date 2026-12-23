class_name BorrowedBlow
extends RefCounted
## The strength of an enemy, thrown as a blow. The player's fists, their
## images and a worn body all use it.
##
##   BorrowedBlow.read(horde, type_id)      which strength an enemy type has.
##                                          -1 stands for a boss
##   BorrowedBlow.perform(self, strength, place, way, 18.0, source)
##
## The hits are side effects, so they are never heavy blows and take no
## soul. `damage` is a finished number.

enum Strength {
	## Lunges and lands on the first enemy it meets.
	SWARM,
	## Strikes three times, in three directions.
	CHASER,
	## Slams the ground and knocks down everything near.
	ARMORED,
	## Blasts a cone.
	EXPLODING,
	## Flies far in a straight line.
	GREAT,
}

const COLORS: Array[Color] = [Color(0.62, 1.0, 0.84), Color(0.6, 0.85, 1.0), Color(0.95, 0.86, 0.62), Color(1.0, 0.62, 0.36), Color(1.0, 0.95, 0.75)]
## How much bigger than the player's own the ghost arms are.
const SIZES: Array[float] = [1.12, 1.2, 1.5, 1.35, 1.7]
const LUNGE: float = 3.0
const LUNGE_START: float = 2.2
const SLAM: float = 4.0
const CONE: float = 5.0
const FLIGHT: float = 15.0
const _FIST_REACH: float = 3.2
const _DOWN_TIME: float = 1.1
const _CONE_EDGE: float = 0.8
## Faster than this, in m/s, is a chaser.
const _CHASER_SPEED: float = 6.5
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)
## Strong enough for marked walls. See Destruction.
const _WALL_FORCE: float = 16.0


static func read(horde: HordeSim, type_id: int) -> Strength:
	if type_id < 0:
		return Strength.GREAT
	var type: EnemyType = horde.enemy_types[type_id]
	if type.death_blast_radius > 0.0:
		return Strength.EXPLODING
	if type.is_heavy:
		return Strength.ARMORED
	return Strength.CHASER if type.speed >= _CHASER_SPEED else Strength.SWARM


static func perform(node: Node, strength: Strength, place: Vector3, way: Vector3, damage: float, source: StringName) -> void:
	var hit: HitInfo = KiRules.find(node).make_hit(source, 0.0, 6.0)
	hit.damage = damage
	hit.is_secondary = true
	match strength:
		Strength.SWARM:
			_lunge(node, place, way, hit)
		Strength.CHASER:
			_strike_thrice(node, place, way, hit)
		Strength.ARMORED:
			_slam(node, place, hit)
		Strength.EXPLODING:
			_blast(node, place, way, hit)
		Strength.GREAT:
			_fly(node, place, way, hit)


static func _lunge(node: Node, place: Vector3, way: Vector3, hit: HitInfo) -> void:
	var from: Vector3 = place + way * LUNGE_START
	var to: Vector3 = from + way * LUNGE
	var first: Foe = null
	for foe in LightningTargets.along(node, from, to, 0.9, {}):
		if first == null or foe.get_position().distance_squared_to(from) < first.get_position().distance_squared_to(from):
			first = foe
	var end: Vector3 = first.get_position() if first != null else to
	KiFx.punch(node, place + _CHEST, end + _CHEST, 1.7, true)
	if first != null:
		first.strike(hit, way)
	Sfx.play(&"dash", -9.0)


static func _strike_thrice(node: Node, place: Vector3, way: Vector3, hit: HitInfo) -> void:
	hit.damage *= 0.6
	for turn: float in [-0.95, 0.0, 0.95]:
		var side: Vector3 = way.rotated(Vector3.UP, turn)
		KiFx.punch(node, place + _CHEST, place + side * _FIST_REACH + _CHEST, 1.3, true)
		Hits.strip(node, place, place + side * _FIST_REACH, 0.8, hit, side)
	Sfx.play(&"cleave", -7.0)


static func _slam(node: Node, place: Vector3, hit: HitInfo) -> void:
	hit.damage *= 0.5
	Hits.circle(node, place, SLAM, hit)
	KiFloor.knock_down_near(node, place, SLAM, _DOWN_TIME)
	KiFx.ring(node, place, SLAM)
	KiFx.ring(node, place, SLAM * 0.5)
	DustClouds.puff(node, place, 1.6)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -8.0)


static func _blast(node: Node, place: Vector3, way: Vector3, hit: HitInfo) -> void:
	hit.damage *= 0.8
	hit.force = 14.0
	for foe in LightningTargets.around(node, place, CONE):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - place)
		if offset.length() < 1.0 or offset.normalized().dot(way) >= _CONE_EDGE:
			foe.strike(hit, offset.normalized() if offset.length() > 0.1 else way)
	KiFx.burst(node, place, 2.0, way, CONE)
	BlastRing.spawn(Level.of(node), place + way * 2.5, 2.0, COLORS[Strength.EXPLODING])
	Destruction.blast(node.get_tree(), place + way * 2.5, 2.5, _WALL_FORCE)
	Sfx.play(&"blast", -6.0)


static func _fly(node: Node, place: Vector3, way: Vector3, hit: HitInfo) -> void:
	hit.force = 10.0
	var end: Vector3 = place + way * FLIGHT
	Hits.strip(node, place, end, 1.2, hit, way)
	KiFx.punch(node, place + _CHEST, end + _CHEST, 3.4, true)
	KiFx.streak(node, place + _CHEST, end + _CHEST)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"grasp", -4.0)
