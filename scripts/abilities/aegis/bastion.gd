extends Ability
## Bastion (Aegis). A great shield slams down at the player's feet and leaves a
## ring of light. While the player stands in it each blow is answered against
## everyone inside. See BastionRing.
##
## Values read from the data file: damage, cooldown, radius, time, inside (the
## share of an answer that everyone in the ring takes).
##
## Switches set by tiers:
##   brands_line   enemies that step over the line are Branded
##   citadel       times as wide, and enemies inside are slower
##   marching      this share of the size, and it moves with the player
##   towers        each blow taken inside raises a tower that falls at the end
##   keep          a keep of light drops when the ring ends
##   fortress      the ring never ends and moves along. The towers fall when
##                 eight stand, and a keep drops every fourth time
##   two_rings     a second ring opens under the target of Misdirection. While
##                 the player stands in the first, both are answered
##   funeral       the ring stays while the player is a ghost (Afterlife)
##   ropes         ropes of light around it (Broken Guard). See RingRopes
##   mausoleum     Mausoleum, with Deathwatch: summons that fall inside stand
##                 at the edge as statues. See Mausoleum

const _SLAM_WORTH: float = 1.0
const _SLAM_FORCE: float = 8.0
const _TOPPLE_WORTH: float = 1.8
const _KEEP_WORTH: float = 5.0
const _KEEP_RADIUS: float = 7.0
const _KEEP_EVERY: int = 4
const _FULL_COUNT: int = 8
const _SLAM_SHIELD: float = 3.2

var _ring: BastionRing
var _second: BastionRing


func _exit_tree() -> void:
	if is_instance_valid(_ring) and is_on("fortress"):
		_ring.left = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_on("fortress") or not is_instance_valid(_ring) or get_parent() != player.loadout:
		return
	_ring.left = 1.0
	_ring.radius = _get_radius()
	if _ring.get_tower_count() >= _FULL_COUNT:
		_ring.topple()


func _activate() -> bool:
	if LightningTargets.nearest(self, player.global_position, _get_radius() + 2.0) == null and not is_on("fortress"):
		return false
	_slam()
	var stands: bool = is_instance_valid(_ring) and _ring.left > 0.0
	if not (stands and is_on("fortress")):
		_open_ring()
	if is_on("two_rings") and not is_instance_valid(_second):
		_open_second()
	return true


func _get_radius() -> float:
	var form: float = maxf(value("citadel"), value("marching"))
	return scaled_area(value("radius", 4.0) * (form if form > 0.0 else 1.0))


func _slam() -> void:
	var place: Vector3 = player.global_position
	var radius: float = _get_radius()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SLAM_WORTH, _SLAM_FORCE)
	hit.status = Status.Kind.NONE
	var one: AegisHammers.Drop = AegisHammers.of(self).drop(null, hit, radius)
	one.place = place
	one.shape = AegisLook.kite()
	one.is_plate = true
	one.size = _SLAM_SHIELD
	one.height = 5.0
	one.yaw = SoulLook.aim(Vector3.ZERO, player.get_facing_direction(), Vector3.ONE).basis.get_euler().y


func _open_ring() -> void:
	_ring = BastionRing.new()
	_ring.player = player
	_ring.radius = _get_radius()
	_ring.left = value("time", 4.0) * player.stats.get_duration_multiplier()
	_ring.follows = is_on("fortress") or value("marching") > 0.0
	_ring.brands_line = is_on("brands_line")
	_ring.slows = value("citadel") > 0.0
	# A Fusion's form may stand in the place of the towers.
	_ring.raises_towers = is_on("towers") or is_on("fortress")
	_ring.is_funeral = is_on("funeral")
	_ring.make_answer = _make_answer
	_ring.make_topple = _make_topple
	Level.of(self).add_child(_ring)
	_ring.global_position = player.global_position
	_ring.open()
	_ring.toppled.connect(_on_toppled)
	if is_on("ropes"):
		_ring.add_child(RingRopes.new())
	if is_on("mausoleum") and get_parent() == player.loadout:
		var tomb: Mausoleum = Mausoleum.new()
		tomb.ring = _ring
		tomb.make_topple = _make_topple
		Level.of(self).add_child(tomb)
	if is_on("keep") and not is_on("fortress"):
		get_tree().create_timer(maxf(_ring.left - 1.0, 0.1), false, true).timeout.connect(_call_keep)


## Two Rings. It lasts as long as the first, and answers with it.
func _open_second() -> void:
	var rule: MisdirectionRule = MisdirectionRule.find(self)
	var target: Foe = rule.get_target() if rule != null else null
	if target == null:
		return
	_second = BastionRing.new()
	_second.player = player
	_second.radius = _ring.radius
	_second.stands_for = _ring
	_second.slows = _ring.slows
	_second.brands_line = _ring.brands_line
	_second.make_answer = _make_answer
	Level.of(self).add_child(_second)
	_second.global_position = RiftSpots.on_floor(HordeSim.find(self), target.get_position())
	_second.open()
	SpaceTear.open(self, _second.global_position + Vector3.UP * 3.0, Vector3.DOWN + Vector3.FORWARD * 0.01, 3.0, 0.3)


func _on_toppled(count: int) -> void:
	if is_on("fortress") and count % _KEEP_EVERY == 0:
		_call_keep()


func _call_keep() -> void:
	if not is_inside_tree():
		return
	var keep: FallingKeep = FallingKeep.new()
	keep.player = player
	keep.radius = scaled_area(_KEEP_RADIUS)
	keep.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _KEEP_WORTH, 14.0)
	Level.of(self).add_child(keep)


func _make_answer() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, AegisRules.find(self).get_answer_damage() * value("inside", 1.0), 1.5)
	hit.is_secondary = true
	hit.status = Status.Kind.NONE
	return hit


func _make_topple() -> HitInfo:
	return make_hit(HitInfo.Kind.BLUNT, value("damage") * _TOPPLE_WORTH, 10.0)
