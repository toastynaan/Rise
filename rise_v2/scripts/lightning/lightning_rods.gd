class_name LightningRods
extends Node3D
## Spears of lightning that stand in an enemy or in the floor and draw the
## player's bolts, chains and storms to them. Lightning Rod, the
## Stormcaller's Specialization step.
##
##   LightningRods.plant(self, foe, place, 5.0, 1)   by Thunder Spear
##   var place: Vector3 = LightningRods.next(self, from)
##
## next() gives Targeting.NONE when no spear stands within `reach`. With several
## it gives each one in turn. A spear with nobody near it draws nothing, so
## the player's lightning is never wasted on an empty floor.

## As far as a spear is thrown, and a little more.
const REACH: float = 26.0
## A spear draws lightning while an enemy is this close to it.
const CROWD_REACH: float = 4.0
const _GROUP: String = "lightning_rods"
const _LENGTH: float = 2.6
const _CRACKLE_GAP: float = 0.16

## Each one is [foe or null, place, seconds left, visual].
var _rods: Array[Array] = []
var _turn: int = 0
var _crackle_wait: float = 0.0


static func plant(source: Node, foe: Foe, place: Vector3, seconds: float, most: int) -> void:
	var rods: LightningRods = _find(source)
	if rods == null:
		rods = LightningRods.new()
		Level.of(source).add_child(rods)
	while rods._rods.size() >= maxi(most, 1):
		rods._drop(0)
	var visual: Node3D = SpearLook.make(_LENGTH)
	rods.add_child(visual)
	visual.rotation = Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	rods._rods.append([foe, place, seconds, visual])
	rods._follow(rods._rods.back())
	LightningFx.burst(source, place, 1.6)


static func next(source: Node, from: Vector3, reach: float = REACH) -> Vector3:
	var copper: Vector3 = CopperRod.draw_in(source, from)
	if Targeting.found(copper):
		return copper
	var rods: LightningRods = _find(source)
	if rods == null:
		return Targeting.NONE
	for n in rods._rods.size():
		rods._turn = (rods._turn + 1) % rods._rods.size()
		var place: Vector3 = rods._rods[rods._turn][1]
		if place.distance_to(from) <= reach and LightningTargets.nearest(source, place, CROWD_REACH) != null:
			return place
	return Targeting.NONE


static func count(source: Node) -> int:
	var rods: LightningRods = _find(source)
	return rods._rods.size() if rods != null else 0


static func _find(source: Node) -> LightningRods:
	return source.get_tree().get_first_node_in_group(_GROUP) as LightningRods


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _physics_process(delta: float) -> void:
	_crackle_wait -= delta
	for n in range(_rods.size() - 1, -1, -1):
		var rod: Array = _rods[n]
		rod[2] -= delta
		if rod[2] <= 0.0:
			_drop(n)
			continue
		_follow(rod)
		if _crackle_wait <= 0.0:
			var foot: Vector3 = Vector3(randf_range(-0.9, 0.9), 0.05, randf_range(-0.9, 0.9))
			LightningBolts.draw(self, (rod[3] as Node3D).global_transform * Vector3(0.0, _LENGTH, 0.0), rod[1] + foot, 0.14, 0.14, 0.2)
	if _crackle_wait <= 0.0:
		_crackle_wait = _CRACKLE_GAP


## A spear moves with the enemy it stands in, and drops to the floor when
## that enemy dies.
func _follow(rod: Array) -> void:
	var foe: Foe = rod[0]
	var lift: float = 0.0
	if foe != null and foe.is_alive():
		rod[1] = foe.get_position()
		lift = 1.0
	(rod[3] as Node3D).global_position = rod[1] + Vector3.UP * lift


func _drop(slot: int) -> void:
	(_rods[slot][3] as Node3D).queue_free()
	_rods.remove_at(slot)
