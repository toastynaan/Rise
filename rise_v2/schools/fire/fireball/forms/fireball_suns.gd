class_name FireballSuns
extends RefCounted
## The Little Suns of the Fireball: the slow suns that every fifth fireball
## becomes at Legendary. It decides how strong they are and what their end
## sets off. How one rolls and burns is in little_sun.gd.
##
##   var suns: FireballSuns = FireballSuns.new(fireball)
##   suns.roll(direction)

const _BOLT_HEIGHT: float = 0.9
const _SIZE: float = 0.95
## A small sun next to the one it broke out of: damage and size.
const _SMALL_SHARE: float = 0.4
const _SMALL_SIZE: float = 0.6
## The burning floor it leaves: its share of the damage.
const _GROUND_SHARE: float = 0.3
## Tethered Sun: how long one can be held, in seconds.
const _TETHER_TIME: float = 8.0

var ball: Fireball


func _init(fireball: Fireball) -> void:
	ball = fireball


func roll(direction: Vector3) -> void:
	var sun: LittleSun = _make(1.0)
	if ball.is_on("nova"):
		sun.nova_hit = ball.make_hit(HitInfo.Kind.BLUNT, ball.value("damage") * 6.0, 15.0)
		sun.nova_hit.throws = true
		sun.nova_hit.impact_damage = sun.nova_hit.damage * 0.2
		sun.nova_radius = 4.5 + ball.scaled_area(ball.value("burst", 1.4))
	if ball.is_on("sun_breaks"):
		sun.on_end = _break.bind(direction, ball.shot_share)
	_release(sun, ball.global_position + direction * 1.2 + Vector3.UP * _BOLT_HEIGHT, direction)
	if ball.is_on("tether"):
		ball.fusions.tether(sun, _TETHER_TIME)
	Sfx.play(&"spell", -6.0)


## A sun of Cluster Bomb. Small suns roll out of its burst on all sides.
func _break(place: Vector3, direction: Vector3, share: float) -> void:
	ball.shot_share = share
	var count: int = int(ball.value("sun_breaks"))
	for n in count:
		var way: Vector3 = direction.rotated(Vector3.UP, TAU * n / count)
		_release(_make(_SMALL_SHARE, _SMALL_SIZE), place + way * 0.6, way)
	ball.shot_share = 1.0


func _release(sun: LittleSun, place: Vector3, direction: Vector3) -> void:
	Level.of(ball).add_child(sun)
	sun.global_position = place
	sun.roll(direction)


func _make(strength: float, scaled: float = 1.0) -> LittleSun:
	var sun: LittleSun = LittleSun.new()
	var damage: float = ball.value("damage") * strength
	sun.size = ball.scaled_area(_SIZE) * scaled
	sun.touch_hit = ball.make_hit(HitInfo.Kind.BLUNT, damage * 0.8, 4.0)
	sun.burst_hit = ball.make_hit(HitInfo.Kind.BLUNT, damage * 2.5, 12.0)
	sun.burst_radius = ball.scaled_area(ball.value("burst", 1.4)) * 1.7 * scaled
	var burning: float = maxf(ball.value("ground", 0.0), ball.value("sun_ground", 0.0))
	if burning > 0.0:
		sun.ground_hit = ball.make_lasting_hit(HitInfo.Kind.BLUNT, damage * _GROUND_SHARE, 0.0)
		sun.ground_time = burning * ball.player.stats.get_duration_multiplier()
	return sun
