class_name HordeSteering
extends RefCounted
## Moves every enemy one physics tick.
##
## For each enemy, in order:
##   1. Pick a direction: straight at the player when close, otherwise
##      follow the flow field.
##      One that has lost the player wanders instead. See LostEnemies.
##   2. If it is touching the player, stop and hurt the player.
##   3. Add knockback and the push from HordeSeparation.
##   4. Move, one axis at a time, and refuse to enter walls. A low ledge in
##      the way is climbed.
##   5. Settle the height onto the floor, turn to face the movement, and
##      advance the walk animation.
##
## An enemy in the air (see HordeBodies) does not walk. It keeps its speed,
## falls, and is written down in `landings` when it meets the floor and in
## `wall_hits` when it meets a wall. HordeBodies settles both.
##
## Owned by HordeSim. The numbers below are plain variables, because this
## is not a node and so cannot export them. Change them in this file.
## HordeSim sets `speed_scale` each tick from the raid's pacing.

enum { _BLOCKED, _OPEN, _CLIMB }

## An enemy re-reads the flow field once every this many ticks.
const _FLOW_REFRESH_TICKS: int = 6
const _WALK_STRIDE: float = 2.6
const _PLAYER_HEIGHT_REACH: float = 1.4
## An enemy pushed into a wall faster than this slams into it, in m/s.
const _SLAM_SPEED: float = 7.0
## An enemy pushed faster than this, in m/s, goes over the bank of a river.
const _FALL_IN_SPEED: float = 4.0
## The feet follow a slope exactly while they are this close to it.
const _FOLLOW_WITHIN: float = 0.35
const IN_AIR: int = HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING

## Closer than this, enemies walk straight at the player.
var direct_range: float = 5.0
## Share of an overlap that is fixed each tick. Lower is softer.
var separation_strength: float = 0.5
var knockback_friction: float = 5.0
var climb_speed: float = 3.0
var rise_speed: float = 6.0
var fall_speed: float = 14.0
var turn_speed: float = 10.0
var player_radius: float = 0.45
## How much further than touching an enemy can hit from.
var attack_reach: float = 0.3
var attack_interval: float = 0.8
## Multiplies every enemy's walking speed. The run director raises it
## during the core breach.
var speed_scale: float = 1.0

## What the damage of an enemy that carries any state is multiplied by.
## Smother lowers it.
var state_damage_scale: float = 1.0

## Damage dealt to the player during the last step: the single hardest
## hit of the enemies that attacked. Hits do not add up within a step.
var player_damage: float = 0.0
## True while enemies wind up before they strike. Then they do no harm by
## touch. Those that could strike in this step are listed in `strikers`. See
## HordeStrikes, which sets it.
var winds_up: bool = false
var strikers: PackedInt32Array = PackedInt32Array()
## Enemies that met the floor or a wall in the last step, and how fast.
var landings: PackedInt32Array = PackedInt32Array()
var wall_hits: PackedInt32Array = PackedInt32Array()
var wall_speeds: PackedFloat32Array = PackedFloat32Array()
## Where the swarm believes the player stands. Null means where they are.
var decoy: Variant = null

var _nav: NavGrid
var _tick: int = 0


func _init(nav: NavGrid) -> void:
	_nav = nav


