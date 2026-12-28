class_name ForceSlide
extends SchoolSlide
## Force: whoever the slide strikes flies far, and knocks down others.
##
## Made by SchoolSlides. The numbers are in MovementFeel, group "School
## slides".
##
## Someone in the air is not struck again. They get the rest of the damage
## where they land, and so does whoever they land on. Now and then one of them
## is a ball: it also knocks down those in its way, dead or alive. ForceThrows
## moves the bodies.
##
## Together with Blade the body is cut first and then thrown.

const _LIFT: float = 0.45
## One body in this many ticks is a ball. ForceThrows has room for 12 of them,
## for every ability together, and each rolls for 36 ticks.
const _BALL_EVERY_TICKS: int = 12
const _RING_RADIUS: float = 1.5

var _next_ball_tick: int = 0
var _feel: MovementFeel = MovementFeel.get_feel()


func get_news() -> String:
	return "FORCE  ·  WHOEVER YOU SLIDE INTO FLIES, AND TAKES OTHERS DOWN"


func is_spared(index: int) -> bool:
	return HordeSim.find(self).bodies.has(index, HordeBodies.Flag.FLYING)


func before_blow(hit: HitInfo, index: int) -> void:
	hit.school = Schools.School.FORCE
	hit.throws = true
	hit.force = player.slide.get_speed() * _feel.force_throw
	hit.lift = _LIFT
	hit.impact_damage = hit.damage * _feel.force_landing_share
	var tick: int = Engine.get_physics_frames()
	if tick >= _next_ball_tick:
		_next_ball_tick = tick + _BALL_EVERY_TICKS
		_make_ball(hit, index)


func _make_ball(hit: HitInfo, index: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var velocity: Vector3 = player.slide.get_flat_velocity().normalized() * hit.force
	horde.bodies.force.plow(index, velocity, _feel.force_knocks_down, hit.impact_damage, hit.source)
	ForceFx.ring(self, horde.get_agent_position(index), _RING_RADIUS)
	Sfx.play(&"impact", -8.0)
