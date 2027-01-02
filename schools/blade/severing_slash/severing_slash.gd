extends Ability
## Severing Slash (Blade). A wide slash that flies at the nearest enemy and cuts
## those it passes over. The first move of the school.
##
##   severing_slash.tres   its numbers, upgrades and forms
##   look/                 what a flying slash looks like
##   SlashWave             how it flies and whom it cuts (scripts/attacks/)
##
## Values read from the data file: damage, cooldown, pierce (enemies one slash
## cuts), waves (slashes of one volley), range, speed, size (how wide it is).
## Switches the tiers set:
##   free_kills   the first enemies a wave kills do not count
##   rear         Crosscut: the same waves also go out behind the player
##   low_wave     every third wave skims the floor and takes legs
##   cuts_walls   the wave slices breakable walls
##   crossings    how often a wave flies across the room, turning at walls
##   grows        Red Crescent, with Crimson Edge: meters a wave gains to each
##                side with every body it slices
##   walls        Closing Walls, with Searing Edge: a wave leaves a line
##                along both sides of its path, and they snap shut
##   both_sides   From Both Sides, with World Cut: a second wave at half
##                strength flies home from behind the crowd. See FarWave
##
## With the "clean_cut" trait each wave cuts one more enemy.

const _WAVE_HEIGHT: float = 1.0
const _LOW_HEIGHT: float = 0.22
const _LOW_EVERY: int = 3
## How far apart the waves of a fan are, in radians.
const _FAN_ANGLE: float = 0.32
const _HALF_WIDTH: float = 1.8
const _CUT_FORCE: float = 3.5
## Waves that turn at walls. Any more fly the ordinary way.
const _MAX_ENDLESS: int = 6

## The slashes of one volley lie the same way: level, diagonal, level, and then the
## other diagonal. See SlashWave.lean.
const _LEANS: Array[float] = [0.0, 1.0, 0.0, -1.0]

var _wave_count: int = 0
var _volley: int = -1


## Extra projectiles are further waves.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var target: Vector3 = Portals.aim(self, Targeting.nearest(self, global_position, value("range", 14.0)))
	if not Targeting.found(target):
		return false
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()
	_volley += 1

	var own: int = int(value("waves", 1.0))
	for n in own + get_extra_count():
		set_share(n, own)
		var aim: Vector3 = direction.rotated(Vector3.UP, get_fan_place(n, own) * _FAN_ANGLE)
		launch(global_position, aim)
		if is_on("rear"):
			launch(global_position, -aim)
	shot_share = 1.0
	player.offense.report_cut(direction, self)
	Sfx.play(&"blade_sweep", -5.0)
	return true


## Sends one wave. Summons that copy the cut call this too. See DeadCuts.
func launch(origin: Vector3, direction: Vector3) -> void:
	_wave_count += 1
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	var wave: SlashWave = SlashWave.new()
	wave.max_hits = int(value("pierce", 1.0))
	wave.free_kills = int(value("free_kills"))
	wave.max_distance = value("range", 13.0) * player.offense.cut_length
	wave.cuts_walls = is_on("cuts_walls")
	wave.speed = value("speed", 32.0)
	wave.grows = value("grows")
	wave.leaves_walls = is_on("walls")
	wave.school = BladePaint.of(self)
	wave.lean = _LEANS[maxi(_volley, 0) % _LEANS.size()]
	wave.half_width = scaled_area(_HALF_WIDTH * value("size", 1.0))
	if player.traits.has(&"clean_cut"):
		wave.max_hits += 1
	if get_tree().get_nodes_in_group(SlashWave.ENDLESS_GROUP).size() < _MAX_ENDLESS:
		wave.crossings = maxi(int(value("crossings")), 1)
	var height: float = _WAVE_HEIGHT
	if is_on("low_wave") and _wave_count % _LOW_EVERY == 0:
		height = _LOW_HEIGHT
		wave.is_low = true
		wave.lean = 0.0
		hit.takes_leg = true
		hit.cut_height = SliceRules.CUT_AT_HIPS
	Level.of(self).add_child(wave)
	wave.launch(origin + Vector3.UP * height, direction, hit)
	if is_on("both_sides"):
		FarWave.send(self, wave, origin, direction, hit)
