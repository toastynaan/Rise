class_name SpiritDance
extends Node3D
## All the spirits of Spirit Spiral, in one batch. Each winds outward round
## the place it was called from, may wind back in to the player, may dive at
## the toughest enemy near, and is gone. They go through walls.
##
##   SpiritDance.of(self).add(spirit)

const _GROUP: String = "spirit_dance"
const _MOST: int = 40
const _TRAIL: int = 6
const _TICK: int = 7
const _HEIGHT: float = 1.1
const _BACK_SHARE: float = 0.6
const _DIVE_REACH: float = 13.0
const _DIVE_SPEED: float = 20.0
const _DIVE_TIME: float = 1.5
const _SOURCE: StringName = &"spirit_spiral"

enum Phase { OUT, BACK, DIVE }


class Spirit:
	var center: Vector3
	var angle: float
	var life: float
	var turns: float
	var reach: float
	var size: float
	var returns: bool
	## Called by a Twinsoul's double: it winds back to where it began.
	var stays: bool
	var most: int
	## It ends as a small white wolf. See SnowPack.
	var pack: bool
	## Scythe Dance: it swings one, drawn in a second batch.
	var has_scythe: bool
	var hit: HitInfo
	var dive_hit: HitInfo
	var phase: Phase = Phase.OUT
	var age: float = 0.0
	var foe: Foe
	var place: Vector3
	var before: Vector3
	var past: PackedVector3Array = PackedVector3Array()


var _all: Array[Spirit] = []
## Who joins in the next tick: [place, the spirit they follow].
var _joining: Array[Array] = []
var _batch: MultiMesh
var _scythes: MultiMesh
var _horde: HordeSim
var _player: PlayerController


static func of(source: Node) -> SpiritDance:
	var dance: SpiritDance = source.get_tree().get_first_node_in_group(_GROUP) as SpiritDance
	if dance == null:
		dance = SpiritDance.new()
		Level.of(source).add_child(dance)
	return dance


func add(spirit: Spirit) -> void:
	if _all.size() >= _MOST:
		return
	spirit.place = spirit.center + Vector3.UP * _HEIGHT
	spirit.before = spirit.place
	_all.append(spirit)


func count() -> int:
	return _all.size()


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)
	if _horde != null:
		_horde.agent_killed.connect(_on_killed)
	_batch = PooledBatch.add_to(self, SoulLook.wisp(), SoulLook.wisp_material(), _MOST * _TRAIL, false)
	_scythes = PooledBatch.add_to(self, GhostSteel.scythe(), GhostSteel.material(), _MOST, false)


func _on_killed(death: DeathInfo) -> void:
	if death.source != _SOURCE or _all.is_empty():
		return
	var leader: Spirit = _all.back()
	if _all.size() + _joining.size() < leader.most:
		_joining.append([death.position, leader])


func _physics_process(delta: float) -> void:
	for entry in _joining:
		_join(entry[0], entry[1])
	_joining.clear()
	for n in range(_all.size() - 1, -1, -1):
		var spirit: Spirit = _all[n]
		spirit.age += delta
		spirit.before = spirit.place
		if not _move(spirit, delta):
			_all.remove_at(n)
			if spirit.pack:
				SnowPack.of(_player).join(spirit.place)
			continue
		if (Engine.get_physics_frames() + n) % _TICK == 0 and spirit.phase != Phase.DIVE:
			Hits.circle(self, spirit.place, spirit.size, spirit.hit)
		if Engine.get_physics_frames() % 2 == 0:
			spirit.past.insert(0, spirit.place)
			if spirit.past.size() >= _TRAIL:
				spirit.past.resize(_TRAIL - 1)


## One of the dead takes its place in the spiral, as far out as it fell.
func _join(place: Vector3, leader: Spirit) -> void:
	var offset: Vector3 = RiftSpots.flat(place - leader.center)
	var share: float = clampf(offset.length() / leader.reach, 0.1, 0.9)
	var spirit: Spirit = Spirit.new()
	for key: String in ["center", "life", "turns", "reach", "size", "returns", "stays", "most", "pack", "has_scythe", "hit", "dive_hit"]:
		spirit.set(key, leader.get(key))
	spirit.age = share * leader.life
	spirit.angle = atan2(offset.z, offset.x) - share * leader.turns * TAU
	add(spirit)
	spirit.place = place + Vector3.UP * _HEIGHT
	spirit.before = spirit.place
	SoulFx.tear(self, place, 0.0)


