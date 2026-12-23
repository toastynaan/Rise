extends Ability
## Null Field (Void). A field around the player. Each pulse hurts and
## Corrupts everything inside and pushes it away.
##
## Values read from the data file: damage, cooldown (time between pulses),
## radius, force, and
##   erases     1: arrows end at the field's edge, one for each pulse
##   skip       normal enemies do not get pushed but vanish and stand this
##              many meters further back
##   inversion  every so many pulses it turns inside out and folds the crowd
##              onto its edge. 0 is off
##   far        1: a second field sits on the hole of the Devouring Abyss and
##              brings the crowd to it. See FarBreath
##   fetches    how many normal enemies each pulse moves from behind the
##              player to the space in front of them (Vanishing Blow)
##   swings     how many of those it pushes strike at the air. The blows land
##              on the target of Misdirection

const _INVERSION_REACH: float = 2.0
## The ring stands just inside the field, so that the next pulse finds it.
const _EDGE: float = 0.9
const _RING_HOLD: float = 0.6
const _RING_GAP: float = 0.42
const _RING_ROW: float = 0.5
const _MOST_FOLDED: int = 90
## Nobody Behind: meters before the player.
const _FRONT: float = 1.7

var _pulses: int = 0
var _can_erase: bool = false
var _floor: MeshInstance3D
var _far: FarBreath


func _ready() -> void:
	add_to_group(ArrowGuard.GROUP)


func _process(_delta: float) -> void:
	if _far != null:
		_far.show_field(scaled_area(value("radius", 3.0)))


func _on_upgraded() -> void:
	if is_on("far") and _far == null:
		_far = FarBreath.new()
		add_child(_far)
	if _floor == null:
		_floor = VoidLook.make_floor(0.1, 0.35)
		_floor.position.y = 0.08
		VoidLook.set_value(_floor, &"fade", 0.32)
		add_child(_floor)
	var radius: float = scaled_area(value("radius", 3.0))
	_floor.scale = Vector3(radius, 1.0, radius)


func _activate() -> bool:
	var radius: float = scaled_area(value("radius", 3.0))
	var turns: int = int(value("inversion"))
	var reach: float = radius
	if turns > 0 and _pulses % turns == turns - 1:
		reach = radius * _INVERSION_REACH
	_can_erase = is_on("erases")
	var has_breathed: bool = _breathe_far(radius)
	if not Targeting.found(Targeting.nearest_touching(self, global_position, reach)):
		return has_breathed
	_pulses += 1
	if reach > radius:
		_invert(radius, reach)
		return true
	var skips: bool = value("skip") > 0.0
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force"))
	Hits.circle(self, global_position, radius, hit)
	if skips:
		_skip(radius)
	if value("fetches") > 0.0 and player.offense.double_share <= 0.0:
		_fetch(radius)
	if value("swings") > 0.0 and player.offense.double_share <= 0.0:
		var rule: MisdirectionRule = MisdirectionRule.find(self)
		if rule != null:
			rule.swing(LightningTargets.around(self, global_position, radius), int(value("swings")))
	VoidFx.ring(self, global_position, radius)
	return true


## Far Breath: the field on the hole pulses too. A double has none.
func _breathe_far(radius: float) -> bool:
	if _far == null or player.offense.double_share > 0.0:
		return false
	return _far.pulse(make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0), radius)


## Everyone normal is gone and stands behind those who followed them.
func _skip(radius: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var rift: RiftRules = horde.status.rift
	for index in horde.query_circle(global_position, radius):
		var place: Vector3 = horde.agents.positions[index]
		var away: Vector3 = RiftSpots.flat(place - global_position).normalized()
		rift.relocate(index, place + away * value("skip") * value("skip_share", 1.0))
	rift.burden_tough(global_position, radius)


## Nobody Behind: they stand in front of the player's fists now.
func _fetch(radius: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var facing: Vector3 = player.get_facing_direction()
	var count: int = 0
	for index in horde.query_circle(global_position, radius):
		if count >= int(value("fetches")):
			return
		if RiftSpots.flat(horde.agents.positions[index] - global_position).dot(facing) >= 0.0:
			continue
		var turn: float = (count % 5 - 2) * 0.3
		var spot: Vector3 = global_position + facing.rotated(Vector3.UP, turn) * (_FRONT + floorf(count / 5.0) * 0.8)
		if horde.status.rift.relocate(index, spot):
			count += 1


func _invert(radius: float, reach: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var rift: RiftRules = horde.status.rift
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	Hits.circle(self, global_position, reach, hit)
	var count: int = 0
	for index in rift.gather(global_position, reach, _MOST_FOLDED):
		var way: Vector3 = RiftSpots.flat(horde.agents.positions[index] - global_position)
		way = way.normalized() if way.length_squared() > 0.01 else Vector3.FORWARD
		# Too many for one row stand in a second behind it.
		var row: float = floorf(count * _RING_GAP / (TAU * radius)) * _RING_ROW
		if rift.fold(index, global_position + way * (radius * _EDGE + row), _RING_HOLD):
			count += 1
	rift.burden_tough(global_position, reach)
	VoidFx.implode(self, global_position, reach)
	Sfx.play(&"well", -6.0)


## Called by ArrowGuard. Each pulse is good for one arrow.
func try_cut_arrow(from: Vector3, direction: Vector3, length: float) -> float:
	if not _can_erase:
		return -1.0
	var radius: float = scaled_area(value("radius", 3.0))
	var offset: Vector3 = RiftSpots.flat(from - global_position)
	var middle: float = -offset.dot(direction)
	var gap: float = radius * radius - (offset + direction * middle).length_squared()
	if gap <= 0.0:
		return -1.0
	var entry: float = middle - sqrt(gap)
	if entry < 0.0 or entry > length:
		return -1.0
	_can_erase = false
	VoidFx.mark(self, from + direction * entry + Vector3.DOWN)
	return entry
