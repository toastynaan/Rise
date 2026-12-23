class_name WispHunt
extends RefCounted
## How a blue wisp hunts: it picks an enemy that no other wisp flies at,
## bends toward it, and bursts into flame there. BlueWisps calls it.

const _SPEED: float = 15.0
const _GAIN: float = 9.0
const _REACH: float = 20.0
const _TIME: float = 4.0
const _TURN: float = 6.0
const _TOUCH: float = 0.8
const _BURST: float = 1.2


## One tick. True when it is done. Its `foe` is null if there is nobody left.
static func move(wisps: BlueWisps, wisp: BlueWisps.Wisp, delta: float) -> bool:
	wisp.age += delta
	wisp.before = wisp.place
	if wisp.foe == null or not wisp.foe.is_alive():
		wisp.foe = _find_target(wisps, wisp.place)
	if wisp.foe == null:
		return true
	var goal: Vector3 = wisp.foe.get_position() + Vector3.UP * 0.9
	var speed: float = _SPEED + _GAIN * wisp.age
	wisp.velocity = wisp.velocity.lerp((goal - wisp.place).normalized() * speed, minf(_TURN * (0.6 + wisp.age * 3.0) * delta, 1.0))
	wisp.place += wisp.velocity * delta
	if Engine.get_physics_frames() % 2 == 0:
		wisp.past.insert(0, wisp.place)
		if wisp.past.size() > BlueWisps.TRAIL:
			wisp.past.resize(BlueWisps.TRAIL)
	var width: float = wisp.foe.get_boss().radius if wisp.foe.get_boss() != null else 0.0
	if wisp.place.distance_to(goal) > _TOUCH + width:
		return wisp.age > _TIME
	_burst(wisps, wisp)
	return true


static func _burst(wisps: BlueWisps, wisp: BlueWisps.Wisp) -> void:
	var place: Vector3 = wisp.foe.get_position()
	if wisps.make_hit.is_valid():
		var hit: HitInfo = wisps.make_hit.call()
		Hits.circle(wisps, place, _BURST, hit)
		if wisp.foe.is_alive():
			MarkRules.find(wisps).mark_foe(wisp.foe)
	for n in 3:
		var way: Vector3 = Vector3(cos(n * 2.1), 0.0, sin(n * 2.1)) * 0.4
		BlueFire.of(wisps).rise(place + way, 0.75, 1.5, 0.4)
	Sfx.play(&"impact", -16.0)


## Everyone gets one first, those who do not burn yet before the others.
static func _find_target(wisps: BlueWisps, place: Vector3) -> Foe:
	var taken: Dictionary = {}
	for wisp in wisps.hunting:
		if wisp.foe != null:
			taken[wisp.foe.get_key()] = true
	var horde: HordeSim = HordeSim.find(wisps)
	var burn: BurnRules = horde.status.burn
	var best: int = -1
	var best_score: float = INF
	for index in horde.query_circle(place, _REACH):
		var score: float = place.distance_to(horde.agents.positions[index])
		if burn.is_burning(index):
			score += 5.0
		if score < best_score and not taken.has(horde.agents.serials[index]):
			best_score = score
			best = index
	if best != -1:
		return Foe.from_swarm(horde, best)
	return LightningTargets.nearest(wisps, place, _REACH)
