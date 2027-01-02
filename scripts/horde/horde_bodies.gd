class_name HordeBodies
extends RefCounted
## What happens to the bodies of swarm enemies that are still alive.
##
##   Maimed    A cut that leaves a normal enemy under 70% health takes an
##             arm: it hits half as hard. Under 40% it takes a leg.
##   Felled    An enemy without a leg crawls at a third of its speed and
##             dies by itself after ten seconds. Every Felled enemy is
##             also Maimed.
##   Flying    Thrown through the air. It cannot act. Where it lands it is
##             hurt, and so is what it lands on. Every wall it is driven
##             into hurts it again.
##   Down      On its back for a while after a landing ("Staggered").
##   Hanging   Held in the air by something. It drops when that ends.
##   Held      Cannot leave its place: grappled, pinned or caught.
##   Dragging  Hauls the bones of a dead skeleton along at half speed.
##   Weighed   Made heavy by Gravity Area, and slower for it.
##
##   Standing  Already dead (no health), but kept on its feet for a moment
##             so that it blocks the way. See stand().
##
## Heavy enemies keep their limbs. They are only pushed, not thrown, and
## are put on their back for a moment. A cut opens their armor instead: the
## side that was cut under 70% health, the opposite one under 40%. See
## ArmorSides.
##
## The Force school's own rules for thrown bodies are in ForceThrows
## (`horde.bodies.force`).
##
## Owned by HordeSim (`horde.bodies`). The state is stored in HordeAgents.
## HordeSteering moves the bodies and reports landings, and the renderer
## draws the missing limbs and the lean.

## An enemy lost a limb. `felled` is true when it was a leg.
signal maimed(index: int, felled: bool)
## A flying enemy met the floor or a wall. It may already be dead.
## A body that was kept standing falls. `direction` is the way it falls.
signal toppled(position: Vector3, direction: Vector3)
signal landed(index: int, position: Vector3, speed: float, at_wall: bool)

enum Flag {
	MAIMED = 1,
	FELLED = 2,
	FLYING = 4,
	DOWN = 8,
	HANGING = 16,
	HELD = 32,
	## Still getting up. Only the lean is left to put right.
	LEANING = 64,
	STANDING = 128,
	DRAGGING = 512,
	WEIGHED = 1024,
	## Any state in which the enemy cannot act. For tests of `body_flags`.
	HELPLESS = 4 | 8 | 16 | 128,
}

const CRAWL_SPEED: float = 0.33
const MAIMED_DAMAGE: float = 0.5
const DRAG_SPEED: float = 0.5
const _FELLED_TIME: float = 10.0
const _DOWN_TIME: float = 1.5
const _DOWN_GUARD: float = 3.0
const _HEAVY_DOWN_TIME: float = 0.5
const _HEAVY_DOWN_GUARD: float = 4.0
## A heavy enemy is only put down by a throw at least this fast, in m/s.
const _HEAVY_THROW_SPEED: float = 14.0
## An enemy that is already down flies this much faster, which is twice as
## far.
const _DOWN_THROW_SCALE: float = 1.41
## Heavy bodies land this many times as hard.
const HEAVY_IMPACT: float = 3.0
const _SPLASH_RADIUS: float = 1.3
## Reach of the landing of an armored body, and how hard it hits a wall.
const _HARD_RADIUS: float = 2.0
const _HARD_WALL_FORCE: float = 18.0
## The most landings that hurt their neighbours in one tick.
const _MAX_SPLASHES: int = 24
const _LEAN_SPEED: float = 9.0
const _STAND_TIME: float = 1.0
const _MAX_STANDING: int = 20
## Speed a standing body falls over with, in m/s.
const _TOPPLE_SPEED: float = 5.0
const _TRIP_TIME: float = 0.5
const _TRIP_GUARD: float = 2.5
const _TRIP_LEAN: float = -0.9

