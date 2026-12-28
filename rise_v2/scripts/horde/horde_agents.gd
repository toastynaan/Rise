class_name HordeAgents
extends RefCounted
## The data for every swarm enemy, stored as plain arrays.
##
## A swarm enemy is not a node. It is one index into these arrays. Enemy
## number 7 has its position in positions[7], its health in healths[7], and
## so on. One loop can then move hundreds of enemies quickly.
##
## Owned by HordeSim. The helper scripts in scripts/horde/ read and write
## the arrays directly.
##
## Removing an enemy moves the last enemy into its place, so indices are
## only stable within one physics tick.

var count: int = 0
var capacity: int = 0

var positions: PackedVector3Array = PackedVector3Array()
## Where each enemy was one tick ago. The renderer blends between the two.
var previous_positions: PackedVector3Array = PackedVector3Array()
var yaws: PackedFloat32Array = PackedFloat32Array()
## A number no other enemy ever has. Indices change, this does not, so use
## it to remember an enemy from one tick to the next. find() turns it back
## into the index.
var serials: PackedInt32Array = PackedInt32Array()
## 0 or less means dead and waiting to be removed.
var healths: PackedFloat32Array = PackedFloat32Array()
## The health each one started with.
var max_healths: PackedFloat32Array = PackedFloat32Array()
var type_ids: PackedInt32Array = PackedInt32Array()
## Copied from the EnemyType so the hot loops do not look it up.
var radii: PackedFloat32Array = PackedFloat32Array()
var speeds: PackedFloat32Array = PackedFloat32Array()
var damages: PackedFloat32Array = PackedFloat32Array()
## Knockback velocity, in m/s. It fades out.
var knock_x: PackedFloat32Array = PackedFloat32Array()
var knock_z: PackedFloat32Array = PackedFloat32Array()
var walk_phases: PackedFloat32Array = PackedFloat32Array()
## Seconds of hit flash left.
var flash_times: PackedFloat32Array = PackedFloat32Array()
## The school of that hit, as its number plus 1. Its paint colours the flash.
var flash_schools: PackedInt32Array = PackedInt32Array()
## Seconds until the enemy may hurt the player again.
var attack_cooldowns: PackedFloat32Array = PackedFloat32Array()
## The last flow-field direction the enemy read.
var flow_x: PackedFloat32Array = PackedFloat32Array()
var flow_z: PackedFloat32Array = PackedFloat32Array()
## The grid cell each enemy is in. Filled by HordeGrid.rebuild().
var cells: PackedInt32Array = PackedInt32Array()
## Status effects. See Status and HordeStatus. `status_flags` has one bit
## per status the enemy has. The times and powers hold Status.COUNT
## entries per enemy: enemy 7's Burning time is at 7 x COUNT + BURNING.
var status_flags: PackedInt32Array = PackedInt32Array()
var status_times: PackedFloat32Array = PackedFloat32Array()
var status_powers: PackedFloat32Array = PackedFloat32Array()
## How long the enemy has burned without a break, in seconds, and what lit
## it. The time stays when the fire goes out: the skin stays charred.
var burn_ages: PackedFloat32Array = PackedFloat32Array()
var burn_sources: Array[StringName] = []
## What the enemy's walking speed is multiplied by: 1 normally, less when
## Chilled, 0 when Frozen.
var slows: PackedFloat32Array = PackedFloat32Array()
## Frost. See IceRules, which owns these. The tick from which it can be
## Frozen again, seconds Chilled without a break, how much ice covers the
## body from 0 to 1, and the same as bits for the shader.
var thaw_ticks: PackedInt32Array = PackedInt32Array()
var chill_ages: PackedFloat32Array = PackedFloat32Array()
var frosts: PackedFloat32Array = PackedFloat32Array()
var ice_looks: PackedInt32Array = PackedInt32Array()
## Soul. See MarkRules, which owns these. Seconds Fading without a break,
## and how the body looks, as bits for the shader.
var fade_times: PackedFloat32Array = PackedFloat32Array()
var soul_looks: PackedInt32Array = PackedInt32Array()
## Lightning. See ShockRules, which owns these. The tick until which it is
## numb, the tick from which it can go numb again, and the share of its
## touch that still hurts while it is.
var numb_ends: PackedInt32Array = PackedInt32Array()
## Until this tick the enemy keeps its direction instead of reading the way
## to the player. See HordeSim.lure().
var lured_ends: PackedInt32Array = PackedInt32Array()
var numb_guards: PackedInt32Array = PackedInt32Array()
var numb_harms: PackedFloat32Array = PackedFloat32Array()
## Seconds it cannot find the player. Below 0: seconds until it can lose
## them again. And the way it wanders meanwhile, as a yaw. See LostEnemies.
var lost_times: PackedFloat32Array = PackedFloat32Array()
var wander_yaws: PackedFloat32Array = PackedFloat32Array()
## Open wounds, from the Blood school. See Wounds.
var wounds: PackedInt32Array = PackedInt32Array()

