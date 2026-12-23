extends Ability
## Palm Strike (Ki). Strikes the toughest enemy in reach and leaves it
## Ruptured: when it dies, its body bursts. See RuptureRules. Every palm is a
## heavy blow.
##
## Values read from the data file: damage, cooldown, reach, targets, execute
## (a normal enemy left with this share of its health dies at once),
## status_time, status_power (damage of the burst).
##
## Switches set by tiers:
##   reel        how many enemies the struck one Ruptures as it reels back
##   echo        the palm lands again from inside a second later
##   five_steps  a normal enemy walks five more steps and drops dead. See
##               FiveSteps
##   far_palm    Arm's Length, with Vanishing Blow: the palm goes through a
##               hole and strikes the toughest enemy within so many meters
##   post        Sparring Post, with Rebound: for this many seconds a struck
##               heavy enemy or boss is the wall all balls fly at
##   sleeping_sun  seconds the palm keeps a fire inside (Dragon Fist). See
##               SealedSuns

const _STRIKE_FORCE: float = 4.0
const _REEL_SPEED: float = 11.0
const _REEL_TIME: float = 0.5
## It is driven back until this much of that time is left.
const _REEL_COAST: float = 0.25
const _BUMP_REACH: float = 1.15
const _BESIDE_REACH: float = 5.0
const _ECHO_WAIT: float = 1.0
const _ECHO_SHARE: float = 0.7
const _HEIGHT: Vector3 = Vector3(0.0, 1.25, 0.0)

var _walkers: FiveSteps
## Struck enemies that reel through the crowd: [foe, seconds, left to
## Rupture, keys it has met, way].
var _reeling: Array[Array] = []
## Palms that land again from inside: [foe, seconds, way].
var _echoes: Array[Array] = []


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_reeling.size() - 1, -1, -1):
		if not _reel(_reeling[n], delta):
			_reeling.remove_at(n)
	for n in range(_echoes.size() - 1, -1, -1):
		_echoes[n][1] -= delta
		if float(_echoes[n][1]) <= 0.0:
			_strike_inside(_echoes[n][0], _echoes[n][2])
			_echoes.remove_at(n)


func _activate() -> bool:
	var reach: float = maxf(scaled_area(value("reach", 3.6)), value("far_palm"))
	var skip: Dictionary = {}
	var first: Foe = _find_target(reach, skip)
	if first == null:
		return false
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _STRIKE_FORCE)
	hit.execute_below = value("execute", 0.0)
	KiRules.find(self).open_blow(hit, global_position, _way_to(first)).seals = value("sleeping_sun", 0.0)
	var foe: Foe = first
	for n in maxi(int(value("targets", 1.0)), 1):
		if foe == null:
			break
		skip[foe.get_key()] = true
		_strike(foe, hit)
		foe = _find_target(reach, skip)
	Sfx.play(&"cleave", -7.0)
	return true


## The toughest in reach. One that is on its last five steps is left alone
## while there is anybody else.
func _find_target(reach: float, skip: Dictionary) -> Foe:
	var all_skipped: Dictionary = skip.duplicate()
	if _walkers != null:
		all_skipped.merge(_walkers.get_walking())
	var foe: Foe = LightningTargets.toughest(self, global_position, reach, all_skipped)
	return foe if foe != null else LightningTargets.toughest(self, global_position, reach, skip)


func _strike(foe: Foe, hit: HitInfo) -> void:
	var way: Vector3 = _way_to(foe)
	var place: Vector3 = foe.get_position()
	var shoulder: Vector3 = global_position + Vector3.UP * 1.35
	if is_on("far_palm"):
		_reach_through(shoulder, place + _HEIGHT, way, foe)
	else:
		KiFx.punch(self, shoulder, place + _HEIGHT, 0.9, true)
	KiFx.palm(self, place + _HEIGHT - way * 0.35, way, 0.75)
	foe.strike(hit, way)
	if is_on("post") and ReboundRule.find(self) != null:
		ReboundRule.find(self).set_post(foe, value("post"))
	if is_on("reel"):
		_start_reel(foe, way, place, hit)
	if not foe.is_alive():
		return
	if is_on("echo"):
		_echoes.append([foe, _ECHO_WAIT, way])
	if is_on("five_steps"):
		if _walkers == null:
			_walkers = FiveSteps.new()
			_walkers.ability = self
			add_child(_walkers)
		_walkers.start(foe)


