extends "res://schools/fire/burning_ground/burning_ground.gd"
## Conflagration (Fire): Burning Ground and Flame Trail in one. Whirls of fire tear
## up the thickest group and wander on through the crowd. They grow with
## everyone who dies in them. Running leaves a broad road of flames.
##
## Values read from the data file: those of Burning Ground, and blast (damage when a
## whirl opens), trail (damage each half second), trail_width, trail_time.

const _STEP: float = 0.95
const _MIN_SPEED: float = 2.0
const _BLAST_FORCE: float = 14.0
const _PILLAR_HEIGHT: float = 9.0

var _last_place: Vector3 = Vector3.INF


func _physics_process(delta: float) -> void:
	super(delta)
	_draw_trail()


func _open(at: Vector3) -> void:
	super(at)
	var radius: float = scaled_area(value("radius"))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("blast"), _BLAST_FORCE)
	hit.throws = true
	hit.lift = 1.1
	hit.shreds = true
	Hits.circle(self, at, radius, hit)
	FireFx.pillar(self, at, radius * 0.8, _PILLAR_HEIGHT, 0.7)
	FireFx.ring(self, at, radius * 1.6)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -2.0)


func _draw_trail() -> void:
	var place: Vector3 = player.global_position
	if not player.is_on_floor() or player.get_horizontal_speed() < _MIN_SPEED:
		return
	if _last_place.is_finite() and place.distance_to(_last_place) < _STEP:
		return
	_last_place = place
	var seconds: float = value("trail_time") * player.stats.get_duration_multiplier()
	FirePatches.light(self, place, scaled_area(value("trail_width")), seconds, make_lasting_hit(HitInfo.Kind.BLUNT, value("trail"), 0.0))
