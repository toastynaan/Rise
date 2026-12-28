class_name FireSlide
extends SchoolSlide
## Fire: the slide leaves a short trail of flames, and jumping out of a slide
## that has lasted a moment bursts.
##
## Made by SchoolSlides. The numbers are in MovementFeel, group "School
## slides". All damage is a share of the blow the slide has at that speed, so
## it grows with everything that makes the slide hit harder.
##
## Time on the ground heats the slide up, and a burst uses up the heat. Someone
## who hops with the key held hardly touches the ground, so hopping alone does
## not burst.

const SOURCE: StringName = &"fire_slide"
## How far apart the flames are, as a share of the width of the trail.
const _GAP: float = 1.1
## The trail starts this far behind the player, in meters. The ground ahead
## stays free.
const _BEHIND: float = 0.7
## Lower than any other fire, so that the swarm is seen over it.
const _FLAME_HEIGHT: float = 0.6
const _BURST_FORCE: float = 9.0
## What the burst sets alight burns for this long, in seconds, and takes this
## share of the burst's damage in each of them.
const _BURN_TIME: float = 2.5
const _BURN_SHARE: float = 0.1

var _last_place: Vector3 = Vector3.INF
## Seconds on the ground since the last burst.
var _heat: float = 0.0
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _bash: SlideBash = $"../../Bash"


func get_news() -> String:
	return "FIRE  ·  YOUR SLIDE LEAVES FLAMES, AND A JUMP OUT OF IT BURSTS"


func slide(delta: float) -> void:
	var was_cold: bool = _heat < _feel.fire_burst_after
	_heat += delta
	if was_cold and _heat >= _feel.fire_burst_after:
		FireFx.embers(self, player.global_position + Vector3.UP * 0.3)
	_draw_trail()


func jump_out() -> void:
	if _heat < _feel.fire_burst_after:
		return
	_heat = 0.0
	var damage: float = _get_blow() * _feel.fire_burst_share
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, _BURST_FORCE, Schools.School.FIRE)
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, damage * _BURN_SHARE)
	hit.is_secondary = true
	hit.source = SOURCE
	Hits.circle(self, player.global_position, _feel.fire_burst_radius, hit)
	FireFx.burst(self, player.global_position, _feel.fire_burst_radius)
	Sfx.play(&"blast", -9.0)


func _physics_process(_delta: float) -> void:
	if not player.slide.is_sliding:
		_last_place = Vector3.INF


func _draw_trail() -> void:
	var place: Vector3 = player.global_position
	if _last_place.is_finite() and place.distance_to(_last_place) < _feel.fire_trail_width * _GAP:
		return
	_last_place = place
	var hit: HitInfo = player.offense.make_lasting_hit(HitInfo.Kind.BLUNT, _get_blow() * _feel.fire_trail_share, 0.0, Schools.School.FIRE)
	hit.is_secondary = true
	hit.source = SOURCE
	var behind: Vector3 = place - player.slide.get_flat_velocity().normalized() * _BEHIND
	var patch: FirePatch = FirePatches.light(self, behind, _feel.fire_trail_width * 0.5, _feel.fire_trail_time, hit)
	if patch != null:
		patch.flame_height = _FLAME_HEIGHT
		patch.is_carried = _lies_on_own_ice(patch)


## With Frost as well the whole trail lies on the line of ice. Such flames
## count as carried along: Thermal Shock leaves those alone, or it would put
## flames and ice out one after the other.
func _lies_on_own_ice(patch: FirePatch) -> bool:
	for sheet in IceSheets.find(self).find_near(patch.position, patch.radius):
		if sheet.source == FrostSlide.SOURCE:
			return true
	return false


func _get_blow() -> float:
	return _bash.get_damage(player.slide.get_speed())