## The arm goes into one hole and comes out of another before the target.
## They are no portals: only the palm uses them.
func _reach_through(shoulder: Vector3, target: Vector3, way: Vector3, foe: Foe) -> void:
	var edge: float = foe.get_boss().radius if foe.get_boss() != null else 0.4
	var into: Vector3 = shoulder + way * 0.9
	var out: Vector3 = target - way * (edge + 1.3)
	if into.distance_to(out) < 1.0:
		KiFx.punch(self, shoulder, target, 0.9, true)
		return
	SpaceTear.open(self, into, way, 1.1, 0.16)
	SpaceTear.open(self, out, way, 1.3, 0.2)
	KiFx.punch(self, shoulder, into, 0.9, true)
	KiFx.punch(self, out, target, 1.3, true)


## A normal enemy is driven back through the crowd. A heavy one or a boss
## stands, and Ruptures the nearest instead.
func _start_reel(foe: Foe, way: Vector3, place: Vector3, hit: HitInfo) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	if index != -1 and not horde.is_agent_heavy(index):
		_reeling.append([foe, _REEL_TIME, int(value("reel")), {foe.get_key(): true}, way])
		return
	if not foe.is_alive():
		return
	var skip: Dictionary = {foe.get_key(): true}
	for n in int(value("reel")):
		var next: Foe = LightningTargets.nearest(self, place, _BESIDE_REACH, skip)
		if next == null:
			return
		skip[next.get_key()] = true
		RuptureRules.find(self).rupture_foe(next, hit.status_time, hit.status_power)
		KiFx.streak(self, place + _HEIGHT, next.get_position() + _HEIGHT)


## Returns false when it is over.
func _reel(entry: Array, delta: float) -> bool:
	var foe: Foe = entry[0]
	entry[1] -= delta
	if not foe.is_alive() or float(entry[1]) <= 0.0 or int(entry[2]) <= 0:
		return false
	if float(entry[1]) > _REEL_COAST:
		var agents: HordeAgents = HordeSim.find(self).agents
		var way: Vector3 = entry[4]
		agents.knock_x[foe.get_index()] = way.x * _REEL_SPEED
		agents.knock_z[foe.get_index()] = way.z * _REEL_SPEED
	var met: Dictionary = entry[3]
	var next: Foe = LightningTargets.nearest(self, foe.get_position(), _BUMP_REACH, met)
	if next != null:
		met[next.get_key()] = true
		entry[2] = int(entry[2]) - 1
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
		RuptureRules.find(self).rupture_foe(next, hit.status_time, hit.status_power)
		KiFx.streak(self, foe.get_position() + _HEIGHT, next.get_position() + _HEIGHT)
	return true


## The second hit goes past armor and does not Rupture again.
func _strike_inside(foe: Foe, way: Vector3) -> void:
	if not foe.is_alive():
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _ECHO_SHARE, 0.0)
	hit.status = Status.Kind.NONE
	hit.is_secondary = true
	var index: int = foe.get_index()
	if index == -1 or HordeSim.find(self).is_agent_heavy(index):
		hit.damage *= ArmorSides.OPEN_DAMAGE
	KiFx.palm(self, foe.get_position() + _HEIGHT + way * 0.4, way, 0.95)
	foe.strike(hit, way)
	Sfx.play(&"impact", -7.0)


func _way_to(foe: Foe) -> Vector3:
	var way: Vector3 = RiftSpots.flat(foe.get_position() - global_position)
	return way.normalized() if way.length_squared() > 0.0001 else player.get_facing_direction()
