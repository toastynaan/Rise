class_name KineticInfernoRule
extends TraitRule
## The rule of the Kinetic Inferno Fusion (Fire + Force). Runs while the
## player has the "kinetic_inferno" trait. See FireRules. Fire has weight:
##
##   Wells     an open well drags burning floor toward its middle and bends
##             the flight of fireballs. See FireShot.bend()
##   Throws    a body that Force throws off burning floor catches fire and
##             takes the flames along
##   Landings  whatever is thrown while Burning sets fire to where it lands,
##             alive or dead
##
## ForceThrows reports its throws through `horde.bodies.force.fire`.

const SOURCE: StringName = &"kinetic_inferno"
## Wells reach this many times their own radius for fire.
const _WELL_REACH: float = 2.2
const _DRAG_SPEED: float = 3.0
## Dragged fire circles the well as it comes in, and stops short of the
## middle, so that it does not all lie on one spot.
const _SWIRL: float = 0.7
const _REST: float = 0.9
const _BEND: float = 4.0
## Wider fires stay where they are. The body only catches fire from them.
const _LIGHT_FIRE: float = 1.9
const _MOST_RIDING: int = 12
const _CHECKS_PER_TICK: int = 14
const _DAMAGE: float = 3.0
const _BURN_POWER: float = 3.0
const _RADIUS: float = 1.15
const _SECONDS: float = 3.0
const _MOST_FIRES: int = 24
## Two landings closer than this share one fire.
const _GAP: float = 1.0
## A dead body slower than this only drops, in m/s.
const _MIN_LAUNCH: float = 6.0
const _MOST_BOOKED: int = 20

## Fires that landings have lit, since the level began.
var lit_count: int = 0

var _patches: FirePatches
## Burning floor that flies along with a body: [FirePatch, serial].
var _riding: Array[Array] = []
var _own: Array[FirePatch] = []
## Dead bodies on their way down: [place, seconds].
var _booked: Array[Array] = []
var _checks: int = 0


## ForceThrows has just thrown this enemy.
func note_throw(index: int) -> void:
	if _checks >= _CHECKS_PER_TICK:
		return
	_checks += 1
	var under: Array[FirePatch] = _patches.find_near(horde.agents.positions[index], 0.0)
	if under.is_empty():
		return
	var patch: FirePatch = under[0]
	horde.status.burn.ignite(index, _SECONDS, maxf(patch.hit.status_power, 1.0), SOURCE)
	if patch.is_carried or patch.radius > _LIGHT_FIRE or _riding.size() >= _MOST_RIDING:
		return
	for entry in _riding:
		if entry[0] == patch:
			return
	_riding.append([patch, horde.agents.serials[index]])


func _on_horde_ready() -> void:
	_patches = FirePatches.find(self)
	horde.bodies.force.fire = self
	horde.bodies.landed.connect(_on_landed)
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	if horde.bodies.force.fire == self:
		horde.bodies.force.fire = null
	horde.bodies.landed.disconnect(_on_landed)
	horde.agent_killed.disconnect(_on_killed)


func _step(delta: float) -> void:
	_checks = 0
	for node in get_tree().get_nodes_in_group(WellField.GROUP):
		_drag_fire(node as WellField, delta)
	_ride()
	for n in range(_booked.size() - 1, -1, -1):
		_booked[n][1] -= delta
		if _booked[n][1] <= 0.0:
			_light(_booked[n][0])
			_booked.remove_at(n)


func _drag_fire(well: WellField, delta: float) -> void:
	if well == null:
		return
	var reach: float = well.radius * _WELL_REACH
	for patch in _patches.all:
		if patch.is_burning():
			pull_patch(horde, patch, well.global_position, reach, _DRAG_SPEED * delta, _REST + patch.flame_seed)
	for node in get_tree().get_nodes_in_group(FireShot.GROUP):
		var shot: FireShot = node as FireShot
		if shot != null and shot.global_position.distance_to(well.global_position) <= reach:
			shot.bend(well.global_position, _BEND * delta)


## Moves one fire a step toward `center`, in a spiral. It stops `rest`
## meters from it. Returns how far away it still is, or INF if it is out of
## reach or something else carries it.
static func pull_patch(sim: HordeSim, patch: FirePatch, center: Vector3, reach: float, step: float, rest: float) -> float:
	var way: Vector3 = center - patch.position
	way.y = 0.0
	var distance: float = way.length()
	if patch.is_carried or distance > reach + patch.radius:
		return INF
	if distance <= rest:
		return distance
	way /= distance
	var next: Vector3 = patch.position + (way + way.cross(Vector3.UP) * _SWIRL * minf(distance / reach, 1.0)) * minf(step, distance)
	if sim.nav.is_walkable_at(next):
		next.y = sim.nav.height_at(next)
		patch.position = next
	return distance


## Fire that was thrown along slides below its body until that lands.
func _ride() -> void:
	for n in range(_riding.size() - 1, -1, -1):
		var patch: FirePatch = _riding[n][0]
		var index: int = horde.agents.find(_riding[n][1])
		if index == -1 or not patch.is_burning() or not horde.bodies.has(index, HordeBodies.Flag.FLYING):
			_riding.remove_at(n)
			continue
		var place: Vector3 = horde.agents.positions[index]
		if horde.nav.is_walkable_at(place):
			patch.position = Vector3(place.x, horde.nav.height_at(place), place.z)


func _on_landed(index: int, place: Vector3, _speed: float, at_wall: bool) -> void:
	if not at_wall and horde.status.burn.is_burning(index):
		_light(place)


## A body that dies on fire and flies off burns where it comes down.
func _on_killed(death: DeathInfo) -> void:
	if death.statuses & Status.flag(Status.Kind.BURNING) == 0 or death.vanishes or death.kind != HitInfo.Kind.BLUNT:
		return
	var flat: Vector3 = Vector3(death.velocity.x, 0.0, death.velocity.z)
	if flat.length() < _MIN_LAUNCH or _booked.size() >= _MOST_BOOKED:
		return
	var time: float = clampf(2.0 * death.velocity.y / GibSim.GRAVITY, 0.2, 1.5)
	_booked.append([death.position + flat * time, time])
	# Flame Nova sends embers of its own with the bodies it throws.
	if not death.thrown:
		FlyingEmbers.throw(self, death.position + Vector3.UP * 0.8, death.velocity, _make_hit(), _RADIUS, 0.28)


func _light(place: Vector3) -> void:
	var seconds: float = _SECONDS * player.stats.get_duration_multiplier()
	var near: FirePatch = _patches.find_nearest(place, _GAP)
	if near != null:
		near.time_left = maxf(near.time_left, seconds)
		near.flare_up()
		return
	_own = _own.filter(func(patch: FirePatch) -> bool: return patch.is_burning())
	if _own.size() >= _MOST_FIRES:
		return
	var patch: FirePatch = FirePatches.light(self, place, _RADIUS, seconds, _make_hit())
	if patch == null:
		return
	lit_count += 1
	patch.flare_up()
	_own.append(patch)
	FireFx.embers(self, place + Vector3.UP * 0.3)


func _make_hit() -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, 0.0, Schools.School.FIRE)
	player.offense.add_status(hit, Status.Kind.BURNING, _SECONDS, _BURN_POWER)
	hit.is_secondary = true
	hit.source = SOURCE
	return hit
