extends TraitRule
## Ruin (Herald of Ruin, Mythic). An enemy that dies Burning, Bleeding and
## Chilled or Frozen all at once goes off, and what it held is thrown onto
## everyone near.

const _RADIUS: float = 3.4
const _DAMAGE: float = 30.0
const _FORCE: float = 12.0
const _MOST_PER_TICK: int = 3
const _BURN: Array[float] = [3.0, 4.0]

## Places that go off on the next tick.
var _due: Array[Vector3] = []


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _on_killed(death: DeathInfo) -> void:
	var is_cold: bool = death.iced or death.statuses & (Status.flag(Status.Kind.CHILLED) | Status.flag(Status.Kind.FROZEN)) != 0
	var is_burning: bool = death.statuses & Status.flag(Status.Kind.BURNING) != 0
	var is_bleeding: bool = death.statuses & Status.flag(Status.Kind.BLEEDING) != 0
	if is_cold and is_burning and is_bleeding and _due.size() < _MOST_PER_TICK * 4:
		_due.append(death.position)


func _step(_delta: float) -> void:
	for n in mini(_due.size(), _MOST_PER_TICK):
		_go_off(_due.pop_front())


func _go_off(place: Vector3) -> void:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, _FORCE, Schools.School.FIRE)
	hit.source = &"ruin"
	hit.is_secondary = true
	hit.wounds = 2
	hit.shreds = true
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN[0], _BURN[1])
	Hits.circle(self, place, _RADIUS, hit)
	for index in horde.query_circle(place, _RADIUS):
		horde.status.ice.chill(index, 2.0, 0.4)
	FireFx.burst(self, place + Vector3.UP, _RADIUS * 0.6)
	BloodFx.burst(self, place, _RADIUS)
	FrostFx.ring(self, place, _RADIUS)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"blast", -8.0)
