extends Ability
## Ember Shot: one small ember after another, shot very fast. Each flies at the
## nearest enemy that does not burn yet, so it sets a crowd alight one by one.
##
##   ember_shot.tres    its numbers, upgrades and forms
##   ember_bolt.gd      one ember: how it flies and whom it hits
##
## Values read from the data file: damage, cooldown, range, speed, force, shots
## (enemies shot at each time), pierce (enemies one ember goes through), barrel
## (Hot Barrel: how much faster it shoots at a full run), homes (Hornets: how
## sharply embers turn, in radians a second), kindles (Kindler: what it deals
## to a burning enemy, in times its damage), storm (Ember Storm: how many embers
## fly on from an enemy it kills).
##
## Its forms can all be on at the same time.

## Where the hand is, seen from the feet: up, ahead and to the side.
const _HAND: Vector3 = Vector3(1.25, 0.45, 0.28)
const _CHEST: float = 0.95
## An enemy that burns already counts as this much further away, in meters.
const _LIT_FAR: float = 100.0
const _FLIES_PAST: float = 6.0
const _STORM_REACH: float = 7.0
## Embers that Ember Storm may send at once, and how many more a second.
const _MOST_STORM: float = 12.0
const _STORM_A_SECOND: float = 10.0

var _storm_left: float = _MOST_STORM
## Every second ember comes from the other hand.
var _side: float = 1.0


func adds_projectiles() -> bool:
	return true


## Hot Barrel: the faster the player runs, the faster it shoots.
func get_rate() -> float:
	var pace: float = player.get_horizontal_speed() / MovementFeel.get_feel().run_speed
	return super() * (1.0 + value("barrel") * clampf(pace, 0.0, 1.5))


func _physics_process(delta: float) -> void:
	super(delta)
	_storm_left = minf(_storm_left + _STORM_A_SECOND * delta, _MOST_STORM)


func _activate() -> bool:
	var own: int = int(value("shots", 1.0))
	var total: int = own + get_extra_count()
	var foes: Array[Foe] = _pick(global_position, value("range", 13.0), total)
	if foes.is_empty():
		return false
	_side = -_side
	for n in total:
		set_share(n, own)
		var way: Vector3 = (foes[n % foes.size()].get_position() - global_position).slide(Vector3.UP).normalized()
		var hand: Vector3 = Vector3.UP * _HAND.x + way * _HAND.y + way.cross(Vector3.UP) * _HAND.z * _side
		_shoot(global_position + hand, foes[n % foes.size()])
	shot_share = 1.0
	Sfx.play(&"bolt", -14.0)
	return true


## The nearest enemies, those that do not burn first.
func _pick(from: Vector3, reach: float, count: int) -> Array[Foe]:
	var ranked: Array[Array] = []
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(from, reach):
			var far: float = horde.agents.positions[index].distance_to(from)
			ranked.append([far + _LIT_FAR * float(horde.status.burn.is_burning(index)), index])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var found: Array[Foe] = []
	for boss in Hits.get_big_enemies(self):
		if found.size() < count and boss.get_flat_distance_to(from) <= reach + boss.radius and not boss.status.has(Status.Kind.BURNING):
			found.append(Foe.from_boss(boss))
	for one in ranked:
		if found.size() < count:
			found.append(Foe.from_swarm(horde, one[1]))
	if found.is_empty():
		for boss in Hits.get_big_enemies(self):
			if boss.get_flat_distance_to(from) <= reach + boss.radius:
				found.append(Foe.from_boss(boss))
	return found


func _shoot(from: Vector3, foe: Foe) -> void:
	var way: Vector3 = (foe.get_position() - from).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	var bolt: EmberBolt = EmberBolt.new()
	bolt.foe = foe
	bolt.speed = value("speed", 36.0)
	bolt.max_distance = value("range", 13.0) + _FLIES_PAST
	bolt.bursts = int(value("pierce", 1.0))
	bolt.turn_speed = value("homes")
	bolt.visual_radius = scaled_area(0.125)
	if value("kindles") > 0.0:
		bolt.hot_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("kindles"), value("force", 1.5))
	if value("storm") > 0.0:
		bolt.on_kill = _scatter.bind(shot_share)
	Level.of(self).add_child(bolt)
	bolt.launch(from, way.normalized(), make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 1.5)))
	bolt.aim_at(foe.get_position() + Vector3.UP * _CHEST * foe.get_body_scale())


## Ember Storm. New embers fly out of the one that died.
func _scatter(place: Vector3, share: float) -> void:
	if not is_inside_tree():
		return
	shot_share = share
	for foe in _pick(place, _STORM_REACH, int(value("storm"))):
		if _storm_left >= 1.0:
			_storm_left -= 1.0
			_shoot(place + Vector3.UP * _CHEST, foe)
	shot_share = 1.0
