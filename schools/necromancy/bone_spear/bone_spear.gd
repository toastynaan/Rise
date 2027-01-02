extends NecroMove
## Bone Spear: one long black bone, thrown hard and straight at the nearest enemy.
##
##   bone_spear.tres       its numbers, upgrades and forms
##   risen_spear.gd        the spear that comes out of the ground (From Below)
##   ../shared/bone_shot.gd    how it flies and hits
##
## Values read from the data file: damage, cooldown, range, speed, force, spears
## (thrown at once, each at another enemy), pierce (enemies one goes through),
## splinters (Splinter: how many fly on when it breaks), nails (Impale: seconds it
## holds whoever it hits), gathers (Gathers Weight: how much harder it hits for each
## enemy it went through), below (From Below: what the spear out of the ground deals).
##
## Its forms can all be on at the same time.

const _FLIES_PAST: float = 7.0
## Splinter: what one splinter deals, how far it flies, and half the fan.
const _SPLINTER_SHARE: float = 0.4
const _SPLINTER_RANGE: float = 5.5
const _SPLINTER_FAN: float = 0.5
const _BELOW_REACH: float = 7.0


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = maxi(int(value("spears", 1.0)), 1)
	var total: int = own + get_extra_count()
	var foes: Array[Foe] = pick_foes(total, value("range", 15.0))
	if foes.is_empty():
		return false
	for n in total:
		set_share(n, own)
		_throw(foes[n % foes.size()], n)
	shot_share = 1.0
	Sfx.play(&"bone_throw", -7.0)
	return true


func _throw(foe: Foe, number: int) -> void:
	var way: Vector3 = get_way_to(foe.get_position())
	var shot: BoneShot = BoneShot.new()
	shot.speed = value("speed", 30.0)
	shot.max_distance = value("range", 15.0) + _FLIES_PAST
	shot.hits_left = maxi(int(value("pierce", 1.0)), 1)
	shot.size = 1.15
	shot.spin = 9.0
	shot.on_hit = _on_hit
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 7.0))
	hit.pins = value("nails") > 0.0
	Level.of(self).add_child(shot)
	shot.launch(get_hand(way, 0.35 if number % 2 == 0 else -0.35), way, hit)
	shot.aim_at(get_chest(foe))


func _on_hit(shot: BoneShot, foe: Foe, chest: Vector3) -> void:
	Sfx.play(&"bone_break", -9.0)
	if value("nails") > 0.0 and foe.get_index() != -1:
		shot.get_hit().force = 0.0
		HordeSim.find(self).bodies.hold(foe.get_index(), value("nails"), 1.0)
	if value("below") > 0.0 and not foe.is_alive():
		_call_from_below(foe)
	if value("gathers") > 0.0:
		shot.get_hit().damage *= 1.0 + value("gathers")
	if value("splinters") > 0.0 and shot.hits_left <= 0:
		_splinter(shot, chest)


## Splinter. It breaks in the last body, and the pieces fly on behind it.
func _splinter(shot: BoneShot, chest: Vector3) -> void:
	var count: int = int(value("splinters"))
	for n in count:
		var aside: float = (n / maxf(count - 1, 1.0) - 0.5) * 2.0 * _SPLINTER_FAN
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SPLINTER_SHARE, 3.0)
		hit.is_secondary = true
		var piece: BoneShot = BoneShot.new()
		piece.prop = &"bone_shard"
		piece.size = 1.1
		piece.speed = 26.0
		piece.max_distance = _SPLINTER_RANGE
		piece.tail_width = 0.045
		piece.tail_length = 1.0
		piece.struck = shot.struck.duplicate()
		Level.of(self).add_child(piece)
		piece.launch(chest, shot.get_direction().rotated(Vector3.UP, aside), hit)


## From Below. The next spear comes out of the ground.
func _call_from_below(dead: Foe) -> void:
	var next: Foe = LightningTargets.nearest(self, dead.get_position(), _BELOW_REACH, {dead.get_key(): true})
	if next == null:
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("below"), 5.0)
	hit.lift = 1.0
	hit.is_secondary = true
	RisenSpear.call_up(self, next, hit)
