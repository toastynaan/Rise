class_name DeathBolt
extends NecroMove
## Death Bolt: a quick bolt of soul fire around a black core. It bends after one enemy.
## Whoever it kills gives up a Soul, which raises the next of the dead.
##
##   death_bolt.tres         its numbers, upgrades and forms
##   death_bolt_shot.gd      how one flies
##   death_head.gdshader     its black core
##
## Values read from the data file: damage, cooldown, range, speed, bolts (each at
## another enemy), souls (Souls for a kill), jumps (Hungry: enemies it goes on to after
## a kill), last_breath (Last Breath: the share of health below which they die), grave
## (1: Open Grave), ossian (1: the mage joins, see ossian.gd), plague (Plague: small bolts out of whoever dies).
##
## Its forms can all be on at the same time.

const _FLIES_PAST: float = 6.0
const _GAP: float = 0.08
const _PLAGUE_SHARE: float = 0.5
const _PLAGUE_REACH: float = 8.0

var _waiting: int = 0
var _shots: int = 0
var _wait: float = 0.0


func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _waiting <= 0:
		return
	_wait -= delta
	if _wait <= 0.0:
		_shoot_next()


func _activate() -> bool:
	if pick_foes(1, value("range", 14.0)).is_empty():
		return false
	_waiting = maxi(int(value("bolts", 1.0)), 1) + get_extra_count()
	_shots = 0
	_shoot_next()
	return true


## The bolts of one volley leave one after the other, each for another enemy.
func _shoot_next() -> void:
	_waiting -= 1
	_wait = _GAP
	var foes: Array[Foe] = pick_foes(_shots + 1, value("range", 14.0))
	if foes.is_empty():
		return
	var foe: Foe = foes[_shots % foes.size()]
	set_share(_shots, maxi(int(value("bolts", 1.0)), 1))
	var aside: float = 0.35 if _shots % 2 == 0 else -0.35
	_shots += 1
	var way: Vector3 = get_way_to(foe.get_position())
	_shoot(get_hand(way, aside), way.rotated(Vector3.UP, -aside * 1.2), foe, 1.0, false)
	shot_share = 1.0
	Sfx.play(&"soul_bolt", -9.0)



func _on_upgraded() -> void:
	NamedDead.keep(self, "ossian", Ossian)


## One bolt that somebody else throws. See Ossian.
func shoot_from(from: Vector3, way: Vector3, foe: Foe, share: float) -> void:
	_shoot(from, way, foe, share, false)


func _shoot(from: Vector3, way: Vector3, foe: Foe, share: float, is_secondary: bool) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, 2.0)
	hit.keeps_whole = true
	hit.execute_below = value("last_breath")
	hit.is_secondary = is_secondary
	var bolt: DeathBoltShot = DeathBoltShot.new()
	bolt.foe = foe
	bolt.speed = value("speed", 24.0)
	bolt.max_distance = value("range", 14.0) + _FLIES_PAST
	bolt.jumps = 0 if is_secondary else int(value("jumps"))
	bolt.visual_radius = 0.11 if is_secondary else 0.16
	if is_secondary:
		bolt.turn_speed = DeathBoltShot.SHARP_TURN
	bolt.on_kill = _on_kill.bind(is_secondary)
	Level.of(self).add_child(bolt)
	bolt.launch(from, way, hit)


func _on_kill(dead: Foe, chest: Vector3, is_secondary: bool) -> void:
	player.souls.add(int(value("souls", 1.0)))
	NecroFx.wisps(self, chest, Vector3.UP * 3.0, 5, 1.1)
	if is_on("grave"):
		var graves: Graves = Graves.find(self)
		if graves != null:
			graves.add(dead.get_position())
	if not is_secondary:
		_spread(dead, chest)


## Plague. Death goes on from the one who died to those around.
func _spread(dead: Foe, chest: Vector3) -> void:
	var skip: Dictionary = {dead.get_key(): true}
	for n in int(value("plague")):
		var next: Foe = LightningTargets.nearest(self, dead.get_position(), _PLAGUE_REACH, skip)
		if next == null:
			return
		skip[next.get_key()] = true
		_shoot(chest, NecroFx.around(randf() * TAU), next, _PLAGUE_SHARE, true)
