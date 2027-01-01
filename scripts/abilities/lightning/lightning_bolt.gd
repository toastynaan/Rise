extends Ability
## Lightning Bolt (Lightning). A bolt from the sky strikes the nearest
## enemy at once. Further strikes land on random enemies in range.
##
## Values read from the data file: damage, cooldown, strikes, burst (the
## radius of one strike), range, and
##   live     seconds that the floor stays live where a bolt lands
##   twice    seconds until a second bolt hits the same spot
##   tree     seconds that a bolt stands as a tree of ice (Absolute Storm).
##            See IceTrees
##   walks    every so many bolts, one stays lit and walks
##   swords   Swordfall, with Storm Edge: each bolt is a sword that cuts,
##            then stands in the floor for this many seconds. See
##            StandingSwords
##
## A standing Thunder Spear draws every strike. See LightningRods. A Living
## Mast draws the first. See LivingMast.

const _FORCE: float = 3.0
const _LIVE_SIZE: float = 1.35
const _BRANCH_SHARE: float = 0.7
const _WALK_TIME: float = 3.0

var _bolts: int = 0
var _walker: WalkingBolt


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
	Sfx.play(&"bolt", -4.0)
	return true


func _strike(at: Vector3, hit: HitInfo) -> void:
	var radius: float = scaled_area(value("burst", 1.0))
	if value("tree") > 0.0:
		at = _use_tree(at)
	Hits.circle(self, at, radius, hit)
	LightningFx.strike(self, at, radius)
	if is_on("swords"):
		StandingSwords.of(self).drop(at, _make_bolt(), value("swords") * player.stats.get_duration_multiplier())
	if value("live") > 0.0:
		FloorCharges.of(self).lay(at, radius * _LIVE_SIZE, value("live") * player.stats.get_duration_multiplier(), hit.status_time, hit.status_power)
	if value("twice") > 0.0:
		ThunderLater.book(self, at, value("twice"), radius, hit)
	_bolts += 1
	if value("walks") > 0.0 and _bolts >= int(value("walks")) and not is_instance_valid(_walker):
		_bolts = 0
		_walker = WalkingBolt.new()
		_walker.time_left = _WALK_TIME * player.stats.get_duration_multiplier()
		_walker.radius = radius
		_walker.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
		Level.of(self).add_child(_walker)
		_walker.global_position = at


func _make_bolt() -> HitInfo:
	var kind: HitInfo.Kind = HitInfo.Kind.BLUNT
	if is_on("swords"):
		kind = HitInfo.Kind.CUT
	return make_hit(kind, value("damage"), _FORCE)


## Frozen Bolt. A standing tree draws the bolt and breaks. Otherwise the bolt
## becomes a tree. Returns where it lands.
func _use_tree(at: Vector3) -> Vector3:
	var tree: Vector3 = IceTrees.take(self, global_position, value("range", 12.0) + 2.0)
	if not Targeting.found(tree):
		IceTrees.grow(self, at, value("tree") * player.stats.get_duration_multiplier())
		return at
	IceTrees.branch_out(self, tree, make_hit(HitInfo.Kind.BLUNT, value("damage") * _BRANCH_SHARE, _FORCE))
	return tree
