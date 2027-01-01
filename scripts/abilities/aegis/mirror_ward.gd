extends Ability
## Mirror Ward (Aegis). A tall mirror appears on the player's side nearest the
## crowd and stays with them. It catches blows from that side. Each time the
## attacker's reflection steps out and charges back through the crowd. See
## AegisReflections.
##
## Values read from the data file: damage, cooldown, time, charges (blows it
## catches), reach.
##
## Switches set by tiers:
##   as_itself   shots, cleaves and slams come back as what they were
##   twins       a second mirror stands behind the player
##   dark        one mirror, and its reflections are this much larger and throw
##   stays       an unused mirror stays for so many seconds. Running through it
##               sends the player's own reflection ahead
##   hall        this many mirrors open around the thickest group
##   dead        the reflection is the attacker's own soul. It does not come
##               back, and a normal attacker is left Fading (Afterlife)
##   steel       Polished Steel, with Shatterguard: the mirror is the flat of a
##               huge sword, and reflections cut an arm off. See PolishedSteel
##   likeness    Hollow Ice: up to so many reflections stay standing and charge
##               once more. See FrozenLikeness

const _SEEK: float = 12.0
const _AHEAD: float = 1.35
const _CATCH_CONE: float = 0.25
const _FORCE: float = 7.0
const _OWN_WORTH: float = 3.0
const _HALL_RADIUS: float = 4.2
const _HALL_TIME: float = 3.5
const _SHOT_REACH: float = 20.0
const _CLEAVE_REACH: float = 4.5
const _SLAM_RADIUS: float = 5.0
## Just under the line at which it fades.
const _FADING: float = 0.95

var _mirrors: Array[WardMirror] = []
var _hall: Array[WardMirror] = []
## Blows caught since the last tick, to send back.
var _due: Array[AegisBlow] = []
var _likeness: FrozenLikeness


func _ready() -> void:
	if get_parent() == player.loadout:
		player.barrier.catchers.append(_catch)


func _exit_tree() -> void:
	player.barrier.catchers.erase(_catch)


func _activate() -> bool:
	var side: Vector3 = _find_side()
	if side == Vector3.ZERO:
		return false
	_open(side)
	if is_on("twins"):
		_open(-side)
	if is_on("hall"):
		_open_hall()
	Sfx.play(&"spell", -11.0)
	return true


## The way to the middle of whoever is near. The nearer ones count for more.
func _find_side() -> Vector3:
	var here: Vector3 = player.global_position
	var sum: Vector3 = Vector3.ZERO
	var foes: Array[Foe] = LightningTargets.around(self, here, _SEEK)
	for foe in foes:
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		sum += offset / maxf(offset.length_squared(), 0.5)
	if foes.is_empty():
		return Vector3.ZERO
	return sum.normalized() if sum.length() > 0.05 else player.get_facing_direction()


func _open(side: Vector3) -> WardMirror:
	var mirror: WardMirror = WardMirror.new()
	mirror.setup(value("dark") > 0.0, 1.0)
	_shape(mirror)
	mirror.side = side
	mirror.left = value("time", 3.0) * player.stats.get_duration_multiplier()
	mirror.charges = int(value("charges", 3.0))
	add_child(mirror)
	_mirrors.append(mirror)
	return mirror


func _shape(mirror: WardMirror) -> void:
	if is_on("steel"):
		PolishedSteel.shape(mirror)


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_mirrors.size() - 1, -1, -1):
		var mirror: WardMirror = _mirrors[n]
		mirror.left -= delta
		if not mirror.is_standing:
			mirror.put_at(player.global_position + mirror.side * _AHEAD)
			if mirror.left <= 0.0 and value("stays") > 0.0 and not mirror.has_been_used:
				mirror.is_standing = true
				mirror.left = value("stays")
		elif RiftSpots.flat_distance(mirror.global_position, player.global_position) < 0.9 and player.get_horizontal_speed() > 2.0:
			_send_own(mirror)
		if mirror.is_over():
			_mirrors.remove_at(n)
	for mirror in _hall:
		if is_instance_valid(mirror):
			mirror.left -= delta
	if not _due.is_empty() and _likeness != null:
		_likeness.charge()
	for blow in _due:
		_reflect(blow)
	_due.clear()


func _catch(blow: AegisBlow) -> bool:
	for mirror in _mirrors:
		if mirror.is_standing or mirror.is_over() or mirror.side.dot(blow.way) < _CATCH_CONE:
			continue
		mirror.charges -= 1
		mirror.has_been_used = true
		mirror.flash()
		blow.catcher = definition.id
		_due.append(blow)
		return true
	return false


func _reflect(blow: AegisBlow) -> void:
	var worth: float = AegisReflections.get_worth(blow.striker, HordeSim.find(self))
	var from: Vector3 = player.global_position + blow.way * _AHEAD
	Sfx.play(&"grasp", -10.0)
	if is_on("dead"):
		_send_soul(from, blow, worth)
	elif is_on("as_itself") and blow.style == EnemyAttacks.Style.CLEAVE:
		_cleave(from, blow.way, worth)
	elif is_on("as_itself") and blow.style == EnemyAttacks.Style.SLAM:
		Hits.circle(self, from, _get_size() * _SLAM_RADIUS, _make_blow(worth))
		AegisFx.ring(self, from, _get_size() * _SLAM_RADIUS)
		AegisFx.ring(self, from, _get_size() * _SLAM_RADIUS * 0.6)
	else:
		_send(from, blow.way, worth, is_on("as_itself") and blow.style == EnemyAttacks.Style.SHOT)


