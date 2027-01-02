extends LightningMove
## Lightning Spear: a thunderbolt thrown by hand, as Zeus does it. It flies straight
## at the nearest enemy, very fast, and goes off in the one it hits.
##
##   lightning_spear.tres    its numbers, upgrades and forms
##   spear_shot.gd           one thunderbolt: how it flies and whom it hits
##   look/                   what it looks like
##
## Values read from the data file, besides those in LightningMove: cooldown,
## range, speed, shots (thunderbolts thrown at once, each at another enemy), pierce
## (enemies one of them goes through), great (every so many throws one is great:
## twice the size, and it hits everyone around), great_reach (how far around).

const _FLIES_PAST: float = 8.0
const _GREAT_SHARE: float = 2.0

var _throws: int = 0


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = int(value("shots", 1.0))
	var total: int = own + get_extra_count()
	var foes: Array[Foe] = _pick(total)
	if foes.is_empty():
		return false
	_throws += 1
	var is_great: bool = value("great") > 0.0 and _throws % int(value("great")) == 0
	for n in total:
		set_share(n, own)
		_throw(foes[n % foes.size()], is_great and n == 0)
	shot_share = 1.0
	Sfx.play(&"bolt", -6.0)
	return true


## The nearest enemies, each once.
func _pick(count: int) -> Array[Foe]:
	var found: Array[Foe] = []
	var skip: Dictionary = {}
	for n in count:
		var foe: Foe = LightningTargets.nearest(self, global_position, value("range", 16.0), skip)
		if foe == null:
			break
		skip[foe.get_key()] = true
		found.append(foe)
	return found


func _throw(foe: Foe, is_great: bool) -> void:
	var way: Vector3 = (foe.get_position() - global_position).slide(Vector3.UP).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	var hand: Vector3 = global_position + Vector3.UP * 1.5 + way * 0.5 + way.cross(Vector3.UP) * 0.3
	var shot: SpearShot = SpearShot.new()
	shot.speed = value("speed", 46.0)
	shot.max_distance = value("range", 16.0) + _FLIES_PAST
	shot.bursts = int(value("pierce", 1.0))
	shot.visual_radius = 0.13
	var hit: HitInfo = make_strike()
	if is_great:
		shot.reach = scaled_area(value("great_reach", 2.6))
		shot.visual_radius *= 1.7
		hit.damage *= _GREAT_SHARE
	Level.of(self).add_child(shot)
	shot.launch(hand, way, hit)
	shot.aim_at(get_chest(foe))
	ElectricGlows.add(self, hand, 0.5, 0.12)