## False when it is done.
func _move(spirit: Spirit, delta: float) -> bool:
	match spirit.phase:
		Phase.OUT:
			var share: float = minf(spirit.age / spirit.life, 1.0)
			_put(spirit, spirit.center, spirit.angle + share * spirit.turns * TAU, spirit.reach * share)
			if share >= 1.0:
				_go_on(spirit, Phase.BACK if spirit.returns else Phase.DIVE)
		Phase.BACK:
			var share: float = minf(spirit.age / (spirit.life * _BACK_SHARE), 1.0)
			if not spirit.stays:
				spirit.center = spirit.center.lerp(_player.global_position, minf(6.0 * delta, 1.0))
			_put(spirit, spirit.center, spirit.angle + (spirit.turns + share * spirit.turns * _BACK_SHARE) * TAU, spirit.reach * (1.0 - share))
			if share >= 1.0:
				_go_on(spirit, Phase.DIVE)
		Phase.DIVE:
			return _dive(spirit, delta)
	return true


func _go_on(spirit: Spirit, phase: Phase) -> void:
	spirit.phase = phase
	spirit.age = 0.0


func _put(spirit: Spirit, center: Vector3, angle: float, radius: float) -> void:
	spirit.place = center + Vector3(cos(angle) * radius, _HEIGHT + 0.2 * sin(spirit.age * 5.0 + spirit.angle), sin(angle) * radius)


func _dive(spirit: Spirit, delta: float) -> bool:
	if spirit.dive_hit == null or spirit.age > _DIVE_TIME:
		return false
	if spirit.foe == null or not spirit.foe.is_alive():
		spirit.foe = LightningTargets.toughest(self, spirit.center, _DIVE_REACH)
		if spirit.foe == null:
			return false
	var goal: Vector3 = spirit.foe.get_position() + Vector3.UP
	# It rises first and comes down on them.
	goal.y += maxf(1.5 - spirit.age * 5.0, 0.0)
	spirit.place = spirit.place.move_toward(goal, _DIVE_SPEED * delta)
	if RiftSpots.flat_distance(spirit.place, goal) > 0.5:
		return true
	Hits.circle(self, goal, spirit.size * 1.2, spirit.dive_hit)
	SoulFx.ring(self, spirit.foe.get_position(), spirit.size * 1.5)
	return false


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	var armed: int = 0
	for spirit in _all:
		var place: Vector3 = spirit.before.lerp(spirit.place, fraction)
		if spirit.has_scythe:
			_show_scythe(armed, spirit, place)
			armed += 1
		var way: Vector3 = spirit.place - spirit.before
		var own: float = fmod(absf(spirit.angle), 1.0)
		var size: float = 0.95 + spirit.size * 0.35
		# A body of light, then ever smaller ones behind it.
		for n in spirit.past.size() + 1:
			var share: float = 1.0 - float(n) / _TRAIL
			var at: Vector3 = place if n == 0 else spirit.past[n - 1]
			_batch.set_instance_transform(shown, SoulLook.aim(at, way, Vector3.ONE * size * share))
			_batch.set_instance_color(shown, SoulLook.TINT)
			_batch.set_instance_custom_data(shown, Color(own, 1.0 if n == 0 else share * 0.35, 0.0, 0.0))
			shown += 1
	_batch.visible_instance_count = shown
	_scythes.visible_instance_count = armed


## It whirls flat around the spirit, blade first.
func _show_scythe(slot: int, spirit: Spirit, place: Vector3) -> void:
	var turn: Basis = Basis(Vector3.UP, spirit.angle + (spirit.age + spirit.life * spirit.phase) * 11.0) * Basis(Vector3.BACK, 0.25)
	_scythes.set_instance_transform(slot, Transform3D(turn.scaled(Vector3.ONE * (0.95 + spirit.size * 0.35)), place))
	_scythes.set_instance_color(slot, SoulLook.TINT)
	_scythes.set_instance_custom_data(slot, Color(1.0, 0.0, 0.0, 0.0))