## What is wrong with the body: limbs lost, on the floor, in the air. One
## bit per HordeBodies.Flag. 0 for a healthy enemy on its feet.
var body_flags: PackedInt32Array = PackedInt32Array()
## The limbs it has lost, one bit per MannequinSpec.Part. The four bits above
## those repeat `openings`, so that the shader can draw them.
var missing: PackedInt32Array = PackedInt32Array()
## Heavy enemies: the sides that have lost their armor.
var openings: PackedInt32Array = PackedInt32Array()
## Set by HordeBodies: what walking speed and damage are multiplied by.
var move_scales: PackedFloat32Array = PackedFloat32Array()
var attack_scales: PackedFloat32Array = PackedFloat32Array()
## Seconds a crawling enemy has left to live.
var felled_times: PackedFloat32Array = PackedFloat32Array()
## Seconds left on its back, and before it can be put there again.
var down_times: PackedFloat32Array = PackedFloat32Array()
var down_guards: PackedFloat32Array = PackedFloat32Array()
## Seconds left held in place, and before it can be held again.
var hold_times: PackedFloat32Array = PackedFloat32Array()
var hold_guards: PackedFloat32Array = PackedFloat32Array()
## Seconds left dragging a dead weight along. See HordeBodies.drag().
var drag_times: PackedFloat32Array = PackedFloat32Array()
## Hanging enemies: how high above the floor.
var hover_heights: PackedFloat32Array = PackedFloat32Array()
## Flying enemies: vertical speed, up is positive.
var fall_speeds: PackedFloat32Array = PackedFloat32Array()
## Flying enemies: damage of the landing.
var impact_damages: PackedFloat32Array = PackedFloat32Array()
## How far the body leans, in radians. PI / 2 is flat on its back and
## -PI / 2 is face down. Flying bodies turn over and over.
var tilts: PackedFloat32Array = PackedFloat32Array()
var spins: PackedFloat32Array = PackedFloat32Array()
## Flying enemies: what threw them, for the damage breakdown.
var impact_sources: Array[StringName] = []
## Flying enemies: how far around the landing others are hurt. 0 for none.
var impact_radii: PackedFloat32Array = PackedFloat32Array()
## Who threw or holds the body, and how it lands. See ForceThrows.Mark.
var throw_marks: PackedInt32Array = PackedInt32Array()
## Enemies on their back: how many others have tripped over them.
var trips: PackedInt32Array = PackedInt32Array()
## Tricks. See HordeTricks, which owns these. What it is doing, seconds until
## the next step, what its walking speed is multiplied by, 1 while it keeps
## its direction, and how far its arm is, from 0 to 1.
var trick_steps: PackedInt32Array = PackedInt32Array()
var trick_waits: PackedFloat32Array = PackedFloat32Array()
var paces: PackedFloat32Array = PackedFloat32Array()
var locks: PackedInt32Array = PackedInt32Array()
var casts: PackedFloat32Array = PackedFloat32Array()
## The health left in its shield. See HordeShields.
var shields: PackedFloat32Array = PackedFloat32Array()

var _next_serial: int = 1
var _index_by_serial: Dictionary = {}


