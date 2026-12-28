extends Ability
## Soul Devour (Soul). Executes every Fading enemy in reach and drags the
## bodies to the player. The other Marked enemies in reach are hurt.
##
## It does nothing without Marked enemies, so it needs another Soul ability
## to mark them.
##
## Values read from the data file: cooldown, range, damage (to the rest), and
##   line   the share of health at which enemies fade, for every Soul power.
##          Read by SoulRules
##   drag   damage of a dragged body to those it is pulled through, as a
##          multiple of damage (Dragged Through)
##   skull  damage of the howling skull for each body, the same (Feast)
##   again  bodies that bring a second devour (Still Hungry)
##   jaw    how hard The Maw bites
##   world  bodies that let the next devour take all in sight (World Eater)
##   cups   the share of full health for each body, and they burst (Feast of
##          Two Cups, Soul Reaver)
##   parting  1: also fires as the barrier breaks and as it returns (Parting
##          Breath, Afterlife)

const _DRAG_FORCE: float = 10.0
const _DRAG_WIDTH: float = 0.75
const _MOST_DRAGGED: int = 20
const _AGAIN_AFTER: float = 0.6
const _MAW_HOLD: float = 1.0
## What the jaw does to a normal enemy that is not Fading.
const _MAW_DAMAGE: float = 4.0

var _again_in: float = 0.0
var _takes_world: bool = false


func _on_upgraded() -> void:
	var barrier: AegisBarrier = player.barrier
	if not is_on("parting") or get_parent() != player.loadout or barrier.returned.is_connected(_part):
		return
	barrier.broke.connect(_part.unbind(1))
	barrier.returned.connect(_part)


## Costs no cooldown.
func _part() -> void:
	if _activate():
		SoulFx.ring(self, player.global_position, scaled_area(value("range", 8.0)))


func _physics_process(delta: float) -> void:
	super(delta)
	if _again_in > 0.0:
		_again_in -= delta
		if _again_in <= 0.0:
			_devour(false)


func _activate() -> bool:
	var marks: MarkRules = MarkRules.find(self)
	var reach: float = scaled_area(value("range", 8.0))
	if marks.find_marked_near(global_position, reach).is_empty() and not _is_boss_near(marks, reach):
		if not _takes_world or marks.fading.is_empty():
			return false
	var taken: int = _devour(true)
	if value("again") > 0.0 and taken >= int(value("again")) and player.offense.double_share <= 0.0:
		_again_in = _AGAIN_AFTER
	return true


## Returns how many it executed.
func _devour(is_first: bool) -> int:
	var horde: HordeSim = HordeSim.find(self)
	var marks: MarkRules = horde.status.marks
	var reach: float = scaled_area(value("range", 8.0))
	if value("jaw") > 0.0 and is_first:
		_close_jaw(horde, marks, reach)
	var bodies: PackedVector3Array = PackedVector3Array()
	var hurt: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	for index in _get_reached(horde, marks, reach, is_first):
		var stood: Vector3 = horde.agents.positions[index]
		if not marks.is_marked(index):
			continue
		if marks.execute(index, definition.id, RiftSpots.flat(global_position - stood).normalized(), _DRAG_FORCE):
			bodies.append(stood)
		elif is_first:
			horde.damage_agent(index, hurt, Vector3.ZERO)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= reach + enemy.radius and marks.is_boss_marked(enemy):
			marks.bite_boss(enemy, definition.id)
			if is_first:
				enemy.take_hit(hurt, Vector3.ZERO)
	_show(bodies, reach)
	if value("cups") > 0.0:
		TwoCups.pour(self, bodies, make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0), value("cups"))
	if value("drag") > 0.0:
		_drag(bodies)
	if value("skull") > 0.0 and not bodies.is_empty():
		_throw_skull(bodies.size())
	if is_first and player.offense.double_share <= 0.0:
		_takes_world = value("world") > 0.0 and bodies.size() >= int(value("world"))
	return bodies.size()


## Those in reach, or with World Eater also all Fading ones in sight.
func _get_reached(horde: HordeSim, marks: MarkRules, reach: float, is_first: bool) -> PackedInt32Array:
	var reached: PackedInt32Array = horde.query_circle(global_position, reach)
	if not is_first or not _takes_world:
		return reached
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return reached
	for index in marks.fading:
		if index < horde.agents.count and camera.is_position_in_frustum(horde.agents.positions[index] + Vector3.UP):
			reached.append(index)
	SoulFx.implode(self, global_position, 22.0)
	SoulFx.flash(self, global_position, 14.0)
	GameEvents.camera_shake_requested.emit(0.6)
	return reached


func _drag(bodies: PackedVector3Array) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("drag"), 0.0)
	var struck: Dictionary = {}
	for n in mini(bodies.size(), _MOST_DRAGGED):
		for foe in LightningTargets.along(self, bodies[n], global_position, _DRAG_WIDTH, struck):
			foe.strike(hit, Vector3.ZERO)


func _throw_skull(count: int) -> void:
	var eaten: int = mini(count, HowlingSkull.MOST_BODIES)
	var skull: HowlingSkull = HowlingSkull.new()
	skull.bodies = eaten
	skull.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("skull") * eaten, 6.0)
	Level.of(self).add_child(skull)
	skull.launch(global_position)


func _close_jaw(horde: HordeSim, marks: MarkRules, reach: float) -> void:
	var foe: Foe = _find_marked_toughest(horde, marks, reach)
	if foe == null:
		return
	var size: float = 1.4
	var index: int = foe.get_index()
	if index == -1:
		size = 1.6 * foe.get_boss().body_scale
		marks.bite_foe(foe, definition.id, value("jaw"))
	elif horde.is_agent_heavy(index):
		size = 1.5 * horde.enemy_types[horde.agents.type_ids[index]].body_scale
		if marks.bite(index, definition.id, value("jaw")):
			horde.bodies.hold(index, _MAW_HOLD)
	elif not marks.execute(index, definition.id):
		horde.damage_agent(index, make_hit(HitInfo.Kind.BLUNT, value("damage") * _MAW_DAMAGE, 0.0), Vector3.ZERO)
	PaleJaw.close(self, foe, size)


func _find_marked_toughest(horde: HordeSim, marks: MarkRules, reach: float) -> Foe:
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= reach + enemy.radius and marks.is_boss_marked(enemy):
			return Foe.from_boss(enemy)
	var best: int = -1
	var most: float = 0.0
	for index in marks.find_marked_near(global_position, reach):
		var weight: float = horde.agents.healths[index]
		if horde.is_agent_heavy(index):
			weight += 1.0e6
		if weight > most:
			most = weight
			best = index
	return Foe.from_swarm(horde, best) if best != -1 else null


func _is_boss_near(marks: MarkRules, reach: float) -> bool:
	for enemy in Hits.get_big_enemies(self):
		if marks.is_boss_marked(enemy) and enemy.get_flat_distance_to(global_position) <= reach + enemy.radius:
			return true
	return false


func _show(bodies: PackedVector3Array, reach: float) -> void:
	SoulFx.implode(self, global_position, reach)
	if bodies.is_empty():
		return
	var threads: SoulThreads = SoulThreads.of(self)
	for n in mini(bodies.size(), _MOST_DRAGGED):
		threads.flash(global_position + Vector3.UP, bodies[n] + Vector3.UP * 0.8, 0.17, 0.26)
	if bodies.size() >= 6:
		SoulFx.flash(self, global_position, 8.0)
		GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"well", -6.0)
