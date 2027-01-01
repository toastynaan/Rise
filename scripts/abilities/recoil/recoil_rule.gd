class_name RecoilRule
extends AegisStep
## Recoil (Force + Aegis): each blow on the barrier leaves a dent, up to five.
## With two or more the next jump fires the player the way they run, three
## meters for each dent. A jump while standing goes straight up and comes down
## harder. RecoilFlight moves the player and makes the crater.
##
##   var rule: RecoilRule = RecoilRule.of(self)    null without the Fusion
##   rule.flight                   see RecoilFlight
##   rule.get_dents()
##   rule.use_dents()              takes all of them and says how many
##   rule.relaunch(way)            as far as the last time, and needs no dents
##
## One launch every three seconds. A barrier that breaks loses its dents, and
## none form while Broken. Nothing here protects the player or fills anything.
##
## Traits handled here:
##   battering_body    the flight breaks marked walls and takes up to eight
##                     light enemies along, who land in the crater
##   immovable_object  with all five dents the crowd cannot push the player,
##                     and each blow throws back everyone on that side

const SOURCE: StringName = &"recoil"
const MOST_DENTS: int = 5
const LEAST_DENTS: int = 2
const METERS_PER_DENT: float = 3.0
const _PAUSE: float = 3.0
const _BACKLASH_REACH: float = 5.0
const _BACKLASH_MOST: int = 16
const _BACKLASH_FORCE: float = 12.0
const _BACKLASH_CONE: float = 0.3

static var _current: RecoilRule

var flight: RecoilFlight

var _dents: PackedVector3Array = PackedVector3Array()
var _wait: float = 0.0
var _marks: DentMarks
var _jump: PlayerJump


static func of(_source: Node) -> RecoilRule:
	return _current if is_instance_valid(_current) and _current.flight != null else null


func _on_horde_ready() -> void:
	super()
	_current = self
	flight = RecoilFlight.new()
	flight.player = player
	flight.aegis = aegis
	add_child(flight)
	_marks = DentMarks.new()
	_marks.player = player
	add_child(_marks)
	_jump = player.get_node("Jump")
	_jump.jumped.connect(_on_jumped)


func _end() -> void:
	(player.get_node("CrowdPush") as PlayerCrowdPush).ignored_by.erase(&"immovable_object")


func get_dents() -> int:
	return _dents.size()


func use_dents() -> int:
	var count: int = _dents.size()
	_dents.clear()
	return count


func relaunch(way: Vector3) -> void:
	flight.fire(way, flight.last_reach, flight.last_dents)


func _on_struck(blow: AegisBlow) -> void:
	if blow.landing != AegisBlow.Landing.BARRIER or not barrier.is_up():
		return
	if _dents.size() >= MOST_DENTS:
		if player.traits.has(&"immovable_object"):
			_throw_back(blow.way)
		return
	_dents.append(blow.way)
	if _dents.size() == MOST_DENTS:
		AegisFx.ring(self, player.global_position, 1.8)


func _on_broke(_broken: BarrierBreak) -> void:
	_dents.clear()


## PlayerJump tells in the middle of the player's own step, so the flight
## starts in this very tick.
func _on_jumped() -> void:
	if _dents.size() < LEAST_DENTS or _wait > 0.0 or flight.is_flying():
		return
	_wait = _PAUSE
	var run: Vector3 = RiftSpots.flat(player.get_move_direction())
	var way: Vector3 = run.normalized() if run.length() > 0.1 else Vector3.ZERO
	var count: int = use_dents()
	flight.fire(way, count * METERS_PER_DENT, count)


func _step(delta: float) -> void:
	_wait -= delta
	_marks.show_dents(_dents, _wait <= 0.0)
	var ignored: Dictionary = (player.get_node("CrowdPush") as PlayerCrowdPush).ignored_by
	if _dents.size() >= MOST_DENTS and player.traits.has(&"immovable_object"):
		ignored[&"immovable_object"] = true
	else:
		ignored.erase(&"immovable_object")


func _throw_back(way: Vector3) -> void:
	var hit: HitInfo = flight.make_hit(aegis.get_answer_damage() * 0.5, _BACKLASH_FORCE)
	hit.is_secondary = true
	hit.throws = true
	var count: int = 0
	for foe in LightningTargets.around(self, player.global_position, _BACKLASH_REACH):
		var out: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position).normalized()
		if out.dot(way) > _BACKLASH_CONE and count < _BACKLASH_MOST:
			count += 1
			foe.strike(hit, out)
	AegisFx.stamp(self, player.global_position + way * 1.2, way, 2.6)
	ForceFx.ring(self, player.global_position + way * 2.0 + Vector3.UP, 2.2)
	Sfx.play(&"impact", -8.0)
