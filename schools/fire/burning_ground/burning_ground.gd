extends Ability
## Burning Ground: sets the ground on fire under the thickest group of enemies.
##
##   burning_ground.tres    its numbers, upgrades and forms
##   burning_field.gd       one fire: how it is fed, creeps and whirls
##   look/fire_whirl.gd     the tornado of its Legendary form
##
## The flames and the burnt ground are those of every FirePatch. See ../shared/.
##
## Values read from the data file: damage (each half second), cooldown,
## radius, duration, range, zones (further fires open on random enemies in
## range), feeds (1: the dead make it last), creeps (1: it moves toward the
## crowd), whirl (1: it is a tornado).
## Hellfire sets drinks (Crimson Inferno: each enemy that dies in the fire
## gives this share of full health to the player).
## Thermal Shock sets turns (Frostfire: seconds between fire and frost).
## Soulflame sets hearth (Blue Hearth: how many wisps wait in the fire).

const _GROUP_RADIUS: float = 3.5
const _LANDING_SHARE: float = 3.0
const _FROST_TIME: float = 1.6


## Extra projectiles are further fires.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 13.0)
	var target: Vector3 = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	_open(target)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		var in_range: PackedInt32Array = horde.query_circle(global_position, reach)
		var own: int = int(value("zones", 1.0))
		for n in range(1, own + get_extra_count()):
			if not in_range.is_empty():
				set_share(n, own)
				_open(horde.get_agent_position(in_range[randi() % in_range.size()]))
		shot_share = 1.0
	Sfx.play(&"well", -6.0)
	return true


func _open(at: Vector3) -> void:
	var field: BurningField = BurningField.new()
	field.feeds = is_on("feeds")
	field.creeps = is_on("creeps")
	if value("drinks") > 0.0:
		field.drink_share = value("drinks")
		field.drinker = player
	if value("turns") > 0.0:
		field.turn_time = value("turns")
		field.frost_hit = _make_frost()
	if is_on("whirl"):
		field.whirl_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _LANDING_SHARE, 0.0)
	var seconds: float = value("duration", 4.0) * player.stats.get_duration_multiplier()
	if not field.burn(self, at, scaled_area(value("radius", 2.6)), seconds, make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)):
		field.free()
		return
	field.get_patch().is_extra = shot_share < 1.0
	if value("hearth") > 0.0 and player.offense.double_share <= 0.0:
		var hearth: BlueHearth = BlueHearth.new()
		hearth.patch = field.get_patch()
		hearth.player = player
		hearth.most = int(value("hearth"))
		Level.of(self).add_child(hearth)


## Frostfire. What the field does while it is ice.
func _make_frost() -> HitInfo:
	var hit: HitInfo = make_other_lasting_hit(Schools.School.FROST, HitInfo.Kind.BLUNT, value("damage"), 0.0)
	add_status(hit, Status.Kind.FROZEN, _FROST_TIME, 0.0)
	return hit
