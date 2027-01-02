extends Ability
## Flame Lance: a white-hot spear at the toughest enemy nearby. In base it stops in the
## first enemy it hits. Upgrades let it go through more.
##
##   flame_lance.tres    its numbers, upgrades and forms
##   lance_shot.gd       one lance: how it flies, whom it hits, how it looks
##
## Values read from the data file: damage, cooldown, range, speed, width (half
## the width of its line), force, lances, pierce (enemies it goes through), sears (seconds its line burns), skewers
## (1: it takes light enemies along), grows (White Point: how much harder it
## hits for each enemy it has gone through), breaks (share of its damage that
## bursts out of its target), drinks (Sunspear: how much harder it hits for
## each fire it has drunk).
##
## Its forms can all be on at the same time.

const _HAND: Vector3 = Vector3(1.45, 0.4, 0.35)
const _CHEST: float = 1.0
const _FLIES_PAST: float = 7.0
const _SEAR_SHARE: float = 0.14
const _BREAK_RADIUS: float = 2.3
## Sunspear: how far it drinks, from how many, and how long that takes.
const _DRINK_REACH: float = 9.0
const _MOST_DRUNK: int = 14
const _DRINK_TIME: float = 0.3
## Every fire it has drunk makes the lance this much bigger.
const _DRUNK_SIZE: float = 0.05

var _wind_up: float = 0.0
var _drunk: int = 0


func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _wind_up <= 0.0:
		return
	_wind_up -= delta
	FireLights.offer(self, _get_hand(player.get_facing_direction()), 2.0)
	if _wind_up <= 0.0:
		_throw_all()


func _activate() -> bool:
	if _find_targets().is_empty():
		return false
	_drunk = 0
	if is_on("drinks"):
		_drunk = _drink()
	if _drunk > 0:
		_wind_up = _DRINK_TIME
	else:
		_throw_all()
	return true


func _find_targets() -> Array[Foe]:
	return Foe.toughest(self, global_position, value("range", 18.0), int(value("lances", 1.0)) + get_extra_count())


## Sunspear. The fire of everyone who burns nearby streams into the hand. They go
## on burning. Returns how many there were.
func _drink() -> int:
	var count: int = 0
	var places: Array[Vector3] = []
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.status.burn.find_near(global_position, _DRINK_REACH):
			places.append(horde.agents.positions[index])
	for boss in BurnRules.get_burning_bosses(self):
		if boss.get_flat_distance_to(global_position) <= _DRINK_REACH:
			places.append(boss.global_position)
	var hand: Vector3 = _get_hand(player.get_facing_direction())
	var shed: FireShed = FireShed.of(self)
	for place in places.slice(0, _MOST_DRUNK):
		count += 1
		for n in 3:
			var from: Vector3 = place + Vector3(randf() - 0.5, randf_range(0.6, 1.4), randf() - 0.5)
			# The air slows it, so it starts out faster than it would have to.
			shed.ropes.add(from, (hand - from) / _DRINK_TIME * 1.35, randf_range(0.05, 0.09), randf() * 0.08)
	return count


func _throw_all() -> void:
	var foes: Array[Foe] = _find_targets()
	var own: int = int(value("lances", 1.0))
	for n in foes.size():
		set_share(n, own)
		_throw(foes[n])
	shot_share = 1.0
	if not foes.is_empty():
		Sfx.play(&"bolt", -3.0)
		GameEvents.camera_shake_requested.emit(0.06)


func _throw(foe: Foe) -> void:
	var way: Vector3 = (foe.get_position() - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	var from: Vector3 = _get_hand(way.normalized())
	way = (foe.get_position() - from).slide(Vector3.UP)
	var damage: float = value("damage") * (1.0 + value("drinks") * _drunk)
	var lance: LanceShot = LanceShot.new()
	lance.speed = value("speed", 62.0)
	lance.max_distance = maxf(value("range", 18.0), way.length()) + _FLIES_PAST
	lance.half_width = scaled_area(value("width", 0.7))
	lance.visual_radius = scaled_area(0.16) * (1.0 + _DRUNK_SIZE * _drunk)
	lance.grows = value("grows")
	lance.pierce = maxi(int(value("pierce", 1.0)), 1)
	lance.target_distance = way.length()
	if value("sears") > 0.0:
		lance.sear_time = value("sears") * player.stats.get_duration_multiplier()
		lance.sear_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _SEAR_SHARE, 0.0)
	if value("breaks") > 0.0:
		lance.break_hit = make_hit(HitInfo.Kind.BLUNT, damage * value("breaks"), 9.0)
		lance.break_radius = scaled_area(_BREAK_RADIUS)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, damage, value("force", 5.0))
	if is_on("skewers"):
		hit.throws = true
		hit.lift = 0.25
		hit.force = value("force", 5.0) * 3.0
		hit.impact_damage = hit.damage * 0.5
	Level.of(self).add_child(lance)
	lance.launch(from, way.normalized(), hit)
	lance.aim_at(foe.get_position() + Vector3.UP * _CHEST * foe.get_body_scale())


func _get_hand(way: Vector3) -> Vector3:
	return global_position + Vector3.UP * _HAND.x + way * _HAND.y + way.cross(Vector3.UP) * _HAND.z
