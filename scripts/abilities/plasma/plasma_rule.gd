class_name PlasmaRule
extends TraitRule
## The rule of the Plasma Fusion (Fire + Lightning). Runs while the player
## has the "plasma" trait. See FireRules.
##
## Enemies that are Burning and Shocked are joined by a beam, and anything
## that crosses a beam is cut by it. There are at most 15 beams, and nobody
## is cut more than twice a second. The cuts are side effects: they
## discharge nobody.
##
##   var plasma: PlasmaRule = PlasmaRule.find(self)     null without it
##   plasma.join(foe, other_foe, 1.5)
##   plasma.join(plasma.find_hand, func() -> Vector3: return place, 1.5)
##
## A beam of another piece of the Fusion takes the place of the oldest one
## between enemies. join() returns null when all 15 belong to such pieces.
## While a Grounding Rod stands (`rod`), new beams run to it.

const GROUP: String = "plasma_rule"
const SOURCE: StringName = &"plasma"
const MOST: int = 15
const _REACH: float = 22.0
const _NEAREST: float = 2.0
const _FURTHEST: float = 10.0
const _WEAVE_TICKS: int = 15
const _LINGER: float = 0.6
## An enemy is an end of two beams at most.
const _MOST_PER_ENEMY: int = 2
const _MOST_CANDIDATES: int = 40
const _CUT_EVERY: int = 3
const _CUT_GAP_TICKS: int = 30
const _HALF_WIDTH: float = 0.55
const _DAMAGE: float = 5.0
const _FORCE: float = 1.5
const _MOST_SPARKS: int = 5

var beams: Array[PlasmaBeam] = []
## The Grounding Rod that stands now, or null.
var rod: PlasmaRod
## Cuts since the level began, and those by a spoke.
var cut_count: int = 0
var spoke_cut_count: int = 0

var _view: PlasmaBeamsView
var _tick: int = 0
## The tick each enemy was last cut on, by key.
var _cut_ticks: Dictionary = {}


static func find(node: Node) -> PlasmaRule:
	return node.get_tree().get_first_node_in_group(GROUP) as PlasmaRule


func _enter_tree() -> void:
	add_to_group(GROUP)
	_view = PlasmaBeamsView.new()
	add_child(_view)


## Makes a beam. Returns null if there is no room for it.
func join(first: Variant, second: Variant, seconds: float, kind: PlasmaBeam.Kind = PlasmaBeam.Kind.PIECE) -> PlasmaBeam:
	if beams.size() >= MOST and (kind == PlasmaBeam.Kind.WEB or not _drop_oldest_web()):
		return null
	var beam: PlasmaBeam = PlasmaBeam.new(first, second)
	beam.time_left = seconds
	beam.kind = kind
	beams.append(beam)
	return beam


## Where a beam leaves the player's hand.
func find_hand() -> Vector3:
	var way: Vector3 = player.get_facing_direction()
	return player.global_position + Vector3.UP * 1.15 + way * 0.35 + way.cross(Vector3.UP) * 0.35


## True if the enemy is both Burning and Shocked.
func is_ready(foe: Foe) -> bool:
	if not foe.is_alive():
		return false
	var index: int = foe.get_index()
	if index == -1:
		return foe.get_boss().status.has(Status.Kind.BURNING) and foe.get_boss().status.has(Status.Kind.SHOCKED)
	return horde.status.burn.is_burning(index) and horde.status.shock.is_shocked(index)


func _drop_oldest_web() -> bool:
	for n in beams.size():
		if beams[n].kind == PlasmaBeam.Kind.WEB:
			beams.remove_at(n)
			return true
	return false


func _step(delta: float) -> void:
	_tick += 1
	for n in range(beams.size() - 1, -1, -1):
		beams[n].time_left -= delta
		beams[n].age += delta
		if beams[n].time_left <= 0.0 or not beams[n].refresh():
			beams.remove_at(n)
	if _tick % _WEAVE_TICKS == 0:
		_weave()
	if _tick % _CUT_EVERY == 0:
		_cut_all()
	_view.show_beams(beams)


