class_name SearingEdgeRule
extends TraitRule
## The rule of the Searing Edge Fusion (Fire + Blade). Every cut leaves a
## glowing line in the air. A second and a half after the first, all of
## them ignite together.
##
## A cut calls one of these with its own HitInfo. Without the Fusion they
## do nothing:
##   SearingEdgeRule.leave(self, from, to, hit)
##   SearingEdgeRule.leave_walls(self, from, to, half_width, hit)
##   SearingEdgeRule.leave_arc(self, center, radius, from_angle, sweep, hit)
## The points are where the line hangs, so give them a height.
##
## At most MOST_LINES hang at once. One flash hurts an enemy through three
## of its lines at most. HangingLinesView draws them.
##
## Traits of the class line:
##   cinder_lines  the lines fall and burn on the floor for two seconds
##   suns_edge     after the flash each line turns a quarter about its middle
##                 and ignites once more

const SOURCE: StringName = &"searing_edge"
const GROUP: StringName = &"searing_edge_rule"
const MOST_LINES: int = 40
const FUSE: float = 1.5
const MOST_TOUCHES: int = 3
## Damage of one line: a fixed part, and a share of the cut that left it.
const _DAMAGE: float = 6.0
const _CUT_SHARE: float = 0.35
const _FORCE: float = 4.0
const _WALL_FORCE: float = 11.0
const _BURN_TIME: float = 3.0
const _BURN_POWER: float = 3.0
const _LINES_PER_TICK: int = 10
const _SHORTEST: float = 0.8
## Nobody further above or below a line than this burns.
const _TALLEST: float = 3.0
const _TURN_TIME: float = 0.45
const _CINDERS_PER_FLASH: int = 14
const _CINDER_GAP: float = 2.2
const _CINDER_TIME: float = 2.0
const _CINDER_SHARE: float = 0.3

## The lines that hang now. Null when there are none.
var hanging: LineVolley
## Every volley, the burning ones too.
var volleys: Array[LineVolley] = []
## Counted for tests.
var flash_count: int = 0

var _view: HangingLinesView
var _cinders_left: int = 0


static func find(source: Node) -> SearingEdgeRule:
	return source.get_tree().get_first_node_in_group(GROUP) as SearingEdgeRule


static func leave(source: Node, from: Vector3, to: Vector3, hit: HitInfo) -> void:
	var rule: SearingEdgeRule = find(source)
	if rule != null and from.distance_to(to) >= _SHORTEST:
		rule._hang(HangingLine.make(from, to), hit)


static func leave_walls(source: Node, from: Vector3, to: Vector3, half_width: float, hit: HitInfo) -> void:
	var rule: SearingEdgeRule = find(source)
	if rule == null or from.distance_to(to) < _SHORTEST:
		return
	var side: Vector3 = (to - from).normalized().cross(Vector3.UP) * half_width
	var line: HangingLine = HangingLine.make(from - side, to - side)
	line.pieces.append(from + side)
	line.pieces.append(to + side)
	line.middle = (from + to) * 0.5
	line.shape = HangingLine.Shape.WALLS
	line.reach = half_width + 0.5
	rule._hang(line, hit)


static func leave_arc(source: Node, center: Vector3, radius: float, from: float, sweep: float, hit: HitInfo) -> void:
	var rule: SearingEdgeRule = find(source)
	if rule != null:
		rule._hang(HangingLine.make_arc(center, radius, from, sweep), hit)


## Hangs a line of any shape. `line.hit` is filled in here.
static func leave_line(source: Node, line: HangingLine, hit: HitInfo) -> void:
	var rule: SearingEdgeRule = find(source)
	if rule != null:
		rule._hang(line, hit)


func _enter_tree() -> void:
	add_to_group(GROUP)
	_view = HangingLinesView.new()
	_view.rule = self
	add_child(_view)


func _on_horde_ready() -> void:
	volleys.clear()
	hanging = null


