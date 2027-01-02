extends LightningMove
## Lightning Strike: a bolt from the sky hits the nearest enemy. It stands still,
## jerks and burns.
##
##   lightning_strike.tres    its numbers, upgrades and forms
##   The bolt and its flash are LightningFx.strike(), which storms use too.
##
## Values read from the data file, besides those in LightningMove: cooldown,
## range, strikes, burst (radius that a strike reaches around its target. 0 is the
## target alone), live (Live Floor: seconds that the floor stays live), twice
## (Strikes Twice: seconds until the second bolt), storm (Thunderstorm: every so
## many strikes a storm comes, the first one at once), storm_time (its seconds),
## walks (Walking Bolt: every so many bolts one stays lit and walks).
##
## With a Fusion: swords (Swordfall, see StandingSwords), tree (Frozen Bolt, see
## IceTrees), wakes (Waking Storm: the storm opens over graves), below (Storm
## Below: strength of the bolts that come up under the second group), answers
## (Call and Answer: the storm waits for heavy blows, see StormAnswer).
##
## A standing Thunder Spear draws every strike. See LightningRods. A Living Mast
## draws the first. See LivingMast.

const _LIVE_SIZE: float = 1.2
const _BRANCH_SHARE: float = 0.7
const _WALK_TIME: float = 3.0
## Without a burst a strike takes the one who stands this close to where it lands.
const _TARGET_REACH: float = 1.0
const _STORM_RADIUS: float = 5.0
const _STORM_BEAT: float = 0.4
const _STORM_BURST: float = 1.2
const _STORM_SHARE: float = 0.7
const _GROUP_RADIUS: float = 4.0

var _bolts: int = 0
var _activations: int = 0
var _walker: WalkingBolt
var _storm: StormCloud


func _activate() -> bool:
	var reach: float = value("range", 12.0)
	var rod: Vector3 = LightningRods.next(self, global_position)
	var first: Vector3 = rod
	var mast: Summon = null if Targeting.found(rod) else LivingMast.find(self, global_position, reach)
	if not Targeting.found(rod):
		var through: Foe = Portals.strike_through(self)
		first = through.get_position() if through != null else Targeting.nearest(self, global_position, reach)
	if not Targeting.found(first):
		return false
	var hit: HitInfo = _make_bolt()
	if mast != null:
		first = mast.position
		LivingMast.strike(self, mast, hit)
	_strike(first, hit)
	var foes: Array[Foe] = LightningTargets.around(self, global_position, reach)
	for n in int(value("strikes", 1.0)) - 1:
		if Targeting.found(rod):
			_strike(LightningRods.next(self, global_position), hit)
		elif not foes.is_empty():
			_strike((foes.pick_random() as Foe).get_position(), hit)
	if value("storm") > 0.0:
		if _activations % int(value("storm")) == 0 and not is_instance_valid(_storm):
			_call_storm(first, reach)
		_activations += 1
	Sfx.play(&"bolt", -4.0)
	return true


func _strike(at: Vector3, hit: HitInfo) -> void:
	var radius: float = scaled_area(value("burst"))
	if value("tree") > 0.0:
		at = _use_tree(at)
	if radius > 0.0:
		Hits.circle(self, at, maxf(radius, _TARGET_REACH), hit)
	else:
		var foe: Foe = LightningTargets.nearest(self, at, _TARGET_REACH)
		if foe != null:
			foe.strike(hit, Vector3.ZERO)
	LightningFx.strike(self, at, radius)
	if is_on("swords"):
		StandingSwords.of(self).drop(at, _make_bolt(), value("swords") * player.stats.get_duration_multiplier())
	if value("live") > 0.0:
		FloorCharges.of(self).lay(at, maxf(radius, 1.0) * _LIVE_SIZE, value("live") * player.stats.get_duration_multiplier(), hit.status_time, hit.status_power)
	if value("twice") > 0.0:
		ThunderLater.book(self, at, value("twice"), maxf(radius, _TARGET_REACH), hit)
	_bolts += 1
	if value("walks") > 0.0 and _bolts >= int(value("walks")) and not is_instance_valid(_walker):
		_bolts = 0
		_send_walker(at, maxf(radius, _TARGET_REACH))


func _make_bolt() -> HitInfo:
	var hit: HitInfo = make_strike()
	if is_on("swords"):
		hit.kind = HitInfo.Kind.CUT
	return hit


func _send_walker(at: Vector3, radius: float) -> void:
	_walker = WalkingBolt.new()
	_walker.time_left = _WALK_TIME * player.stats.get_duration_multiplier()
	_walker.radius = radius
	_walker.hit = make_strike()
	Level.of(self).add_child(_walker)
	_walker.global_position = at


## Thunderstorm. It opens over the thickest group, or over the most graves.
func _call_storm(at: Vector3, reach: float) -> void:
	var place: Vector3 = LightningRods.next(self, global_position)
	if not Targeting.found(place) and is_on("wakes"):
		place = _find_graves(reach + 2.0, scaled_area(_STORM_RADIUS))
	if not Targeting.found(place):
		place = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	_storm = StormCloud.new()
	_storm.radius = scaled_area(_STORM_RADIUS)
	_storm.duration = value("storm_time", 3.0) * player.stats.get_duration_multiplier()
	_storm.interval = _STORM_BEAT
	_storm.burst_radius = scaled_area(_STORM_BURST)
	_storm.hit = make_strike(_STORM_SHARE)
	_storm.wakes = is_on("wakes")
	if value("below") > 0.0:
		_storm.below = StormBelow.new()
		_storm.below.share = value("below")
		_storm.below.radius = _storm.radius
	if is_on("answers") and player.offense.double_share <= 0.0:
		_storm.answer = StormAnswer.new()
	Level.of(self).add_child(_storm)
	_storm.global_position = place if Targeting.found(place) else at


## The open grave with the most others around it.
func _find_graves(reach: float, radius: float) -> Vector3:
	var graves: Graves = Graves.find(self)
	var best: Vector3 = Targeting.NONE
	var most: int = 0
	if graves == null:
		return best
	for grave in graves.find_near(global_position, reach):
		var near: int = graves.find_near(grave.position, radius).size()
		if near > most:
			most = near
			best = grave.position
	return best


## Frozen Bolt. A standing tree draws the bolt and breaks. Otherwise the bolt
## becomes a tree. Returns where it lands.
func _use_tree(at: Vector3) -> Vector3:
	var tree: Vector3 = IceTrees.take(self, global_position, value("range", 12.0) + 2.0)
	if not Targeting.found(tree):
		IceTrees.grow(self, at, value("tree") * player.stats.get_duration_multiplier())
		return at
	IceTrees.branch_out(self, tree, make_strike(_BRANCH_SHARE))
	return tree