func step(agents: HordeAgents, flow: FlowField, separation: HordeSeparation, player: Vector3, delta: float) -> void:
	var pace: float = speed_scale
	_tick += 1
	player_damage = 0.0
	strikers.clear()
	landings.clear()
	wall_hits.clear()
	wall_speeds.clear()
	if decoy != null:
		player = decoy
	var positions: PackedVector3Array = agents.positions
	var previous: PackedVector3Array = agents.previous_positions
	var cells: PackedInt32Array = agents.cells
	var radii: PackedFloat32Array = agents.radii
	var speeds: PackedFloat32Array = agents.speeds
	var slows: PackedFloat32Array = agents.slows
	var body_flags: PackedInt32Array = agents.body_flags
	var move_scales: PackedFloat32Array = agents.move_scales
	var attack_scales: PackedFloat32Array = agents.attack_scales
	var falls: PackedFloat32Array = agents.fall_speeds
	var cooldowns: PackedFloat32Array = agents.attack_cooldowns
	var knock_x: PackedFloat32Array = agents.knock_x
	var knock_z: PackedFloat32Array = agents.knock_z
	var flow_x: PackedFloat32Array = agents.flow_x
	var flow_z: PackedFloat32Array = agents.flow_z
	var yaws: PackedFloat32Array = agents.yaws
	var phases: PackedFloat32Array = agents.walk_phases
	var flashes: PackedFloat32Array = agents.flash_times
	var lost_times: PackedFloat32Array = agents.lost_times
	var wander_yaws: PackedFloat32Array = agents.wander_yaws
	var paces: PackedFloat32Array = agents.paces
	var locks: PackedInt32Array = agents.locks
	var push_x: PackedFloat32Array = separation.push_x
	var push_z: PackedFloat32Array = separation.push_z
	var heights: PackedFloat32Array = _nav.heights
	var water: PackedByteArray = _nav.water
	var has_slopes: bool = _nav.ground != null
	var bare: PackedByteArray = _nav.bare
	var slopes_x: PackedFloat32Array = _nav.slopes_x
	var slopes_z: PackedFloat32Array = _nav.slopes_z
	var half_cell: float = _nav.cell_size * 0.5
	var origin_x: float = _nav.origin.x
	var origin_z: float = _nav.origin.z
	var inverse_cell: float = 1.0 / _nav.cell_size
	var width: int = _nav.width
	var depth: int = _nav.depth
	var step_height: float = _nav.step_height
	var max_climb: float = _nav.max_climb
	var direct_range_squared: float = direct_range * direct_range
	var knock_keep: float = maxf(1.0 - knockback_friction * delta, 0.0)
	var turn_weight: float = 1.0 - exp(-turn_speed * delta)
	var now: int = Engine.get_physics_frames()

	for i in agents.count:
		var position: Vector3 = positions[i]
		previous[i] = position
		var cell: int = cells[i]
		var radius: float = radii[i]
		var y: float = position.y

		# 1. Direction.
		var to_x: float = player.x - position.x
		var to_z: float = player.z - position.z
		var distance_squared: float = to_x * to_x + to_z * to_z
		var height_gap: float = absf(player.y - y)
		var dir_x: float = 0.0
		var dir_z: float = 0.0
		var is_locked: bool = locks[i] == 1
		var go_direct: bool = distance_squared < direct_range_squared and height_gap < _PLAYER_HEIGHT_REACH and not is_locked
		if not go_direct:
			if not is_locked and (i + _tick) % _FLOW_REFRESH_TICKS == 0 and agents.lured_ends[i] <= now:
				var flow_direction: Vector2 = flow.direction_from(cell)
				flow_x[i] = flow_direction.x
				flow_z[i] = flow_direction.y
			dir_x = flow_x[i]
			dir_z = flow_z[i]
			# No path known. Walking straight is better than standing still.
			go_direct = dir_x == 0.0 and dir_z == 0.0
		if go_direct:
			var inverse_distance: float = 1.0 / sqrt(maxf(distance_squared, 0.0001))
			dir_x = to_x * inverse_distance
			dir_z = to_z * inverse_distance
		var is_lost: bool = lost_times[i] > 0.0
		if is_lost:
			dir_x = -sin(wander_yaws[i])
			dir_z = -cos(wander_yaws[i])

		# 2. Touching the player.
		var in_air: bool = body_flags[i] & IN_AIR != 0
		var slow: float = slows[i] * move_scales[i]
		var speed: float = speeds[i] * pace * slow * paces[i]
		if is_lost:
			speed *= LostEnemies.PACE
		var move_x: float = push_x[i] * separation_strength
		var move_z: float = push_z[i] * separation_strength
		# A body in flight goes over or through the crowd. It is not held up.
		if body_flags[i] & HordeBodies.Flag.FLYING:
			move_x = 0.0
			move_z = 0.0
		var cooldown: float = cooldowns[i]
		if cooldown > 0.0:
			cooldowns[i] = cooldown - delta
		var touch: float = radius + player_radius
		var hit_range: float = touch + attack_reach
		if distance_squared < hit_range * hit_range and height_gap < _PLAYER_HEIGHT_REACH:
			# A numb enemy does no harm and does not stand in the way. A heavy
			# one hurts half as much and still does.
			var numb_harm: float = 1.0
			if agents.numb_ends[i] > now:
				numb_harm = agents.numb_harms[i]
			if winds_up:
				if cooldown <= 0.0 and slow > 0.0 and not is_lost and attack_scales[i] * numb_harm > 0.0:
					strikers.append(i)
			elif cooldown <= 0.0 and slow > 0.0 and not is_lost and attack_scales[i] * numb_harm > 0.0:
				cooldowns[i] = attack_interval
				var harm: float = agents.damages[i] * attack_scales[i] * numb_harm
				if state_damage_scale != 1.0 and agents.status_flags[i] != 0:
					harm *= state_damage_scale
				player_damage = maxf(player_damage, harm)
			if distance_squared < touch * touch and not in_air and numb_harm > 0.0:
				speed = 0.0
				var distance: float = sqrt(maxf(distance_squared, 0.0001))
				var away: float = (touch - distance) / distance * 0.5
				move_x -= to_x * away
				move_z -= to_z * away

		# 3. Knockback.
		var knock_now_x: float = knock_x[i]
		var knock_now_z: float = knock_z[i]
		move_x += (dir_x * speed + knock_now_x) * delta
		move_z += (dir_z * speed + knock_now_z) * delta
		var is_coasting: bool = body_flags[i] & HordeBodies.Flag.FLYING != 0
		if not is_coasting and (knock_now_x != 0.0 or knock_now_z != 0.0):
			knock_now_x *= knock_keep
			knock_now_z *= knock_keep
			if absf(knock_now_x) + absf(knock_now_z) < 0.05:
				knock_now_x = 0.0
				knock_now_z = 0.0
			knock_x[i] = knock_now_x
			knock_z[i] = knock_now_z

		# 4. Move along X, then Z. A probe point at the enemy's front edge
		# decides whether the next cell may be entered.
		var support: float = heights[cell]
		var climbing: bool = false
		var new_x: float = position.x
		var new_z: float = position.z
		@warning_ignore("integer_division")
		var row_start: int = (cell / width) * width
		var column: int = cell % width
		if move_x != 0.0:
			var probe_x: int = floori((position.x + move_x + signf(move_x) * radius - origin_x) * inverse_cell)
			var status: int = _BLOCKED
			if probe_x >= 0 and probe_x < width:
				var probe_cell: int = row_start + probe_x
				status = _OPEN
				if probe_cell != cell:
					status = _enter_status(cell, probe_cell, y, step_height, max_climb)
					if status == _OPEN and heights[probe_cell] > support:
						support = heights[probe_cell]
				if status == _BLOCKED and water[probe_cell] == 1 and (in_air or absf(knock_now_x) > _FALL_IN_SPEED):
					status = _OPEN
			if status == _OPEN:
				new_x += move_x
			elif status == _CLIMB and not in_air:
				climbing = true
			elif absf(knock_now_x) > _SLAM_SPEED:
				wall_hits.append(i)
				wall_speeds.append(absf(knock_now_x))
				knock_x[i] = -knock_now_x * 0.15
		if move_z != 0.0:
			var probe_z: int = floori((position.z + move_z + signf(move_z) * radius - origin_z) * inverse_cell)
			var status: int = _BLOCKED
			if probe_z >= 0 and probe_z < depth:
				var probe_cell: int = probe_z * width + column
				status = _OPEN
				if probe_cell != cell:
					status = _enter_status(cell, probe_cell, y, step_height, max_climb)
					if status == _OPEN and heights[probe_cell] > support:
						support = heights[probe_cell]
				if status == _BLOCKED and water[probe_cell] == 1 and (in_air or absf(knock_now_z) > _FALL_IN_SPEED):
					status = _OPEN
			if status == _OPEN:
				new_z += move_z
			elif status == _CLIMB and not in_air:
				climbing = true
			elif absf(knock_now_z) > _SLAM_SPEED:
				wall_hits.append(i)
				wall_speeds.append(absf(knock_now_z))
				knock_z[i] = -knock_now_z * 0.15
		# Both axes were fine alone, but together they may land in a wall
		# that sits diagonally ahead.
		if new_x != position.x and new_z != position.z:
			var final_cell: int = floori((new_z - origin_z) * inverse_cell) * width + floori((new_x - origin_x) * inverse_cell)
			if final_cell != cell and water[final_cell] == 0 and _enter_status(cell, final_cell, y, step_height, max_climb) != _OPEN:
				new_z = position.z

		# 5. Height, facing, animation.
		# On a slope the floor rises and falls inside the cell as well.
		if has_slopes:
			var column_now: int = clampi(floori((new_x - origin_x) * inverse_cell), 0, width - 1)
			var row_now: int = clampi(floori((new_z - origin_z) * inverse_cell), 0, depth - 1)
			var cell_now: int = row_now * width + column_now
			if bare[cell_now] == 1:
				var from_x: float = new_x - origin_x - column_now * _nav.cell_size - half_cell
				var from_z: float = new_z - origin_z - row_now * _nav.cell_size - half_cell
				support = heights[cell_now] + from_x * slopes_x[cell_now] + from_z * slopes_z[cell_now]
				climbing = false
				if not in_air and absf(support - y) < _FOLLOW_WITHIN:
					y = support
		if in_air:
			if body_flags[i] & HordeBodies.Flag.HANGING:
				y = lerpf(y, support + agents.hover_heights[i], minf(6.0 * delta, 1.0))
			else:
				falls[i] -= GibSim.GRAVITY * delta
				y += falls[i] * delta
				if y <= support and falls[i] < 0.0:
					y = support
					landings.append(i)
		elif climbing:
			y = minf(y + climb_speed * delta, heights[cell] + max_climb)
		elif y < support:
			y = minf(y + rise_speed * delta, support)
		elif y > support:
			y = maxf(y - fall_speed * delta, support)
		if speed > 0.0 or (paces[i] == 0.0 and slow > 0.0):
			yaws[i] = lerp_angle(yaws[i], atan2(-dir_x, -dir_z), turn_weight)
			phases[i] += speed * delta * _WALK_STRIDE
		if flashes[i] > 0.0:
			flashes[i] -= delta
		positions[i] = Vector3(new_x, y, new_z)


## Whether an enemy at height `y` in `from_cell` may enter `to_cell`.
func _enter_status(from_cell: int, to_cell: int, y: float, step_height: float, max_climb: float) -> int:
	if _nav.walkable[to_cell] == 0:
		return _BLOCKED
	var target_height: float = _nav.heights[to_cell]
	if target_height - y <= step_height:
		return _OPEN
	if target_height - _nav.heights[from_cell] <= max_climb:
		return _CLIMB
	return _BLOCKED
