extends ManualSkill
## Firelift, the class skill of the Kinetic Inferno line. Rips the burning
## floor near the player up like a carpet, with everyone on it, and flings
## it where the camera looks. It lands still burning. See FireCarpet.
##
## With no burning floor near, it lights one small patch first and tears
## that up.
##
## Values read from the data file: cooldown, damage (of the landing), force,
## reach (how far away it finds fire), range (of the throw), bodies (the
## most it lifts), patch (radius of the fire it lights itself).
##
## Traits handled here:
##   rolling_fire       a Comet rolls on from where the carpet lands
##   world_annihilator  it finds fire within 20 m, and three Comets roll on

const _WIDE_REACH: float = 20.0
const _PATCH_AHEAD: float = 3.0
const _PATCH_SECONDS: float = 4.0
const _GROUND_SHARE: float = 0.1
const _COMET_BODIES: int = 15
const _COMET_SHARE: float = 0.7
const _FAN: float = 0.6


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var patches: Array[FirePatch] = _find_fire(way)
	if patches.is_empty():
		return
	start_cooldown()
	var carpet: FireCarpet = FireCarpet.new()
	carpet.way = way
	carpet.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 13.0))
	carpet.most_bodies = int(value("bodies", 25.0))
	carpet.find_target = func() -> Vector3: return SkillAim.get_ground_point(player, value("range", 22.0))
	if player.traits.has(&"rolling_fire"):
		carpet.on_land = _roll_on
	carpet.rip(self, patches)


## The burning floor in reach, nearest first.
func _find_fire(way: Vector3) -> Array[FirePatch]:
	var here: Vector3 = player.global_position
	var reach: float = value("reach", 8.0)
	if player.traits.has(&"world_annihilator"):
		reach = _WIDE_REACH
	var found: Array[FirePatch] = FirePatches.find(self).find_near(here, reach)
	found = found.filter(func(patch: FirePatch) -> bool: return not patch.is_carried)
	found.sort_custom(func(a: FirePatch, b: FirePatch) -> bool: return here.distance_squared_to(a.position) < here.distance_squared_to(b.position))
	if not found.is_empty():
		return found
	for ahead: float in [_PATCH_AHEAD, 0.0]:
		var ground_hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _GROUND_SHARE, 0.0)
		var patch: FirePatch = FirePatches.light(self, here + way * ahead, value("patch", 1.9), _PATCH_SECONDS, ground_hit)
		if patch != null:
			found.append(patch)
			break
	return found


## The carpet has landed. What it threw is crushed into Comets.
func _roll_on(place: Vector3) -> void:
	var way: Vector3 = place - player.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.5 else SkillAim.get_flat_direction(player)
	var turns: Array[float] = [0.0]
	if player.traits.has(&"world_annihilator"):
		turns = [0.0, _FAN, -_FAN]
	for turn in turns:
		var comet: RollingComet = RollingComet.new()
		comet.direction = way.rotated(Vector3.UP, turn)
		comet.capacity = _COMET_BODIES
		comet.gather_radius = 2.4
		comet.roll_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _COMET_SHARE * 0.5, 9.0)
		comet.burst_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _COMET_SHARE, 13.0)
		comet.ground_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _GROUND_SHARE, 0.0)
		comet.roll(self, place + comet.direction * 1.2)
