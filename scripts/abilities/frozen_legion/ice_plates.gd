class_name IcePlates
extends Node3D
## The plates of ice that summons wear in the Frozen Legion Fusion (Frost +
## Necromancy). Made by FrozenLegionRule.
##
##   var plates: IcePlates = IcePlates.of(self)     null without the Fusion
##   plates.wear(summon, from)      ice flies from there onto the summon
##   plates.has(summon)
##   plates.get_wearers(place)      everyone in a plate, nearest first
##   plates.shelter(place, radius)  every tick: summons in this circle
##                                  cannot be hit, except by bosses. Each
##                                  one that leaves it wears a plate
##   plates.step_out(place, 8.0, source)   a soldier in a plate gets up
##
## The next hit on a summon in a plate breaks the plate and does no damage.
## A normal enemy that struck it is Frozen, a heavy one or a boss turns
## Brittle. One plate for each summon. It melts after 15 seconds.

## What the soldiers of the Iron Winter are counted as.
const SOURCE: StringName = &"frozen_legion"
const _GROUP: String = "ice_plates"
const _MELT_TIME: float = 15.0
const _MELT_SHOWN: float = 1.5
const _FREEZE_TIME: float = 2.5
const _FLY_TIME: float = 0.3


class Plate:
	var time_left: float = _MELT_TIME
	## Where its ice comes from, and how long it has been on its way.
	var from: Vector3
	var age: float = 0.0
	var look_seed: float = randf()


var army: ArmySim
var legion: FrozenLegionRule
## Plates broken by blows since the level began.
var broken_count: int = 0

## Plate by summon.
var _plates: Dictionary = {}
## The tick each summon was last seen in a storm.
var _sheltered: Dictionary = {}
var _batch: MultiMesh
var _sound_tick: int = 0


static func of(node: Node) -> IcePlates:
	var plates: IcePlates = node.get_tree().get_first_node_in_group(_GROUP) as IcePlates
	return null if plates == null or plates.is_queued_for_deletion() else plates


func _ready() -> void:
	add_to_group(_GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The plate of a giant beside the camera must not fill the view.
	var material: ShaderMaterial = FrostLook.ice_block()
	material.set_shader_parameter("near_fade", 5.0)
	_batch = PooledBatch.add_to(self, _make_mesh(), material, ArmySim.MAX_BODIES, true)
	army.guards.append(_take_blow)


func _exit_tree() -> void:
	army.guards.erase(_take_blow)


func has(summon: Summon) -> bool:
	return _plates.has(summon)


func count() -> int:
	return _plates.size()


## Puts a plate on a summon. The ice of a new one flies there from `from`.
func wear(summon: Summon, from: Vector3 = Vector3.INF) -> void:
	if _plates.has(summon):
		(_plates[summon] as Plate).time_left = _MELT_TIME
		return
	var plate: Plate = Plate.new()
	plate.from = from if from.is_finite() else summon.position + Vector3.UP * 0.5
	_plates[summon] = plate


func get_wearers(origin: Vector3) -> Array[Summon]:
	var found: Array[Summon] = []
	for summon: Summon in _plates:
		if summon.is_up():
			found.append(summon)
	found.sort_custom(func(a: Summon, b: Summon) -> bool:
		return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position))
	return found


func shelter(center: Vector3, radius: float) -> void:
	var tick: int = Engine.get_physics_frames()
	for summon in army.summons:
		if summon.is_up() and Vector2(summon.position.x - center.x, summon.position.z - center.z).length() <= radius:
			_sheltered[summon] = tick


func is_sheltered(summon: Summon) -> bool:
	return Engine.get_physics_frames() - int(_sheltered.get(summon, -100)) <= 1


## A dead soldier that needs no time to climb. Null if the army is full of
## bodies that stay.
func step_out(place: Vector3, seconds: float, source: StringName) -> Summon:
	var soldier: Summon = army.raise_passing(place, seconds, source)
	if soldier == null:
		return null
	soldier.set_state(Summon.State.STANDING)
	soldier.life_left = seconds
	soldier.previous_position = soldier.position
	wear(soldier)
	(_plates[soldier] as Plate).age = _FLY_TIME
	return soldier


func count_soldiers(source: StringName) -> int:
	var total: int = 0
	for summon in army.summons:
		if summon.source == source and summon.is_alive():
			total += 1
	return total