func get_count() -> int:
	return hanging.lines.size() if hanging != null else 0


## A line that has not ignited and that the way from one point to the other
## crosses. Null when there is none. Lines in `known` do not count.
func find_crossed(from: Vector3, to: Vector3, known: Array[HangingLine]) -> HangingLine:
	if hanging == null:
		return null
	for line in hanging.lines:
		if line not in known and line.is_crossed(from, to):
			return line
	return null


## Signature: ignites a copy of the whole pattern at `place`, a moment from
## now. With nothing hanging it is a single cross. Returns how many lines.
func stamp(place: Vector3, way: Vector3, size: float, hit: HitInfo, delay: float) -> int:
	var volley: LineVolley = LineVolley.new(delay)
	if get_count() == 0:
		for turn: float in [PI * 0.25, -PI * 0.25]:
			var arm: Vector3 = way.rotated(Vector3.UP, turn) * 2.6 * size
			volley.lines.append(HangingLine.make(place - arm + Vector3.UP, place + arm + Vector3.UP))
	else:
		var pivot: Vector3 = _get_floor_middle()
		for line in hanging.lines:
			volley.lines.append(line.copy_to(pivot, place, 0.0, size))
	for line in volley.lines:
		line.hit = hit
		if line.shape == HangingLine.Shape.LINE:
			line.reach *= 1.3
		elif line.shape == HangingLine.Shape.WALLS:
			line.reach *= size
	volleys.append(volley)
	return volley.lines.size()


## The middle of the pattern, on the floor.
func _get_floor_middle() -> Vector3:
	var middle: Vector3 = Vector3.ZERO
	for line in hanging.lines:
		middle += line.middle
	middle /= hanging.lines.size()
	middle.y = horde.nav.height_at(middle)
	return middle


func _hang(line: HangingLine, cut: HitInfo) -> void:
	if horde == null:
		return
	if hanging == null:
		hanging = LineVolley.new(FUSE)
		hanging.is_first = true
		volleys.append(hanging)
	elif hanging.lines.size() >= MOST_LINES:
		hanging.lines.remove_at(0)
	line.hit = _make_hit(cut)
	hanging.lines.append(line)


func _make_hit(cut: HitInfo) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, _FORCE, Schools.School.FIRE)
	hit.damage += cut.damage * _CUT_SHARE
	hit.source = SOURCE
	hit.is_secondary = true
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	return hit


func _step(delta: float) -> void:
	for n in range(volleys.size() - 1, -1, -1):
		var volley: LineVolley = volleys[n]
		for line in volley.lines:
			line.age += delta
		if not volley.is_lit():
			volley.fuse -= delta
			_turn(volley)
			if volley.is_lit():
				_start_flash(volley)
			continue
		var last: int = mini(volley.lit + _LINES_PER_TICK, volley.lines.size())
		while volley.lit < last:
			_ignite(volley.lines[volley.lit], volley)
			volley.lit += 1
		if volley.lit >= volley.lines.size():
			volleys.remove_at(n)
			if volley.is_first and player.traits.has(&"suns_edge"):
				_start_turn(volley)


func _start_flash(volley: LineVolley) -> void:
	flash_count += 1
	if volley == hanging:
		hanging = null
		_cinders_left = _CINDERS_PER_FLASH if player.traits.has(&"cinder_lines") else 0
	var weight: float = clampf(volley.lines.size() / 12.0, 0.15, 1.0)
	GameEvents.camera_shake_requested.emit(0.12 + 0.2 * weight)
	Sfx.play(&"blast", -12.0 + 8.0 * weight)


