extends "res://scripts/abilities/common/shot_ability.gd"
## Force Push (Gravity). A ball of pushed air that knocks the nearest enemy back into
## the others. The first move of the school.
##
##   force_push.tres   its numbers, upgrades and forms
##   force_bolt.gd     how it flies, whom it hits and how it throws them
##   bulldozer.gd      the Legendary form
##   look/             what it looks like
##
## Values read from the data file, besides those of ShotAbility: plow (how
## many enemies the target mows down), bounces (off walls), bulldozer (1:
## every fifth bolt carries its target into a wall), vise (1: it crushes its
## target from both sides, with Terminal Velocity. See Vise), straight
## (Straight Through, an Out of Body transformation: souls it knocks out
## before it bursts).

const _BULLDOZER_EVERY: int = 5
const _IMPACT_SHARE: float = 0.6
const _CRUSH_SCALE: float = 4.0
const _LIFT: float = 0.45

var _bolts_fired: int = 0


func _launch(direction: Vector3) -> void:
	_bolts_fired += 1
	var bolt: ForceBolt = ForceBolt.new()
	bolt.color = get_color()
	bolt.speed = value("speed", bolt.speed)
	bolt.max_distance = value("range", 14.0) + 4.0
	bolt.burst_radius = scaled_area(value("burst", 0.9))
	bolt.bursts = maxi(int(value("pierce", 1.0)), 1)
	bolt.visual_radius = 0.27 + bolt.burst_radius * 0.08
	bolt.plow_count = int(value("plow", 0.0))
	bolt.bounces = int(value("bounces", 0.0))
	bolt.souls_left = int(value("straight", 0.0))
	bolt.bulldozes = is_on("bulldozer") and _bolts_fired % _BULLDOZER_EVERY == 0
	bolt.is_vise = is_on("vise")
	if bolt.bulldozes:
		bolt.visual_radius *= 2.0
		bolt.crush_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CRUSH_SCALE, 6.0)
	Level.of(self).add_child(bolt)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 10.0))
	hit.throws = true
	hit.lift = _LIFT
	hit.impact_damage = hit.damage * _IMPACT_SHARE
	bolt.launch(global_position + Vector3.UP * _BOLT_HEIGHT, direction, hit)
	_aim_bolt(bolt, direction)
