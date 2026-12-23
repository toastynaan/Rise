extends ManualSkill
## Meteor, the Pyromancer's skill. Calls a meteor down on the point the
## camera looks at. After a short fall it launches and burns everything
## under it, breaks walls and leaves the ground on fire. See FallingMeteor.
##
## With the "meteor_shower" trait five come down, one after the other.
##
## Values read from the data file: cooldown, damage, radius, range, force,
## delay (seconds the meteor takes to fall), fire (damage of each tick of
## the burning ground), fire_time, status_time, status_power (burn damage
## a second).

const _HIT_STOP: float = 0.06
const _SHOWER: int = 5
const _SHOWER_GAP: float = 0.17
const _SHOWER_SPREAD: float = 4.5
## Size and damage of the four that follow the first.
const _SMALL_SIZE: float = 0.65
const _SMALL_DAMAGE: float = 0.55

## Meteors still to be called: [place, seconds from now, is the first].
var _waiting: Array[Array] = []
var _stop_left: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _stop_left > 0.0:
		_stop_left -= delta
		if _stop_left <= 0.0:
			HitStop.stop(_HIT_STOP)
	for n in range(_waiting.size() - 1, -1, -1):
		_waiting[n][1] -= delta
		if _waiting[n][1] <= 0.0:
			_call_down(_waiting[n][0], _waiting[n][2])
			_waiting.remove_at(n)


func _on_pressed() -> void:
	var target: Vector3 = SkillAim.get_ground_point(player, value("range", 22.0))
	_call_down(target, true)
	_stop_left = value("delay", 0.7)
	if player.traits.has(&"meteor_shower"):
		var turn: float = randf() * TAU
		for n in _SHOWER - 1:
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / (_SHOWER - 1))
			_waiting.append([_find_floor(target + way * _SHOWER_SPREAD, target), _SHOWER_GAP * (n + 1), false])
	Sfx.play(&"spell")
	start_cooldown()


func _call_down(place: Vector3, is_first: bool) -> void:
	var size: float = 1.0 if is_first else _SMALL_SIZE
	var strength: float = 1.0 if is_first else _SMALL_DAMAGE
	var meteor: FallingMeteor = FallingMeteor.new()
	meteor.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 16.0))
	meteor.hit.throws = true
	meteor.hit.impact_damage = meteor.hit.damage * 0.2
	meteor.radius = value("radius", 5.0) * player.stats.get_area_multiplier() * size
	meteor.fire_hit = make_hit(HitInfo.Kind.BLUNT, value("fire") * strength, 0.0)
	meteor.fire_time = value("fire_time", 4.0) * player.stats.get_duration_multiplier()
	meteor.weight = size
	meteor.fall(self, place, value("delay", 0.7), SkillAim.get_flat_direction(player))


## `place` on the floor, or `fallback` if there is none.
func _find_floor(place: Vector3, fallback: Vector3) -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.nav.is_walkable_at(place):
		return fallback
	place.y = horde.nav.height_at(place)
	return place