## Joins each enemy that is ready to the nearest other one.
func _weave() -> void:
	var ready: Array[Foe] = _find_ready()
	var counts: Dictionary = {}
	for beam in beams:
		for end in 2:
			var foe: Foe = beam.get_foe(end)
			if foe != null:
				counts[foe.get_key()] = int(counts.get(foe.get_key(), 0)) + 1
		if beam.kind == PlasmaBeam.Kind.WEB and is_ready(beam.get_foe(0)) and is_ready(beam.get_foe(1)) and beam.from.distance_to(beam.to) <= _FURTHEST:
			beam.time_left = _LINGER
	for foe in ready:
		if beams.size() >= MOST:
			return
		if is_instance_valid(rod):
			if not counts.has(foe.get_key()) and rod.join(foe):
				counts[foe.get_key()] = 1
			continue
		if int(counts.get(foe.get_key(), 0)) >= _MOST_PER_ENEMY:
			continue
		var other: Foe = _find_partner(foe, ready, counts)
		if other == null:
			continue
		join(foe, other, _LINGER, PlasmaBeam.Kind.WEB)
		for key: int in [foe.get_key(), other.get_key()]:
			counts[key] = int(counts.get(key, 0)) + 1


func _find_ready() -> Array[Foe]:
	var ready: Array[Foe] = []
	for enemy in BurnRules.get_burning_bosses(self):
		if enemy.status.has(Status.Kind.SHOCKED) and enemy.get_flat_distance_to(player.global_position) <= _REACH:
			ready.append(Foe.from_boss(enemy))
	for index in horde.status.burn.find_near(player.global_position, _REACH):
		if ready.size() >= _MOST_CANDIDATES:
			break
		if horde.status.shock.is_shocked(index):
			ready.append(Foe.from_swarm(horde, index))
	return ready


func _find_partner(foe: Foe, ready: Array[Foe], counts: Dictionary) -> Foe:
	var here: Vector3 = foe.get_position()
	var best: Foe = null
	var best_distance: float = _FURTHEST
	for other in ready:
		var distance: float = here.distance_to(other.get_position())
		if distance < _NEAREST or distance > best_distance or int(counts.get(other.get_key(), 0)) >= _MOST_PER_ENEMY or _is_joined(foe, other):
			continue
		best = other
		best_distance = distance
	return best


func _is_joined(foe: Foe, other: Foe) -> bool:
	for beam in beams:
		if beam.has_foe(foe.get_key()) and beam.has_foe(other.get_key()):
			return true
	return false


func _cut_all() -> void:
	if _cut_ticks.size() > 600:
		_cut_ticks.clear()
	var hit: HitInfo = null
	var sparks: int = 0
	for beam in beams:
		for foe in LightningTargets.along(self, beam.from, beam.to, _HALF_WIDTH, _find_spared(beam)):
			if hit == null:
				hit = _make_cut()
			_cut_ticks[foe.get_key()] = _tick
			cut_count += 1
			if beam.kind == PlasmaBeam.Kind.SPOKE:
				spoke_cut_count += 1
			foe.strike(hit, (beam.to - beam.from).cross(Vector3.UP).normalized() * signf(randf() - 0.5))
			if sparks < _MOST_SPARKS:
				sparks += 1
				LightningFx.sparks(self, foe.get_position() + Vector3.UP * 1.1)


## Those that this beam cannot cut now: its ends, and whoever was cut a
## moment ago.
func _find_spared(beam: PlasmaBeam) -> Dictionary:
	var spared: Dictionary = {}
	for key: int in _cut_ticks:
		if _tick - int(_cut_ticks[key]) < _CUT_GAP_TICKS:
			spared[key] = true
	for end in 2:
		if beam.get_foe(end) != null:
			spared[beam.get_foe(end).get_key()] = true
	return spared


func _make_cut() -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, _DAMAGE, _FORCE, Schools.School.LIGHTNING)
	hit.source = SOURCE
	hit.is_secondary = true
	return hit
