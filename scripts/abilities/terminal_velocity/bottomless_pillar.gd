extends Ability
## Bottomless Pillar (Terminal Velocity: Void + Force). A stone pillar from
## some other hall falls out of a rift onto the thickest group, goes straight
## through the floor and falls on the next group, harder. After four falls it
## comes down a last time and shatters. See FallingPillar.
##
## Values read from the data file: damage (of the first fall), cooldown,
## range, radius, falls, force.

const _GROUP_RADIUS: float = 3.0
const _IMPACT_SHARE: float = 0.3


func _activate() -> bool:
	var place: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), _GROUP_RADIUS)
	if not Targeting.found(place):
		return false
	var pillar: FallingPillar = FallingPillar.new()
	pillar.player = player
	pillar.range_limit = value("range", 16.0)
	pillar.radius = scaled_area(value("radius", 2.2))
	pillar.falls = int(value("falls", 4.0))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	hit.throws = true
	hit.lift = 0.7
	hit.impact_damage = hit.damage * _IMPACT_SHARE
	pillar.hit = hit
	Level.of(self).add_child(pillar)
	pillar.start(place)
	return true