func _ignite(line: HangingLine, volley: LineVolley) -> void:
	_view.flash(line)
	match line.shape:
		HangingLine.Shape.RING:
			_burn_near(line.middle, line.middle, line.ring_radius + 0.5, line, volley)
		HangingLine.Shape.WALLS:
			var from: Vector3 = (line.pieces[0] + line.pieces[2]) * 0.5
			var to: Vector3 = (line.pieces[1] + line.pieces[3]) * 0.5
			_burn_near(from, to, line.reach, line, volley)
		_:
			for n in line.get_piece_count():
				_burn_near(line.pieces[n * 2], line.pieces[n * 2 + 1], line.reach, line, volley)
	if volley.is_first and _cinders_left > 0:
		_drop_cinders(line)


## Burns who stands close to one piece of a line. An enemy close to two
## pieces of the same line burns once.
func _burn_near(from: Vector3, to: Vector3, reach: float, line: HangingLine, volley: LineVolley) -> void:
	var middle: Vector3 = (from + to) * 0.5
	var agents: HordeAgents = horde.agents
	for index in horde.query_circle(middle, from.distance_to(to) * 0.5 + reach):
		var place: Vector3 = agents.positions[index]
		if absf(place.y + 1.0 - middle.y) > _TALLEST or Hits.distance_to_line(place, from, to) > reach:
			continue
		if _count_touch(volley, agents.serials[index], line):
			horde.damage_agent(index, line.hit, _get_push(place, from, to, line))
	for enemy in Hits.get_big_enemies(self):
		if Hits.distance_to_line(enemy.global_position, from, to) <= reach + enemy.radius and _count_touch(volley, -enemy.get_instance_id(), line):
			enemy.take_hit(line.hit, _get_push(enemy.global_position, from, to, line))
	HellfireRule.touch(self, middle, minf(reach, 2.0))


## False if this line has hurt the enemy already, or three others have.
func _count_touch(volley: LineVolley, key: int, line: HangingLine) -> bool:
	var by: Array = volley.touched.get_or_add(key, [])
	if by.size() >= MOST_TOUCHES or line in by:
		return false
	by.append(line)
	return true


## A line pushes away from itself. Closing walls push in.
func _get_push(place: Vector3, from: Vector3, to: Vector3, line: HangingLine) -> Vector3:
	var side: Vector3 = (to - from).cross(Vector3.UP).normalized()
	if side == Vector3.ZERO:
		return (place - from).slide(Vector3.UP).normalized()
	var push: Vector3 = side * signf(side.dot(place - from) + 0.001)
	return -push if line.shape == HangingLine.Shape.WALLS else push


## Cinder Blademaster. The line drops to the floor and burns on.
func _drop_cinders(line: HangingLine) -> void:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE * _CINDER_SHARE, 0.0, Schools.School.FIRE)
	hit.source = &"cinder_lines"
	hit.is_secondary = true
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	var next: float = 0.0
	var gone: float = 0.0
	for n in line.get_piece_count():
		var from: Vector3 = line.pieces[n * 2]
		var to: Vector3 = line.pieces[n * 2 + 1]
		var length: float = from.distance_to(to)
		while next <= gone + length and _cinders_left > 0:
			var place: Vector3 = from.lerp(to, (next - gone) / maxf(length, 0.01))
			next += _CINDER_GAP
			if horde.nav.is_walkable_at(place):
				_cinders_left -= 1
				FirePatches.light(self, place, 1.15, _CINDER_TIME, hit)
		gone += length


## The Sun's Edge. The same lines, on their way to a quarter turn.
func _start_turn(spent: LineVolley) -> void:
	var volley: LineVolley = LineVolley.new(_TURN_TIME)
	for line in spent.lines:
		if line.shape != HangingLine.Shape.RING:
			volley.turns_from.append(line)
	if volley.turns_from.is_empty():
		return
	volleys.append(volley)
	_turn(volley)


func _turn(volley: LineVolley) -> void:
	if volley.turns_from.is_empty():
		return
	var angle: float = PI * 0.5 * ease(volley.get_heat(), -2.2)
	volley.lines.clear()
	for line in volley.turns_from:
		var turned: HangingLine = line.copy_to(line.middle, line.middle, angle, 1.0)
		turned.age = 1.0
		volley.lines.append(turned)
