extends Ability
## Blood Bolt: quick drops that all go for the same enemy, the one that bleeds the
## most, until its wounds burst. Good against one strong enemy.
##
##   blood_bolt.tres    its numbers, upgrades and forms
##   bolt_shot.gd       one bolt: how it flies and looks
##
## Values read from the data file: damage, cooldown, range, speed, bolts, heal
## (health for each hit), passes (Bloodhound: how many times more it hits), clot
## (Clot: radius it splashes in), wounds, deepens (Salt: how much harder it hits
## for each wound of its target), fountain (Red Fountain: bolts that fly out of
## a body whose wounds burst, or that dies).
##
## Its forms can all be on at the same time.

const _HAND: Vector3 = Vector3(0.35, 1.25, 0.6)
const _RADIUS: float = 0.1
const _CLOT_SIZE: float = 1.7
const _GAP: float = 0.07
## Red Fountain: what its bolts deal, and how far they look.
const _FOUNTAIN_SHARE: float = 0.7
const _FOUNTAIN_RANGE: float = 9.0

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
	if _find_prey() == null:
		return false
	_waiting = maxi(int(value("bolts", 1.0)), 1) + get_extra_count()
	_shots = 0
	_shoot_next()
	return true


## The bolts of one volley leave one after the other.
func _shoot_next() -> void:
	_waiting -= 1
	_wait = _GAP
	var prey: Prey = _find_prey()
	if prey == null:
		return
	set_share(_shots, maxi(int(value("bolts", 1.0)), 1))
	_shots += 1
	var facing: Vector3 = (prey.get_place() - global_position).slide(Vector3.UP).normalized()
	var side: Vector3 = facing.cross(Vector3.UP) * (1.0 if _shots % 2 == 1 else -1.0)
	var hand: Vector3 = global_position + side * _HAND.x + Vector3.UP * _HAND.y + facing * _HAND.z
	_shoot(hand, prey, side * 0.1 + Vector3.UP * 0.05, 1.0, false)
	shot_share = 1.0
	Sfx.play(&"bolt", -11.0)


func _find_prey() -> Prey:
	var reach: float = value("range", 13.0)
	var prey: Prey = Prey.most_wounded(self, global_position, reach)
	return prey if prey != null else Prey.nearest(self, global_position, reach)


func _shoot(from: Vector3, prey: Prey, aside: Vector3, share: float, is_secondary: bool) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share * (1.0 + value("deepens") * prey.get_wounds()), 2.0)
	hit.wounds = maxi(int(value("wounds", 1.0)), 1)
	hit.is_secondary = is_secondary
	var bolt: BloodBoltShot = BloodBoltShot.new()
	bolt.prey = prey
	bolt.speed = value("speed", 34.0)
	bolt.max_distance = value("range", 13.0) + 5.0
	bolt.burst_radius = scaled_area(value("clot")) if value("clot") > 0.0 else 0.0
	bolt.visual_radius = _RADIUS * (_CLOT_SIZE if value("clot") > 0.0 else 1.0) * (0.75 if is_secondary else 1.0)
	bolt.hits_left = 1 + (0 if is_secondary else int(value("passes")))
	bolt.on_hit = _on_hit.bind(is_secondary)
	Level.of(self).add_child(bolt)
	var way: Vector3 = (prey.get_place() + Vector3.UP * prey.get_size() - from).normalized()
	bolt.launch(from, way.slide(Vector3.UP).normalized(), hit)
	bolt.aim_at(from + way + aside)


func _on_hit(target: Prey, is_secondary: bool) -> void:
	if value("heal") > 0.0:
		player.blood.heal(value("heal"))
		BloodFx.draw_in(self, target.get_place() + Vector3.UP, player, 0.08)
	if is_secondary or value("fountain") < 1.0:
		return
	var limit: int = 20 if target.is_boss() else 10
	if not target.is_alive() or target.get_wounds() >= limit:
		_spring(target)


## Red Fountain: bolts fly out of the body at those around it.
func _spring(target: Prey) -> void:
	var from: Vector3 = target.get_place() + Vector3.UP * 1.3 * target.get_size()
	BloodSplash.crown(self, target.get_place(), 1.0)
	var skip: Dictionary = {target.key: true}
	for n in int(value("fountain")):
		var other: Prey = Prey.nearest(self, target.get_place(), _FOUNTAIN_RANGE, skip)
		if other == null:
			return
		skip[other.key] = true
		_shoot(from, other, Vector3.UP * randf_range(0.5, 1.2), _FOUNTAIN_SHARE, true)
