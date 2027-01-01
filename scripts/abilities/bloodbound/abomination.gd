extends Ability
## Abomination (Bloodbound: Blood + Necromancy). A giant stitched together
## from the spilled blood nearby. It grows with every kill, up to twice its
## size, and falls apart when its time is up. One at a time.
##
## It is one of the passing dead, with a type of its own that grows along
## with it. AbominationBody draws what is sewn onto it.
##
## Values read from the data file: damage, health, cooldown, life (seconds),
## growth (for each kill, as a share of its first size), range.

const _TYPE: SummonType = preload("res://resources/summons/abomination.tres")
const _MOST_GROWTH: float = 2.0
const _BLOOD_REACH: float = 9.0
const _STITCH_REACH: float = 4.0
## Blood cells it is made of at most, and what they give to its first size.
const _MOST_CELLS: int = 30
const _BLOOD_GROWTH: float = 0.25
const _SAMPLES: int = 8
const _STREAMS: int = 10
## The share of its health that comes back with each kill.
const _KILL_HEAL: float = 0.03
const _TRAIL_GAP: float = 0.35
const _PIECES: int = 9

var _army: ArmySim
var _horde: HordeSim
var _summon: Summon
var _body: AbominationBody
var _growth: float = 1.0
var _struck: bool = false
var _trail_wait: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _summon == null:
		return
	if not _army.summons.has(_summon):
		_fall_apart()
		return
	_trail_wait -= delta
	if _trail_wait <= 0.0 and _summon.is_up():
		_trail_wait = _TRAIL_GAP
		SpilledBlood.of(self).spill(_summon.position, 0.0)
	_watch_blow()


func _exit_tree() -> void:
	if _summon != null and is_instance_valid(_army):
		_army.dismiss(_summon)
	if is_instance_valid(_body):
		_body.queue_free()


func _activate() -> bool:
	if _horde == null:
		_army = ArmySim.find(self)
		_horde = HordeSim.find(self)
		if _horde != null:
			_horde.agent_killed.connect(_on_killed)
	if _summon != null or _army == null or not Targeting.found(Targeting.nearest(self, global_position, value("range", 14.0))):
		return false
	var place: Vector3 = _pick_place()
	_summon = _army.raise_passing(place, value("life", 20.0) * player.stats.get_duration_multiplier(), definition.id, ArmySim.Kind.CHAMPION)
	if _summon == null:
		return false
	# It is no unit of the army, and its type is its own, so it can grow.
	_summon.unit = -1
	_summon.type = _TYPE.duplicate() as SummonType
	_summon.wounds = 1
	_growth = 1.0 + _BLOOD_GROWTH * _drink(place) / _MOST_CELLS
	_grow(0.0)
	_summon.health = _summon.max_health
	_summon.size = _summon.type.body_scale
	_body = AbominationBody.new()
	_body.summon = _summon
	Level.of(self).add_child(_body)
	BloodFx.burst(self, place, 2.6)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"boss_roar", -6.0)
	return true


## Where the most blood lies, or a spot beside the player.
func _pick_place() -> Vector3:
	var blood: SpilledBlood = SpilledBlood.of(self)
	var places: PackedVector3Array = blood.get_places(player.global_position, _BLOOD_REACH)
	var best: Vector3 = Vector3.INF
	var most: int = 0
	for n in mini(_SAMPLES, places.size()):
		var place: Vector3 = places[randi() % places.size()]
		var count: int = blood.get_places(place, _STITCH_REACH * 0.5).size()
		if count > most and _horde.nav.is_walkable_at(place):
			most = count
			best = place
	if not best.is_finite():
		best = _army.recruiter.pick_spot()
	best.y = _horde.nav.height_at(best)
	return best


## Draws the blood around it into its body. Returns how many cells it took.
func _drink(place: Vector3) -> int:
	var blood: SpilledBlood = SpilledBlood.of(self)
	var places: PackedVector3Array = blood.get_places(place, _STITCH_REACH)
	for n in mini(_STREAMS, places.size()):
		var from: Vector3 = places[n * places.size() / mini(_STREAMS, places.size())]
		BloodFx.tendril(self, from, place + Vector3.UP * randf_range(0.8, 2.0), 0.18)
	return blood.drink(place, _STITCH_REACH, _MOST_CELLS)


func _grow(amount: float) -> void:
	_growth = minf(_growth + amount, _MOST_GROWTH)
	var type: SummonType = _summon.type
	type.body_scale = _TYPE.body_scale * _growth
	type.radius = _TYPE.radius * _growth
	type.hit_radius = scaled_area(_TYPE.hit_radius) * _growth
	type.attack_range = _TYPE.attack_range * _growth
	type.contact_damage = value("damage") * _growth
	_summon.body.radius = type.radius
	_summon.max_health = value("health", 320.0) * _growth * player.stats.get_summon_health_multiplier()


func _on_killed(death: DeathInfo) -> void:
	if _summon == null or death.source != definition.id or not _summon.is_alive():
		return
	_grow(value("growth", 0.05))
	_summon.health = minf(_summon.health + _summon.max_health * _KILL_HEAL, _summon.max_health)
	BloodFx.draw_in(self, death.position + Vector3.UP * death.body_scale, _body, 0.26)


## A splash where its fists come down.
func _watch_blow() -> void:
	var has_landed: bool = _summon.strike_age >= _summon.type.wind_up
	if has_landed and not _struck:
		var front: Vector3 = _summon.position + _summon.get_forward() * _summon.type.radius * 1.6
		BloodFx.ring(self, front, _summon.type.hit_radius)
		SpilledBlood.of(self).spill(front, 0.8)
		if front.distance_to(player.global_position) < 10.0:
			GameEvents.camera_shake_requested.emit(0.08 * _growth)
	_struck = has_landed


## Its time is up, or it was killed. All it was made of flies apart.
func _fall_apart() -> void:
	var place: Vector3 = _summon.position
	BloodFx.burst(self, place, 1.8 * _summon.size)
	BloodFx.mist(self, place + Vector3.UP * _summon.size, _summon.size)
	SpilledBlood.of(self).spill(place, 2.4)
	var gore: DeathDirector = DeathDirector.find(self)
	if gore != null:
		for n in _PIECES:
			_throw_piece(gore, place, n)
	_summon = null
	_body.queue_free()


func _throw_piece(gore: DeathDirector, place: Vector3, n: int) -> void:
	var piece: DeathInfo = DeathInfo.new()
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _PIECES + randf() * 0.4)
	piece.position = place + way * 0.4 + Vector3.UP * randf_range(0.0, 1.0) * _growth
	piece.yaw = randf() * TAU
	piece.tint = _summon.type.tint
	piece.body_scale = 1.3
	piece.velocity = way * randf_range(2.5, 5.5) + Vector3.UP * randf_range(4.0, 7.0)
	gore.show_lost_limb(piece, MannequinSpec.Part.HEAD + n % 5)