## Shares of full health under which a cut takes an arm and a leg.
var arm_below: float = 0.7
var leg_below: float = 0.4
## The same for an enemy that carries a status.
var status_arm_below: float = 0.7
var status_leg_below: float = 0.4
## How many bodies may be kept standing. 0 turns the rule off.
var standing_limit: int = 0
## True when any cut on an already Maimed enemy takes its leg.
var cuts_fell_maimed: bool = false
## Takes limbs from enemies cut from two sides. Null without the Deathblade
## Fusion.
var two_sides: TwoSides

## The Force school's throws, and the passives that change them.
var force: ForceThrows

var _sim: HordeSim
var _gore: DeathDirector
## The hit and direction that killed each standing body, by serial.
var _standing: Dictionary = {}
var _standing_now: PackedInt32Array = PackedInt32Array()
## Seconds left and the pace that is left, for each enemy made heavy, by serial.
var _weights: Dictionary = {}


func _init(sim: HordeSim) -> void:
	_sim = sim
	force = ForceThrows.new(sim, self)


func has(index: int, flag: Flag) -> bool:
	return _sim.agents.body_flags[index] & flag != 0


## Takes limbs off after a cut the enemy survived.
func cut(index: int, hit: HitInfo, direction: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var share: float = agents.healths[index] / maxf(agents.max_healths[index], 1.0)
	if _sim.is_agent_heavy(index):
		_open_armor(index, hit, direction, share)
		return
	if two_sides != null:
		two_sides.note(index, hit, direction)
	var arm_line: float = arm_below
	var leg_line: float = leg_below
	if agents.status_flags[index] != 0 or agents.body_flags[index] & Flag.DOWN:
		arm_line = status_arm_below
		leg_line = status_leg_below
	if cuts_fell_maimed and has(index, Flag.MAIMED):
		fell(index, direction)
	if share < arm_line or hit.takes_arm:
		maim(index, direction)
	if share < leg_line or hit.takes_leg:
		fell(index, direction)


## Takes an arm. Does nothing to an enemy that has already lost one.
func maim(index: int, direction: Vector3 = Vector3.ZERO) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.body_flags[index] & Flag.MAIMED or _sim.is_agent_heavy(index):
		return
	_add_flag(index, Flag.MAIMED)
	_lose(index, [MannequinSpec.Part.ARM_LEFT, MannequinSpec.Part.ARM_RIGHT].pick_random(), direction)
	maimed.emit(index, false)


## Takes a leg, and an arm if it still has both.
func fell(index: int, direction: Vector3 = Vector3.ZERO) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.body_flags[index] & Flag.FELLED or _sim.is_agent_heavy(index):
		return
	maim(index, direction)
	_add_flag(index, Flag.FELLED)
	agents.felled_times[index] = _FELLED_TIME
	_lose(index, [MannequinSpec.Part.LEG_LEFT, MannequinSpec.Part.LEG_RIGHT].pick_random(), direction)
	maimed.emit(index, true)


## What a cut's damage on a heavy enemy is multiplied by.
func get_opening_scale(index: int, hit: HitInfo, direction: Vector3) -> float:
	var agents: HordeAgents = _sim.agents
	if hit.finds_gap or ArmorSides.is_open(agents.openings[index], direction, agents.yaws[index]):
		return ArmorSides.OPEN_DAMAGE
	return 1.0


## Keeps an enemy that has just been killed on its feet for a moment.
## Returns false if it must fall at once.
func stand(index: int, hit: HitInfo, direction: Vector3) -> bool:
	var agents: HordeAgents = _sim.agents
	if _standing.size() >= mini(standing_limit, _MAX_STANDING) or _sim.is_agent_heavy(index):
		return false
	agents.healths[index] = 0.0
	_remove_flag(index, Flag.FELLED | Flag.DOWN | Flag.HELD)
	_add_flag(index, Flag.STANDING)
	agents.felled_times[index] = _STAND_TIME
	_standing[agents.serials[index]] = [hit, direction]
	return true


## Makes a walking enemy stumble and stop. Each one trips again only after
## a few seconds. Returns false if it kept its feet.
func trip(index: int) -> bool:
	var agents: HordeAgents = _sim.agents
	if agents.body_flags[index] & (Flag.HELPLESS | Flag.FELLED | Flag.HELD) or _sim.is_agent_heavy(index):
		return false
	if not hold(index, _TRIP_TIME, _TRIP_GUARD):
		return false
	agents.tilts[index] = _TRIP_LEAN
	return true


## Throws an enemy through the air. `impact` is the damage of its landing.
func throw(index: int, velocity: Vector3, impact: float = 0.0, source: StringName = &"") -> void:
	var agents: HordeAgents = _sim.agents
	if agents.healths[index] <= 0.0 or agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
		return
	# A body without its soul stays where it stands.
	if force.souls != null and force.souls.is_empty(agents.serials[index]):
		return
	if _sim.is_agent_heavy(index):
		agents.knock_x[index] = velocity.x * 0.5
		agents.knock_z[index] = velocity.z * 0.5
		agents.impact_damages[index] = impact
		agents.impact_sources[index] = source
		agents.impact_radii[index] = _SPLASH_RADIUS
		if velocity.length() >= _HEAVY_THROW_SPEED:
			put_down(index)
		return
	toss(index, velocity, impact, source)


## The same, for heavy enemies too. Only something that may lift a heavy
## enemy calls this.
func toss(index: int, velocity: Vector3, impact: float = 0.0, source: StringName = &"") -> void:
	var agents: HordeAgents = _sim.agents
	if agents.body_flags[index] & Flag.DOWN:
		velocity *= _DOWN_THROW_SCALE
	_remove_flag(index, Flag.HANGING | Flag.HELD | Flag.DOWN)
	_add_flag(index, Flag.FLYING)
	agents.knock_x[index] = velocity.x
	agents.knock_z[index] = velocity.z
	agents.fall_speeds[index] = maxf(velocity.y, 1.0)
	_load(index, impact, source)
	agents.spins[index] = randf_range(5.0, 11.0) * signf(randf() - 0.5)


## Puts an enemy on its back. Returns false if it was there too recently.
func put_down(index: int, seconds: float = _DOWN_TIME) -> bool:
	var agents: HordeAgents = _sim.agents
	if agents.down_guards[index] > 0.0:
		return false
	var guard: float = _DOWN_GUARD
	if _sim.is_agent_heavy(index):
		seconds = minf(seconds, _HEAVY_DOWN_TIME)
		guard = _HEAVY_DOWN_GUARD
	agents.down_times[index] = seconds
	agents.down_guards[index] = seconds + guard
	agents.trips[index] = 0
	_add_flag(index, Flag.DOWN)
	return true


## Lifts an enemy off the floor for a time. It drops when the time is up.
func hang(index: int, height: float, seconds: float, impact: float = 0.0, source: StringName = &"") -> void:
	var agents: HordeAgents = _sim.agents
	_remove_flag(index, Flag.FLYING | Flag.DOWN)
	_add_flag(index, Flag.HANGING)
	agents.hover_heights[index] = height
	agents.hold_times[index] = seconds
	_load(index, impact, source)
	agents.knock_x[index] = 0.0
	agents.knock_z[index] = 0.0
	agents.fall_speeds[index] = 0.0
	agents.spins[index] = randf_range(-2.0, 2.0)


## Moves an enemy through the air toward `to` at up to `speed` m/s, heavy
## or not. Call it every tick. While it is carried nothing else can throw
## it. It drops shortly after the last call.
func carry(index: int, to: Vector3, speed: float) -> void:
	var agents: HordeAgents = _sim.agents
	var place: Vector3 = agents.positions[index]
	if agents.body_flags[index] & Flag.HANGING == 0:
		hang(index, 1.0, 1.0)
	agents.throw_marks[index] |= ForceThrows.Mark.CARRIED
	agents.hold_times[index] = 0.25
	agents.hover_heights[index] = maxf(to.y - _sim.nav.height_at(place), 0.0)
	var pace: Vector3 = Vector3(to.x - place.x, 0.0, to.z - place.z) * Engine.physics_ticks_per_second
	pace = pace.limit_length(speed)
	agents.knock_x[index] = pace.x
	agents.knock_z[index] = pace.z


## Lets a carried enemy fall straight down in this tick.
func let_go(index: int) -> void:
	_sim.agents.hold_times[index] = 0.0
	_sim.agents.knock_x[index] = 0.0
	_sim.agents.knock_z[index] = 0.0


## Stands an enemy that was in the air on the floor below it, at once.
func set_on_floor(index: int) -> void:
	var agents: HordeAgents = _sim.agents
	_remove_flag(index, Flag.FLYING | Flag.HANGING | Flag.HELD)
	agents.throw_marks[index] &= ~ForceThrows.Mark.CARRIED
	agents.positions[index].y = _sim.nav.height_at(agents.positions[index])
	agents.fall_speeds[index] = 0.0
	agents.spins[index] = 0.0
	agents.tilts[index] = 0.0


## Keeps an enemy where it stands. It cannot be held again until `guard`
## seconds after it is let go. Returns false if it cannot be held now.
func hold(index: int, seconds: float, guard: float = 3.0) -> bool:
	var agents: HordeAgents = _sim.agents
	if agents.hold_guards[index] > 0.0 or agents.body_flags[index] & (Flag.FLYING | Flag.HANGING):
		return false
	agents.hold_times[index] = seconds
	agents.hold_guards[index] = seconds + guard
	_add_flag(index, Flag.HELD)
	return true


## Slows an enemy for a time by something it has to pull along.
func drag(index: int, seconds: float) -> void:
	_sim.agents.drag_times[index] = maxf(_sim.agents.drag_times[index], seconds)
	_add_flag(index, Flag.DRAGGING)


## Makes an enemy heavy for a time. `pace` is the share of its speed that is left. A
## big one loses half as much.
func weigh_down(index: int, seconds: float, pace: float) -> void:
	if _sim.is_agent_heavy(index):
		pace = lerpf(pace, 1.0, 0.5)
	_weights[_sim.agents.serials[index]] = Vector2(seconds, pace)
	_add_flag(index, Flag.WEIGHED)


func _step_weights(delta: float) -> void:
	for serial: int in _weights.keys():
		_weights[serial].x -= delta
		var index: int = _sim.agents.find(serial)
		if index != -1 and _weights[serial].x > 0.0:
			continue
		_weights.erase(serial)
		if index != -1:
			_remove_flag(index, Flag.WEIGHED)


## Runs the timers and works out what each enemy can still do.
func step(delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	var flags: PackedInt32Array = agents.body_flags
	var bled_out: PackedInt32Array = PackedInt32Array()
	_standing_now.clear()
	force.step(delta)
	_step_weights(delta)
	for i in agents.count:
		if agents.down_guards[i] > 0.0:
			agents.down_guards[i] -= delta
		if agents.hold_guards[i] > 0.0:
			agents.hold_guards[i] -= delta
		if flags[i] == 0:
			continue
		if flags[i] & Flag.DOWN:
			agents.down_times[i] -= delta
			if agents.down_times[i] <= 0.0:
				_remove_flag(i, Flag.DOWN)
		if flags[i] & (Flag.HANGING | Flag.HELD):
			agents.hold_times[i] -= delta
			if agents.hold_times[i] <= 0.0:
				if flags[i] & Flag.HANGING:
					_add_flag(i, Flag.FLYING)
				_remove_flag(i, Flag.HANGING | Flag.HELD)
				agents.throw_marks[i] &= ~ForceThrows.Mark.CARRIED
		if flags[i] & Flag.DRAGGING:
			agents.drag_times[i] -= delta
			if agents.drag_times[i] <= 0.0:
				_remove_flag(i, Flag.DRAGGING)
		if flags[i] & Flag.FELLED:
			agents.felled_times[i] -= delta
			if agents.felled_times[i] <= 0.0 and agents.healths[i] > 0.0:
				bled_out.append(i)
		if flags[i] & Flag.STANDING:
			agents.felled_times[i] -= delta
			if agents.felled_times[i] <= 0.0:
				_topple(i)
				continue
			_standing_now.append(i)
		_refresh(i)
		_lean(i, delta)
	for index in bled_out:
		var death: HitInfo = HitInfo.new()
		death.damage = agents.max_healths[index]
		death.is_secondary = true
		death.source = &"bled_out"
		_sim.damage_agent(index, death, Vector3.ZERO)


## Settles the landings of the step that has just been taken.
func settle(steering: HordeSteering) -> void:
	var agents: HordeAgents = _sim.agents
	# The crowd cannot push a standing body aside.
	for index in _standing_now:
		agents.positions[index] = agents.previous_positions[index]
	var splashes: int = 0
	for n in steering.wall_hits.size():
		var index: int = steering.wall_hits[n]
		# A body that is being carried is only scraped along the wall.
		if agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
			continue
		splashes += _strike(index, steering.wall_speeds[n], true, splashes < _MAX_SPLASHES)
	for index in steering.landings:
		# The wall it hit in the same step may have caught it.
		if agents.body_flags[index] & Flag.FLYING == 0:
			continue
		var speed: float = -agents.fall_speeds[index]
		splashes += _strike(index, speed, false, splashes < _MAX_SPLASHES)
		_remove_flag(index, Flag.FLYING)
		agents.knock_x[index] *= 0.35
		agents.knock_z[index] *= 0.35
		agents.fall_speeds[index] = 0.0
		agents.impact_damages[index] = 0.0
		if agents.healths[index] > 0.0:
			put_down(index)
			_refresh(index)


## A body meets something hard. Returns 1 if it hurt its neighbours.
func _strike(index: int, speed: float, at_wall: bool, may_splash: bool) -> int:
	var agents: HordeAgents = _sim.agents
	var place: Vector3 = agents.positions[index]
	var damage: float = agents.impact_damages[index]
	var result: int = 0
	var radius: float = agents.impact_radii[index]
	# An armored body, or one that lands like it, knocks others down.
	var is_hard: bool = _sim.is_agent_heavy(index) or agents.throw_marks[index] & ForceThrows.Mark.LOADED != 0
	if damage > 0.0:
		var hit: HitInfo = HitInfo.new()
		hit.damage = damage
		if is_hard:
			hit.damage *= HEAVY_IMPACT
			radius = maxf(radius, _HARD_RADIUS)
		hit.is_secondary = true
		hit.source = agents.impact_sources[index]
		hit.force = 3.0
		if force.rules.slices:
			hit.kind = HitInfo.Kind.CUT
			hit.cut_height = SliceRules.random_cut_height()
		if may_splash and radius > 0.0:
			result = 1
			for other in _sim.query_circle(place, radius):
				if other != index and (not force.rules.slices or force.flight.may_cut(index, agents.serials[other])):
					var away: Vector3 = agents.positions[other] - place
					away.y = 0.0
					_sim.damage_agent(other, hit, away.normalized())
					if agents.healths[other] > 0.0 and (is_hard or agents.throw_marks[index] & ForceThrows.Mark.KNOCKS_DOWN):
						put_down(other)
			for enemy in Hits.get_big_enemies(_sim):
				if enemy.get_flat_distance_to(place) <= radius + enemy.radius and (not force.rules.slices or force.flight.may_cut(index, -enemy.get_instance_id())):
					enemy.take_hit(hit, Vector3.ZERO)
		_sim.damage_agent(index, hit, Vector3.ZERO)
	if at_wall and is_hard:
		Destruction.blast(_sim.get_tree(), place, _HARD_RADIUS, maxf(speed, _HARD_WALL_FORCE))
	if at_wall and speed > 9.0:
		_find_gore()
		if _gore != null:
			_gore.show_wall_hit(place, Vector3(agents.knock_x[index], 0.0, agents.knock_z[index]))
	if at_wall:
		force.meet_wall(index)
	landed.emit(index, place, speed, at_wall)
	return result


## Notes what the next landing does. The marks of an earlier throw go.
func _load(index: int, impact: float, source: StringName) -> void:
	var agents: HordeAgents = _sim.agents
	agents.impact_damages[index] = impact
	agents.impact_sources[index] = source
	agents.impact_radii[index] = _SPLASH_RADIUS
	agents.throw_marks[index] = 0


## Call after something else has changed its walking speed.
func refresh(index: int) -> void:
	_refresh(index)


## Works out how fast the enemy may walk and how hard it hits.
func _refresh(index: int) -> void:
	var agents: HordeAgents = _sim.agents
	var flags: int = agents.body_flags[index]
	var pace: float = 1.0
	var harm: float = 1.0
	if flags & Flag.MAIMED:
		harm = MAIMED_DAMAGE
	if flags & Flag.FELLED:
		pace = CRAWL_SPEED
	if flags & Flag.DRAGGING:
		pace *= DRAG_SPEED
	if flags & Flag.WEIGHED:
		pace *= _weights.get(agents.serials[index], Vector2.ONE).y
	if flags & (Flag.HELPLESS | Flag.HELD):
		pace = 0.0
		harm = 0.0
	agents.move_scales[index] = pace
	agents.attack_scales[index] = harm


## Turns the body toward the lean its state asks for.
func _lean(index: int, delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	var flags: int = agents.body_flags[index]
	if flags & (Flag.FLYING | Flag.HANGING):
		agents.tilts[index] = wrapf(agents.tilts[index] + agents.spins[index] * delta, -PI, PI)
		return
	var goal: float = 0.0
	if flags & Flag.FELLED:
		goal = -PI * 0.5
	elif flags & Flag.DOWN:
		goal = PI * 0.5
	var lean: float = lerp_angle(agents.tilts[index], goal, 1.0 - exp(-_LEAN_SPEED * delta))
	if goal == 0.0 and absf(lean) < 0.02:
		lean = 0.0
		_remove_flag(index, Flag.LEANING)
	agents.tilts[index] = lean


func _add_flag(index: int, flag: int) -> void:
	_sim.agents.body_flags[index] |= flag | Flag.LEANING
	_refresh(index)


func _remove_flag(index: int, flag: int) -> void:
	_sim.agents.body_flags[index] &= ~flag
	_refresh(index)


## Opens the armor of a heavy enemy after a cut it survived.
func _open_armor(index: int, hit: HitInfo, direction: Vector3, share: float) -> void:
	var agents: HordeAgents = _sim.agents
	var before: int = agents.openings[index]
	var after: int = ArmorSides.open(before, hit, direction, agents.yaws[index], share)
	if after == before:
		return
	agents.openings[index] = after
	agents.missing[index] |= after << MannequinSpec.PART_COUNT
	var type: EnemyType = _sim.enemy_types[agents.type_ids[index]]
	ArmorShards.burst(Level.of(_sim), agents.positions[index] + Vector3.UP * type.body_scale * 1.2, -direction, type.body_scale)


## A standing body falls, away from the player.
func _topple(index: int) -> void:
	var agents: HordeAgents = _sim.agents
	var serial: int = agents.serials[index]
	var killer: Array = _standing.get(serial, [HitInfo.new(), Vector3.FORWARD])
	_standing.erase(serial)
	agents.body_flags[index] = 0
	var hit: HitInfo = killer[0]
	var direction: Vector3 = killer[1]
	var player: PlayerController = PlayerController.find(_sim)
	if player != null:
		direction = agents.positions[index] - player.global_position
		direction.y = 0.0
		direction = direction.normalized()
	hit.force = maxf(hit.force, _TOPPLE_SPEED)
	_sim.finish_agent(index, hit, direction)
	toppled.emit(agents.positions[index], direction)


## Removes one limb and throws it away from the cut.
func _lose(index: int, part: int, direction: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	agents.missing[index] |= 1 << part
	_find_gore()
	if _gore == null:
		return
	var type: EnemyType = _sim.enemy_types[agents.type_ids[index]]
	var limb: DeathInfo = DeathInfo.new()
	limb.position = agents.positions[index]
	limb.yaw = agents.yaws[index]
	limb.body_scale = type.body_scale
	limb.tint = type.tint
	limb.type = type
	limb.velocity = direction * randf_range(2.0, 5.0) + Vector3(randf_range(-2.0, 2.0), randf_range(3.0, 6.0), randf_range(-2.0, 2.0))
	_gore.show_lost_limb(limb, part)


func _find_gore() -> void:
	if _gore == null:
		_gore = DeathDirector.find(_sim)
