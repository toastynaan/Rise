extends Ability
## Blood Scythe: a wide line of blood with a small arc. It cuts one enemy in base, and
## finishes off those who are nearly dead. It is at its best after another move.
##
##   blood_scythe.tres    its numbers, upgrades and forms
##   scythe_shot.gd       one scythe: how it flies, whom it hits
##   look/                what it looks like
##
## Values read from the data file: damage, cooldown, range, speed, width (half the
## width of the scythe), pierce (enemies it cuts before it breaks), reaps (light enemies under this share of their health
## die), heal (for each enemy it kills), scythes, returns (1: it comes back), grim
## (1: each kill makes it wider and lets it fly further, and does not count).
##
## Its forms can all be on at the same time.

const _HAND: float = 1.05
const _CHEST: float = 0.95
## Crossed scythes are diagonals, one each way, and part a little.
const _ROLL: float = 0.6
const _SPREAD: float = 0.2
## A single one lies level, then diagonal, level again, and then the other diagonal.
const _LEANS: Array[float] = [0.0, 1.0, 0.0, -1.0]

var _throws: int = -1


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var target: Vector3 = Portals.aim(self, Targeting.densest(self, global_position, value("range", 13.0), 2.0))
	if not Targeting.found(target):
		return false
	var direction: Vector3 = (target - global_position).slide(Vector3.UP)
	direction = direction.normalized() if direction.length() > 0.1 else player.get_facing_direction()
	var own: int = maxi(int(value("scythes", 1.0)), 1)
	var count: int = own + get_extra_count()
	_throws += 1
	for n in count:
		set_share(n, own)
		var place: float = get_fan_place(n, own)
		var lean: float = _LEANS[_throws % _LEANS.size()]
		if count > 1:
			lean = signf(place)
		_throw(direction.rotated(Vector3.UP, place * _SPREAD), target, lean * _ROLL)
	shot_share = 1.0
	Sfx.play(&"blade_crescent", -6.0)
	return true


func _throw(direction: Vector3, target: Vector3, roll: float) -> void:
	var scythe: ScytheShot = ScytheShot.new()
	scythe.player = player
	scythe.half_width = scaled_area(value("width", 1.6))
	scythe.speed = value("speed", 22.0)
	scythe.max_distance = value("range", 13.0) + 2.0
	scythe.roll = roll
	scythe.pierce = maxi(int(value("pierce", 1.0)), 1)
	scythe.returns = is_on("returns")
	scythe.grows = is_on("grim")
	scythe.heal_each = value("heal")
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), 5.0)
	hit.execute_below = value("reaps", 0.15)
	Level.of(self).add_child(scythe)
	scythe.launch(global_position + Vector3.UP * _HAND + direction * 0.9, direction, hit)
	var flat: float = (target - global_position).slide(Vector3.UP).length()
	scythe.aim_at(global_position + direction * flat + Vector3.UP * (target.y - global_position.y + _CHEST))
