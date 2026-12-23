extends AegisStep
## Headlong, the Vanguard's Specialization: landing on an enemy hurts it and
## bounces the player up again. Each bounce hits a wider circle, up to five in
## a row. It pushes nobody away, so there is somebody to land on again. In the
## air the crowd does not push the player aside.

const _MOST: int = 5
const _HEIGHT: float = 1.75
const _REACH: float = 1.1
const _UP: float = 10.0
const _RADIUS: float = 1.4
const _WIDER: float = 0.6
const _DAMAGE: float = 14.0
const _WHO: StringName = &"headlong"

var _bounces: int = 0

@onready var _crowd: PlayerCrowdPush = player.get_node("CrowdPush") as PlayerCrowdPush


func _end() -> void:
	_crowd.ignored_by.erase(_WHO)


func _step(_delta: float) -> void:
	if player.is_on_floor():
		_bounces = 0
		_crowd.ignored_by.erase(_WHO)
		return
	_crowd.ignored_by[_WHO] = true
	if _bounces >= _MOST or player.velocity.y > -1.0 or player.skills.ignores_crowd():
		return
	var place: Vector3 = player.global_position
	var height: float = place.y - horde.nav.height_at(place)
	if height > _HEIGHT or LightningTargets.nearest(self, place, _REACH) == null:
		return
	var radius: float = _RADIUS + _WIDER * _bounces
	_bounces += 1
	player.velocity.y = _UP
	var hit: HitInfo = aegis.make_hit(&"headlong", _DAMAGE)
	player.offense.add_status(hit, Status.Kind.BRANDED, AegisBrand.TIME, 0.0)
	Hits.circle(self, place, radius, hit)
	AegisFx.ring(self, RiftSpots.on_floor(horde, place), radius)
	GameEvents.camera_shake_requested.emit(0.15 + 0.05 * _bounces)
	Sfx.play(&"impact", -4.0)
