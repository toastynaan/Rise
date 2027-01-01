extends ManualSkill
## One-Inch Punch, the class skill of the Stormfist (Galvanic Fist). The
## player touches the nearest enemy. A moment later the force runs from body
## to body in a straight line where the camera looks. The last one takes the
## blow, a heavy blow, harder for each body before it.
##
## Values read from the data file: cooldown, damage, range (length of the
## line), reach (of the touch), gain (share added for each body), most (bodies
## that count), wait (seconds before anything happens), force.
##
## Trait handled here: passed_along_the_line. Everyone it runs through throws
## a punch to the side, left and right by turns.

const _HALF_WIDTH: float = 1.0
## The force does not cross a wider gap between two bodies.
const _MOST_GAP: float = 4.5
const _BOSS_SHARE: float = 0.05
const _PASS_SHARE: float = 0.12
const _SIDE_SHARE: float = 0.35
const _CHEST: Vector3 = Vector3(0.0, 1.15, 0.0)

var _touched: Foe
var _wait: float = 0.0
## The bodies the last punch ran through, and what the last one took. For tests.
var passed_count: int = 0
var last_damage: float = 0.0


func _on_pressed() -> void:
	if _touched != null:
		return
	_touched = LightningTargets.nearest(self, player.global_position, value("reach", 3.5))
	if _touched == null:
		return
	start_cooldown()
	_wait = value("wait", 0.28)
	KiFx.palm(self, _touched.get_position() + _CHEST, _way_to(_touched), 0.5)
	if _touched.get_index() != -1:
		HordeSim.find(self).bodies.hold(_touched.get_index(), _wait + 0.1, 0.0)
	Sfx.play(&"impact", -16.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _touched == null:
		return
	_wait -= delta
	if _wait <= 0.0:
		_release()
		_touched = null


func _release() -> void:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var line: Array[Foe] = _find_line(way)
	if line.is_empty():
		return
	var last: Foe = line.pop_back()
	var shock: ShockRules = ShockRules.find(self)
	var count: float = 0.0
	for foe in line:
		count += 2.0 if shock.is_foe_shocked(foe) else 1.0
	passed_count = line.size()
	_pass_through(line, way)
	_strike_last(last, way, 1.0 + value("gain", 0.35) * minf(count, value("most", 10.0)))


## Everybody on the line, the nearest first, up to the first wide gap.
func _find_line(way: Vector3) -> Array[Foe]:
	var from: Vector3 = _touched.get_position()
	var along: Array[Foe] = LightningTargets.along(self, from, from + way * value("range", 20.0), _HALF_WIDTH, {})
	along.sort_custom(func(one: Foe, two: Foe) -> bool:
		return (one.get_position() - from).dot(way) < (two.get_position() - from).dot(way))
	var line: Array[Foe] = []
	var reached: float = 0.0
	for foe in along:
		var at: float = (foe.get_position() - from).dot(way)
		if at - reached > _MOST_GAP:
			break
		reached = at
		line.append(foe)
	return line


func _pass_through(line: Array[Foe], way: Vector3) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _PASS_SHARE, 0.5)
	hit.is_secondary = true
	var rule: GalvanicFistRule = GalvanicFistRule.find(self)
	var passes_along: bool = rule != null and player.traits.has(&"passed_along_the_line")
	var side: Vector3 = way.cross(Vector3.UP)
	var before: Vector3 = player.global_position
	for foe in line:
		KiFx.streak(self, before + _CHEST, foe.get_position() + _CHEST)
		before = foe.get_position()
		foe.strike(hit, way)
		if foe.get_index() != -1:
			HordeSim.find(self).status.shock.jolt(foe.get_index())
		if passes_along:
			side = -side
			rule.punches.throw(foe, side, hit.damage / _PASS_SHARE * _SIDE_SHARE, definition.id)


func _strike_last(foe: Foe, way: Vector3, strength: float) -> void:
	var place: Vector3 = foe.get_position()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 26.0))
	hit.throws = true
	hit.impact_damage = hit.damage * 0.3
	if foe.get_boss() != null:
		hit.damage = minf(hit.damage, foe.get_boss().health.max_health * _BOSS_SHARE)
	last_damage = hit.damage
	var ki: KiRules = KiRules.find(self)
	ki.open_blow(hit, player.global_position, way)
	KiFx.streak(self, player.global_position + _CHEST, place + _CHEST)
	KiFx.palm(self, place + _CHEST - way * 0.3, way, 1.3)
	KiFx.ring(self, place, 2.2)
	LightningFx.sparks(self, place + _CHEST)
	DustClouds.puff(self, place, 1.4)
	foe.strike(hit, way)
	HitStop.stop(0.05)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast", -4.0)


func _way_to(foe: Foe) -> Vector3:
	var way: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position)
	return way.normalized() if way.length_squared() > 0.001 else player.get_facing_direction()
