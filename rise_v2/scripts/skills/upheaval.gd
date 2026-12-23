extends ManualSkill
## Upheaval, the Telekinetic's skill. Lifts every light enemy and loose
## wall chunk around the point the camera looks at. A second later they fly
## where the camera looks then. Turn the view to aim the throw.
##
## With the "torn_floor" trait the slab of floor under them comes along and
## crushes what it lands on. See TornSlab.
##
## Values read from the data file: cooldown, damage (the landing), force,
## radius, range (of the lift), throw_range, count (the most enemies
## lifted), impact (radius of the landing), slab (damage of the slab).

const _HOLD_TIME: float = 1.0
const _THROW_TIME: float = 0.7
const _LOW: float = 1.8
const _HIGH: float = 3.6
const _LIFT_SPEED: float = 6.0
const _MAX_CHUNKS: int = 8
const _CHUNK_WEIGHT: float = 4.0
const _SPREAD: float = 1.8
const _SLAB_IMPACT: float = 6.0
const _SLAB_RADIUS: float = 4.0
## Each body after the first adds this share of the landing's damage.
const _CROWD_SHARE: float = 0.15

var _hold_left: float = 0.0
var _center: Vector3 = Vector3.ZERO
## Serials of the lifted enemies, and where each was picked up.
var _bodies: Array[int] = []
var _places: Array[Vector3] = []
var _chunks: Array[WallChunk] = []
var _slab: TornSlab


func _exit_tree() -> void:
	for chunk in _chunks:
		if is_instance_valid(chunk):
			chunk.gravity_scale = 1.0
	if is_instance_valid(_slab):
		_slab.queue_free()


func _physics_process(delta: float) -> void:
	super(delta)
	if _hold_left <= 0.0:
		return
	_hold_left -= delta
	if _hold_left <= 0.0:
		_throw()
	else:
		_hold()


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or _hold_left > 0.0:
		return
	_center = SkillAim.get_ground_point(player, value("range", 18.0))
	var radius: float = value("radius", 7.0) * player.stats.get_area_multiplier()
	_bodies = horde.bodies.force.pick_light(_center, radius, int(value("count", 30.0)))
	_places.clear()
	for serial in _bodies:
		_places.append(horde.get_agent_position(horde.agents.find(serial)))
	_chunks = ChunkFlight.find_loose(self, _center, radius).slice(0, _MAX_CHUNKS)
	for chunk in _chunks:
		chunk.gravity_scale = 0.0
		chunk.lifetime += _HOLD_TIME
		chunk.linear_velocity = Vector3.UP * 3.0
	_hold_left = _HOLD_TIME
	if player.traits.has(&"torn_floor"):
		_slab = TornSlab.tear(Level.of(self), _center, _SLAB_RADIUS, _HOLD_TIME)
	var color: Color = Schools.color_of(definition.school)
	ForceFx.burst(self, _center, radius)
	ForceFx.ring(self, _center + Vector3.UP, radius * 0.6)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"well")
	start_cooldown()


## Keeps the bodies in the air, drawn a little together.
func _hold() -> void:
	var horde: HordeSim = HordeSim.find(self)
	for n in _bodies.size():
		var index: int = horde.agents.find(_bodies[n])
		if index == -1:
			continue
		var slot: Vector3 = _places[n].lerp(_center, 0.25)
		slot.y = _center.y + lerpf(_LOW, _HIGH, fmod(n * 0.37, 1.0))
		horde.bodies.carry(index, slot, _LIFT_SPEED)


func _throw() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var target: Vector3 = SkillAim.get_ground_point(player, value("throw_range", 26.0))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 14.0))
	var self_damage: float = hit.damage
	var count: int = horde.bodies.force.lob_group(_bodies, target, _SPREAD, self_damage, definition.id, _THROW_TIME)
	if count > 0:
		hit.throws = true
		hit.impact_damage = self_damage * 0.3
		hit.damage *= 1.0 + _CROWD_SHARE * (count - 1)
		player.impacts.schedule(target, _THROW_TIME, hit, value("impact", 3.5))
	SummonThrows.join(self, _center, value("radius", 7.0), target, _THROW_TIME)
	for chunk in _chunks:
		if is_instance_valid(chunk):
			var gap: Vector3 = target + Vector3.UP - chunk.global_position
			var velocity: Vector3 = gap / _THROW_TIME + Vector3.UP * 9.8 * _THROW_TIME * 0.5
			ChunkFlight.hurl(chunk, velocity, make_hit(HitInfo.Kind.BLUNT, value("damage") * _CHUNK_WEIGHT, 14.0))
	_chunks.clear()
	_bodies.clear()
	if is_instance_valid(_slab):
		var slab_hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("slab", 120.0), 20.0)
		slab_hit.throws = true
		_slab.hurl(target, _THROW_TIME, slab_hit, _SLAB_IMPACT)
		_slab = null
	ForceFx.beam(self, _center + Vector3.UP * 3.0, target, 0.3)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"grasp")