func _cleave(from: Vector3, way: Vector3, worth: float) -> void:
	var hit: HitInfo = _make_blow(worth)
	var reach: float = _CLEAVE_REACH * _get_size()
	for foe in LightningTargets.around(self, from, reach):
		var out: Vector3 = RiftSpots.flat(foe.get_position() - from).normalized()
		if out.dot(way) > 0.0:
			foe.strike(hit, out)
	SlashFlash.along(Level.of(self), from + way * reach * 0.6 + Vector3.UP, way.cross(Vector3.UP), reach * 1.4, SlashFlash.THICKNESS, Schools.School.AEGIS)
	AegisFx.stamp(self, from + way * 1.5, way, 2.4)


## Dead Reflection. The soul runs off through the crowd, and its owner stands
## there with next to nothing left.
func _send_soul(from: Vector3, blow: AegisBlow, worth: float) -> void:
	var one: AegisReflections.Copy = _send(from, blow.way, worth, false)
	if one != null:
		one.passes = 0
		var look: ShaderMaterial = one.visual.material_override
		look.set_shader_parameter("deep", SoulLook.DEEP)
		look.set_shader_parameter("pale", Color(0.86, 1.0, 0.94))
	var foe: Foe = blow.striker
	if foe == null or not foe.is_alive():
		return
	if one != null:
		one.struck[foe.get_key()] = true
	var horde: HordeSim = HordeSim.find(self)
	var marks: MarkRules = horde.status.marks
	marks.mark_foe(foe)
	SoulFx.tear(self, foe.get_position(), atan2(-blow.way.x, -blow.way.z), foe.get_body())
	var index: int = foe.get_index()
	if index == -1 or horde.is_agent_heavy(index):
		return
	var line: float = horde.agents.max_healths[index] * marks.get_line(index) * _FADING
	if horde.agents.healths[index] > line:
		player.damage_log.record(definition.id, horde.agents.healths[index] - line)
		horde.agents.healths[index] = line


## Null if eight are on their way already.
func _send(from: Vector3, way: Vector3, worth: float, is_shot: bool) -> AegisReflections.Copy:
	var all: AegisReflections = AegisReflections.of(self)
	var one: AegisReflections.Copy = all.send(from, _aim(all, from, way), _make_blow(worth), is_shot)
	if one == null:
		return null
	if is_on("steel") and not is_shot:
		PolishedSteel.arm(one)
	if is_on("likeness"):
		_get_likeness().keep(one)
	one.size = _get_size() * (1.0 + 0.12 * worth)
	one.reach = _SHOT_REACH if is_shot else value("reach", 8.0)
	if not all.hall.is_empty():
		one.reach = maxf(one.reach, 16.0)
	return one


func _get_likeness() -> FrozenLikeness:
	if _likeness == null:
		_likeness = FrozenLikeness.new()
		_likeness.most = int(value("likeness"))
		add_child(_likeness)
	return _likeness


## While a Hall is open a reflection runs for its nearest mirror.
func _aim(all: AegisReflections, from: Vector3, way: Vector3) -> Vector3:
	var best: Vector3 = way
	var nearest: float = 16.0
	for mirror in all.hall:
		var offset: Vector3 = RiftSpots.flat(mirror[0] - from)
		if offset.length() < nearest and offset.length() > 0.5:
			nearest = offset.length()
			best = offset.normalized()
	return best


func _send_own(mirror: WardMirror) -> void:
	mirror.left = 0.0
	mirror.flash()
	_send(player.global_position, RiftSpots.flat(player.velocity).normalized(), _OWN_WORTH, false)
	Sfx.play(&"dash", -5.0)


func _get_size() -> float:
	return maxf(value("dark"), 1.0) * player.stats.get_area_multiplier()


func _make_blow(worth: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * worth, _FORCE)
	if value("dark") > 0.0:
		hit.throws = true
		hit.force = 11.0
	return hit


func _open_hall() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var middle: Vector3 = RiftSpots.find_group(horde, player.global_position, 0.0, 14.0)
	if not middle.is_finite():
		return
	var all: AegisReflections = AegisReflections.of(self)
	all.hall.clear()
	for mirror in _hall:
		if is_instance_valid(mirror):
			mirror.left = 0.0
	_hall.clear()
	var count: int = int(value("hall"))
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n + 0.5) / count)
		var mirror: WardMirror = WardMirror.new()
		mirror.setup(value("dark") > 0.0, 1.15)
		_shape(mirror)
		mirror.side = way
		mirror.left = _HALL_TIME
		add_child(mirror)
		mirror.put_at(RiftSpots.on_floor(horde, middle + way * _HALL_RADIUS))
		_hall.append(mirror)
		all.hall.append([mirror.global_position, Engine.get_physics_frames() + int(_HALL_TIME * Engine.physics_ticks_per_second)])
