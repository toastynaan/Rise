extends TraitRule
## Backblaze, the Ashwalker's Specialization. Being hit releases a ring of
## fire, at most every two seconds. Made by FireRules.
##
## With the "phoenix" trait each enemy the ring kills heals the player.

const _WAIT: float = 2.0
const _DAMAGE: float = 22.0
const _FORCE: float = 11.0
const _REACH: float = 4.2
const _HEAL: float = 3.0
const _BURN_TIME: float = 3.0
const _BURN_POWER: float = 4.0
const _SOURCE: StringName = &"backblaze"

var _wait_left: float = 0.0


func _on_horde_ready() -> void:
	player.health.damaged.connect(_on_player_hurt)


func _step(delta: float) -> void:
	_wait_left -= delta


func _on_player_hurt(_amount: float) -> void:
	if _wait_left > 0.0:
		return
	_wait_left = _WAIT
	var ring: FireRing = FireRing.new()
	ring.reach = _REACH
	ring.hit = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, _FORCE, Schools.School.FIRE)
	ring.hit.source = _SOURCE
	ring.hit.throws = true
	ring.hit.is_secondary = true
	player.offense.add_status(ring.hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	if player.traits.has(&"phoenix"):
		ring.on_kill = _on_kill
	ring.release(self, player.global_position)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"blast", -6.0)


## The heat of the dead runs back to the player.
func _on_kill(place: Vector3) -> void:
	player.health.heal(_HEAL)
	FlyingEmbers.toss(self, place + Vector3.UP, player.global_position + Vector3.UP, 0.4, _make_empty_hit(), 0.0, 0.16)


func _make_empty_hit() -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.source = _SOURCE
	return hit
