class_name WinterSuits
extends Node3D
## The row of Winter Guard: empty suits of ice armor. Each grabs the first normal
## enemy that reaches it and freezes with it, and a moment later both shatter. A
## heavy enemy or boss that touches a suit turns Brittle, breaks it and walks on.
## A suit that nobody reaches sinks back.
##
## Made in code by winter_guard.gd: set the values below and add it to the level.

const _GAP: float = 1.1
const _TOUCH: float = 1.0
const _HEAVY_TOUCH: float = 1.3
## How far from it a held body may be, and how hard it is pulled back.
const _ARM: float = 0.75
const _PULL: float = 6.0
const _WAIT: float = 6.0
const _RISE: float = 0.22
const _BOW: float = 0.12


class Suit:
	var place: Vector3
	## Serial of the enemy it holds. -1 for none.
	var body: int = -1
	var left: float = _WAIT
	var is_gone: bool = false


var way: Vector3 = Vector3.FORWARD
var count: int = 5
var hold_time: float = 2.0
var radius: float = 1.7
var hit: HitInfo
## How many enemies it has grabbed.
var grabbed: int = 0

var _suits: Array[Suit] = []
var _age: float = 0.0
var _batch: MultiMesh
var _horde: HordeSim


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	var side: Vector3 = way.cross(Vector3.UP)
	for n in count:
		var slot: float = n - (count - 1) * 0.5
		var place: Vector3 = global_position + side * slot * _GAP - way * slot * slot * _BOW
		if not _horde.nav.is_walkable_at(place):
			continue
		var suit: Suit = Suit.new()
		suit.place = RiftSpots.on_floor(_horde, place)
		_suits.append(suit)
		IceSpikes.ring(self, suit.place, 0.45, 0.4, 0.3)
	_batch = PooledBatch.add_to(self, HollowLook.suit(), FrostLook.ice(), maxi(_suits.size(), 1), true)
	_batch.visible_instance_count = 0
	Sfx.play(&"spell", -6.0)
	Sfx.play(&"impact", -9.0)


func count_standing() -> int:
	var total: int = 0
	for suit in _suits:
		if not suit.is_gone:
			total += 1
	return total


func _physics_process(delta: float) -> void:
	_age += delta
	for suit in _suits:
		if suit.is_gone:
			continue
		suit.left -= delta
		if suit.body == -1:
			_reach_out(suit)
		else:
			_keep_hold(suit)
		if suit.left <= 0.0 or (suit.body != -1 and _horde.agents.find(suit.body) == -1):
			_finish(suit)
	if count_standing() == 0:
		queue_free()


func _reach_out(suit: Suit) -> void:
	var ice: IceRules = _horde.status.ice
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(suit.place) <= enemy.radius + 0.6:
			ice.make_boss_brittle(enemy, IceRules.MAX_FREEZE)
			_burst(suit)
			return
	for index in _horde.query_circle(suit.place, _HEAVY_TOUCH):
		if _horde.is_agent_heavy(index):
			ice.make_brittle(index, IceRules.MAX_FREEZE)
			_burst(suit)
			return
		if RiftSpots.flat_distance(_horde.agents.positions[index], suit.place) > _TOUCH or ice.is_frozen(index) or not ice.can_freeze(index):
			continue
		if ice.freeze(index, hold_time + 0.2):
			suit.body = _horde.agents.serials[index]
			suit.left = hold_time
			grabbed += 1
			FrostFx.ring(self, suit.place, 0.9)
			Sfx.play(&"grasp", -11.0)
			return


## The crowd pushes at the frozen body. The suit does not let go of it.
func _keep_hold(suit: Suit) -> void:
	var index: int = _horde.agents.find(suit.body)
	if index == -1:
		return
	var gap: Vector3 = RiftSpots.flat(suit.place - _horde.agents.positions[index])
	if gap.length() > _ARM:
		_horde.agents.knock_x[index] = gap.x * _PULL
		_horde.agents.knock_z[index] = gap.z * _PULL


## Somebody it held shatters with it. An empty one only sinks.
func _finish(suit: Suit) -> void:
	if suit.body == -1:
		suit.is_gone = true
		FrostFx.mist(self, suit.place, 0.8)
		return
	_burst(suit)


func _burst(suit: Suit) -> void:
	suit.is_gone = true
	Hits.circle(self, suit.place, radius, hit)
	for n in 2:
		IceShatter.throw(self, suit.place + Vector3.UP * (0.6 + 0.7 * n), 4, Vector3.UP * 3.0, 0.4)
	FrostFx.burst(self, suit.place, radius)
	Sfx.play(&"breach", -9.0)


func _process(_delta: float) -> void:
	var shown: int = 0
	var facing: Vector3 = way
	for suit in _suits:
		if suit.is_gone:
			continue
		var tall: float = smoothstep(0.0, _RISE, _age)
		if suit.body == -1:
			tall *= smoothstep(0.0, _RISE, suit.left)
		var turn: Vector3 = facing
		if suit.body != -1:
			var index: int = _horde.agents.find(suit.body)
			if index != -1:
				turn = RiftSpots.flat(_horde.agents.positions[index] - suit.place)
		var at: Transform3D = SoulLook.aim(suit.place - global_position, turn, Vector3(1.0, maxf(tall, 0.02), 1.0))
		_batch.set_instance_transform(shown, at)
		_batch.set_instance_color(shown, FrostLook.TINT)
		_batch.set_instance_custom_data(shown, Color(shown * 0.17, 0.25 if suit.body == -1 else 0.7, 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown
