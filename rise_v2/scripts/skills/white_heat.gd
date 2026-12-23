extends ManualSkill
## White Heat, the Divine Flame class skill. All the heat in the barrier leaps
## to the point the player aims at and comes down as a pillar of white fire. The
## barrier stays up, but cold. More heat makes the pillar wider and stronger.
##
## With "walking_sun" (Epic) the pillar stays and walks through the crowd. With
## "every_brand_burns" (Mythic) a small one also falls on each Branded enemy.
##
## Values read from the data file: cooldown, damage, per_heat, width (with no
## heat), full_width, range.

const _FORCE: float = 9.0
const _WALK_TIME: float = 2.5
const _WALK_WORTH: float = 0.3
const _BRANDS: int = 12
const _BRAND_REACH: float = 20.0
const _BRAND_WORTH: float = 0.45
const _BRAND_RADIUS: float = 1.0


func _on_pressed() -> void:
	var rule: DivineFlameRule = DivineFlameRule.find(self)
	var share: float = rule.get_heat_share() if rule != null else 0.0
	var damage: float = value("damage") + (rule.take_heat() if rule != null else 0.0) * value("per_heat")
	var place: Vector3 = SkillAim.get_ground_point(player, value("range", 20.0))
	var pillar: WhitePillar = WhitePillar.new()
	pillar.radius = lerpf(value("width", 1.1), value("full_width", 4.2), sqrt(share)) * player.stats.get_area_multiplier()
	pillar.hit = make_hit(HitInfo.Kind.BLUNT, damage, _FORCE)
	if player.traits.has(&"walking_sun"):
		pillar.walk_time = _WALK_TIME
		pillar.walk_hit = make_hit(HitInfo.Kind.BLUNT, damage * _WALK_WORTH, 2.0)
	if player.traits.has(&"every_brand_burns"):
		_burn_brands(damage)
	pillar.fall(self, place)
	AegisFx.streak(self, player.global_position + Vector3.UP * 1.5, player.global_position + Vector3.UP * 9.0)
	Sfx.play(&"judgement", -5.0)
	start_cooldown()


func _burn_brands(damage: float) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, damage * _BRAND_WORTH, 4.0)
	hit.source = &"every_brand_burns"
	for foe in AegisBrand.find(self, player.global_position, _BRAND_REACH, _BRANDS):
		var small: WhitePillar = WhitePillar.new()
		small.is_small = true
		small.radius = _BRAND_RADIUS
		small.hit = hit
		small.fall(self, foe.get_position())