func _init(max_agents: int) -> void:
	capacity = max_agents
	positions.resize(capacity)
	previous_positions.resize(capacity)
	yaws.resize(capacity)
	serials.resize(capacity)
	healths.resize(capacity)
	max_healths.resize(capacity)
	type_ids.resize(capacity)
	radii.resize(capacity)
	speeds.resize(capacity)
	damages.resize(capacity)
	knock_x.resize(capacity)
	knock_z.resize(capacity)
	walk_phases.resize(capacity)
	flash_times.resize(capacity)
	flash_schools.resize(capacity)
	attack_cooldowns.resize(capacity)
	flow_x.resize(capacity)
	flow_z.resize(capacity)
	cells.resize(capacity)
	status_flags.resize(capacity)
	status_times.resize(capacity * Status.COUNT)
	status_powers.resize(capacity * Status.COUNT)
	burn_ages.resize(capacity)
	burn_sources.resize(capacity)
	slows.resize(capacity)
	thaw_ticks.resize(capacity)
	chill_ages.resize(capacity)
	frosts.resize(capacity)
	ice_looks.resize(capacity)
	fade_times.resize(capacity)
	soul_looks.resize(capacity)
	numb_ends.resize(capacity)
	lured_ends.resize(capacity)
	numb_guards.resize(capacity)
	numb_harms.resize(capacity)
	lost_times.resize(capacity)
	wander_yaws.resize(capacity)
	wounds.resize(capacity)
	body_flags.resize(capacity)
	missing.resize(capacity)
	openings.resize(capacity)
	move_scales.resize(capacity)
	attack_scales.resize(capacity)
	felled_times.resize(capacity)
	down_times.resize(capacity)
	down_guards.resize(capacity)
	hold_times.resize(capacity)
	hold_guards.resize(capacity)
	drag_times.resize(capacity)
	hover_heights.resize(capacity)
	fall_speeds.resize(capacity)
	impact_damages.resize(capacity)
	tilts.resize(capacity)
	spins.resize(capacity)
	impact_sources.resize(capacity)
	impact_radii.resize(capacity)
	throw_marks.resize(capacity)
	trips.resize(capacity)
	trick_steps.resize(capacity)
	trick_waits.resize(capacity)
	paces.resize(capacity)
	locks.resize(capacity)
	casts.resize(capacity)
	shields.resize(capacity)


func is_full() -> bool:
	return count >= capacity


## Where the living enemy with this serial is in the arrays now, or -1.
func find(serial: int) -> int:
	var index: int = _index_by_serial.get(serial, -1)
	if index != -1 and healths[index] <= 0.0:
		return -1
	return index


## Adds an enemy and returns its index, or -1 when the store is full.
func add(position: Vector3, type_id: int, type: EnemyType) -> int:
	if is_full():
		return -1
	var index: int = count
	count += 1
	positions[index] = position
	previous_positions[index] = position
	yaws[index] = randf() * TAU
	serials[index] = _next_serial
	_index_by_serial[_next_serial] = index
	_next_serial += 1
	healths[index] = type.max_health
	max_healths[index] = type.max_health
	type_ids[index] = type_id
	radii[index] = type.radius
	speeds[index] = type.speed
	damages[index] = type.contact_damage
	knock_x[index] = 0.0
	knock_z[index] = 0.0
	walk_phases[index] = randf() * TAU
	flash_times[index] = 0.0
	flash_schools[index] = 0
	attack_cooldowns[index] = 0.0
	flow_x[index] = 0.0
	flow_z[index] = 0.0
	cells[index] = 0
	status_flags[index] = 0
	burn_ages[index] = 0.0
	burn_sources[index] = &""
	slows[index] = 1.0
	thaw_ticks[index] = 0
	chill_ages[index] = 0.0
	frosts[index] = 0.0
	ice_looks[index] = 0
	fade_times[index] = 0.0
	soul_looks[index] = 0
	numb_ends[index] = 0
	lured_ends[index] = 0
	numb_guards[index] = 0
	numb_harms[index] = 0.0
	lost_times[index] = 0.0
	wander_yaws[index] = 0.0
	wounds[index] = 0
	body_flags[index] = 0
	missing[index] = 0
	openings[index] = 0
	move_scales[index] = 1.0
	attack_scales[index] = 1.0
	felled_times[index] = 0.0
	down_times[index] = 0.0
	down_guards[index] = 0.0
	hold_times[index] = 0.0
	hold_guards[index] = 0.0
	drag_times[index] = 0.0
	hover_heights[index] = 0.0
	fall_speeds[index] = 0.0
	impact_damages[index] = 0.0
	tilts[index] = 0.0
	spins[index] = 0.0
	impact_sources[index] = &""
	impact_radii[index] = 0.0
	throw_marks[index] = 0
	trips[index] = 0
	trick_steps[index] = 0
	trick_waits[index] = randf_range(0.3, 1.0) * type.trick_gap
	paces[index] = 1.0
	locks[index] = 0
	casts[index] = 0.0
	shields[index] = type.shield_health
	for kind in Status.COUNT:
		status_times[index * Status.COUNT + kind] = 0.0
		status_powers[index * Status.COUNT + kind] = 0.0
	return index