## One of the army's guards. True if the blow does nothing.
func _take_blow(summon: Summon, striker: Foe) -> bool:
	var is_boss: bool = striker != null and striker.get_boss() != null
	if is_sheltered(summon) and not is_boss:
		return true
	if not _plates.has(summon):
		return false
	_plates.erase(summon)
	broken_count += 1
	FrostFx.chips(self, summon.position + Vector3.UP * 1.2 * summon.size)
	FrostFx.ring(self, summon.position, 1.1)
	if Engine.get_physics_frames() - _sound_tick > 8:
		_sound_tick = Engine.get_physics_frames()
		Sfx.play(&"impact", -9.0)
	if striker != null:
		freeze(striker, _FREEZE_TIME)
	return true


## Freezes a normal enemy. A heavy one or a boss turns Brittle.
func freeze(foe: Foe, seconds: float) -> void:
	if not foe.is_alive():
		return
	var ice: IceRules = army.horde.status.ice
	seconds *= army.player.stats.get_duration_multiplier()
	if foe.get_boss() != null:
		ice.freeze_boss(foe.get_boss(), seconds)
	else:
		ice.freeze(foe.get_index(), seconds)


func _physics_process(delta: float) -> void:
	for summon: Summon in _sheltered.keys():
		if not is_sheltered(summon):
			_sheltered.erase(summon)
			if summon.is_up():
				wear(summon)
	for summon: Summon in _plates.keys():
		var plate: Plate = _plates[summon]
		plate.age += delta
		plate.time_left -= delta
		if plate.time_left <= 0.0 or not summon.is_alive() or not army.summons.has(summon):
			_plates.erase(summon)


func _process(_delta: float) -> void:
	var ahead: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	for summon: Summon in _plates:
		if shown >= ArmySim.MAX_BODIES or summon.state == Summon.State.HIDDEN:
			continue
		var plate: Plate = _plates[summon]
		var turn: Basis = Basis(Vector3.UP, summon.yaw)
		if summon.state == Summon.State.THROWN:
			turn *= summon.tumble
		var place: Vector3 = summon.previous_position.lerp(summon.position, ahead)
		place.y -= summon.get_depth() * 2.0 * summon.size
		var share: float = clampf(plate.age / _FLY_TIME, 0.0, 1.0)
		var size: float = summon.size * minf(plate.time_left / _MELT_SHOWN, 1.0)
		if share < 1.0:
			# The ice tumbles through the air and closes around the chest.
			var arc: Vector3 = Vector3.UP * sin(share * PI) * 1.2
			place = (plate.from - Vector3.UP * 1.2 * summon.size).lerp(place, share) + arc
			turn *= Basis(Vector3(1.0, 0.4, 0.2).normalized(), (1.0 - share) * 7.0)
			size *= lerpf(0.55, 1.0, share)
		_batch.set_instance_transform(shown, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.01)), place))
		_batch.set_instance_color(shown, FrostLook.TINT)
		_batch.set_instance_custom_data(shown, Color(plate.look_seed, 0.15 + 0.7 * clampf(1.0 - plate.age * 1.5, 0.0, 1.0), 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown


## Jagged ice for a body of size 1 that looks along -Z: a fan of flat
## crystals over the chest and the back, and spikes on the shoulders.
func _make_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crystal: ArrayMesh = FrostLook.get_spike()
	for hand: float in [-1.0, 1.0]:
		for n in 5:
			# They hang from the collar and spread toward the ribs.
			var fan: Basis = Basis(Vector3.BACK, (n - 2) * 0.24) * Basis(Vector3.RIGHT, PI)
			var length: float = 0.56 - absf(n - 2) * 0.1
			tool.append_from(crystal, 0, Transform3D(fan.scaled_local(Vector3(0.2, length, 0.1)), Vector3((n - 2) * 0.095, 1.42, 0.15 * hand)))
		for n in 3:
			var lean: Basis = Basis(Vector3.FORWARD, hand * (0.35 + n * 0.45)) * Basis(Vector3.RIGHT, (n - 1) * 0.35)
			tool.append_from(crystal, 0, Transform3D(lean.scaled_local(Vector3(0.15, 0.4 - n * 0.06, 0.15)), Vector3(hand * 0.24, 1.34, (n - 1) * 0.08)))
	return tool.commit()