## Removes an enemy by moving the last enemy into its place.
func remove(index: int) -> void:
	var last: int = count - 1
	_index_by_serial.erase(serials[index])
	if index != last:
		serials[index] = serials[last]
		_index_by_serial[serials[last]] = index
		positions[index] = positions[last]
		previous_positions[index] = previous_positions[last]
		yaws[index] = yaws[last]
		healths[index] = healths[last]
		max_healths[index] = max_healths[last]
		type_ids[index] = type_ids[last]
		radii[index] = radii[last]
		speeds[index] = speeds[last]
		damages[index] = damages[last]
		knock_x[index] = knock_x[last]
		knock_z[index] = knock_z[last]
		walk_phases[index] = walk_phases[last]
		flash_times[index] = flash_times[last]
		flash_schools[index] = flash_schools[last]
		attack_cooldowns[index] = attack_cooldowns[last]
		flow_x[index] = flow_x[last]
		flow_z[index] = flow_z[last]
		cells[index] = cells[last]
		status_flags[index] = status_flags[last]
		burn_ages[index] = burn_ages[last]
		burn_sources[index] = burn_sources[last]
		slows[index] = slows[last]
		thaw_ticks[index] = thaw_ticks[last]
		chill_ages[index] = chill_ages[last]
		frosts[index] = frosts[last]
		ice_looks[index] = ice_looks[last]
		fade_times[index] = fade_times[last]
		soul_looks[index] = soul_looks[last]
		numb_ends[index] = numb_ends[last]
		lured_ends[index] = lured_ends[last]
		numb_guards[index] = numb_guards[last]
		numb_harms[index] = numb_harms[last]
		lost_times[index] = lost_times[last]
		wander_yaws[index] = wander_yaws[last]
		wounds[index] = wounds[last]
		body_flags[index] = body_flags[last]
		missing[index] = missing[last]
		openings[index] = openings[last]
		move_scales[index] = move_scales[last]
		attack_scales[index] = attack_scales[last]
		felled_times[index] = felled_times[last]
		down_times[index] = down_times[last]
		down_guards[index] = down_guards[last]
		hold_times[index] = hold_times[last]
		hold_guards[index] = hold_guards[last]
		drag_times[index] = drag_times[last]
		hover_heights[index] = hover_heights[last]
		fall_speeds[index] = fall_speeds[last]
		impact_damages[index] = impact_damages[last]
		tilts[index] = tilts[last]
		spins[index] = spins[last]
		impact_sources[index] = impact_sources[last]
		impact_radii[index] = impact_radii[last]
		throw_marks[index] = throw_marks[last]
		trips[index] = trips[last]
		trick_steps[index] = trick_steps[last]
		trick_waits[index] = trick_waits[last]
		paces[index] = paces[last]
		locks[index] = locks[last]
		casts[index] = casts[last]
		shields[index] = shields[last]
		for kind in Status.COUNT:
			status_times[index * Status.COUNT + kind] = status_times[last * Status.COUNT + kind]
			status_powers[index * Status.COUNT + kind] = status_powers[last * Status.COUNT + kind]
	count = last
