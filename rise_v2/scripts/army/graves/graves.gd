class_name Graves
extends Node3D
## The open graves of the level. Necromancy and its Fusions share them.
##
## Attach to a Node3D child of Army, named "Graves".
##
##   var graves: Graves = Graves.find(self)
##   graves.add(place)                 digs one. The oldest closes if full
##   graves.find_near(place, 15.0)     every open grave in reach
##   graves.find_nearest(place, 2.0)   the closest one, or null
##   graves.use(grave)                 takes it: it closes behind the dead
##   graves.count()                    how many are open
##
## A grave is a place, not a body. A summon that falls leaves one, the
## next one raised climbs out of it. GravesView draws them.
##
## Traits handled here:
##   gravedigger         graves stay open for 20 seconds
##   endless_graveyard   graves never close by themselves, and 24 fit

signal opened(grave: Grave)
signal used(grave: Grave)

const GROUP: String = "graves"
const _CAPACITY: int = 12
const _ENDLESS_CAPACITY: int = 24
const _OPEN_SECONDS: float = 10.0
const _GRAVEDIGGER_SECONDS: float = 20.0
## Two graves are never closer than this, in meters.
const _GAP: float = 1.3

## Every grave being drawn, the closing ones too. Oldest first.
var all: Array[Grave] = []

var _view: GravesView
var _traits: PlayerTraits


static func find(node: Node) -> Graves:
	return node.get_tree().get_first_node_in_group(GROUP) as Graves


func _ready() -> void:
	add_to_group(GROUP)
	_view = GravesView.new()
	add_child(_view)


## Digs a grave at `place`. `unit` is the kind of summon that fell there,
## if one did. Returns null where nothing can be dug.
func add(place: Vector3, unit: int = -1, is_great: bool = false) -> Grave:
	var nav: NavGrid = HordeSim.find(self).nav
	if not nav.is_walkable_at(place):
		return null
	place = _find_gap(place, nav)
	var is_endless: bool = _has(&"endless_graveyard")
	var room: int = _ENDLESS_CAPACITY if is_endless else _CAPACITY
	while count() >= room:
		_close_oldest()
	var grave: Grave = Grave.new()
	grave.position = Vector3(place.x, nav.height_at(place), place.z)
	grave.yaw = randf() * TAU
	grave.unit = unit
	grave.is_great = is_great
	grave.time_left = _GRAVEDIGGER_SECONDS if _has(&"gravedigger") else _OPEN_SECONDS
	if is_endless:
		grave.time_left = INF
	all.append(grave)
	opened.emit(grave)
	return grave


## Every open grave within `radius`, the closest first.
func find_near(place: Vector3, radius: float) -> Array[Grave]:
	var result: Array[Grave] = []
	for grave in all:
		if grave.is_open() and grave.position.distance_to(place) <= radius:
			result.append(grave)
	result.sort_custom(func(a: Grave, b: Grave) -> bool:
		return a.position.distance_squared_to(place) < b.position.distance_squared_to(place))
	return result


func find_nearest(place: Vector3, radius: float) -> Grave:
	var best: Grave = null
	var best_distance: float = radius * radius
	for grave in all:
		var distance: float = grave.position.distance_squared_to(place)
		if grave.is_open() and distance <= best_distance:
			best_distance = distance
			best = grave
	return best


## Uses a grave up. It closes once whatever climbs out of it is gone.
func use(grave: Grave) -> void:
	if not grave.is_open():
		return
	grave.closing = 0.0
	used.emit(grave)


func count() -> int:
	var total: int = 0
	for grave in all:
		if grave.is_open():
			total += 1
	return total


func clear() -> void:
	all.clear()


func _physics_process(delta: float) -> void:
	for n in range(all.size() - 1, -1, -1):
		var grave: Grave = all[n]
		grave.age += delta
		if grave.is_open():
			grave.time_left -= delta
			if grave.time_left <= 0.0:
				grave.closing = 0.0
		else:
			grave.closing += delta
			if grave.closing >= Grave.CLOSE_TIME:
				all.remove_at(n)


func _close_oldest() -> void:
	for grave in all:
		if grave.is_open():
			grave.closing = 0.0
			return


## Moves a new grave aside when another lies there already.
func _find_gap(place: Vector3, nav: NavGrid) -> Vector3:
	for attempt in 5:
		var other: Grave = find_nearest(place, _GAP)
		if other == null:
			return place
		var angle: float = randf() * TAU
		var moved: Vector3 = other.position + Vector3(cos(angle), 0.0, sin(angle)) * _GAP * 1.1
		if nav.is_walkable_at(moved):
			place = moved
	return place


func _has(trait_name: StringName) -> bool:
	if _traits == null:
		var player: PlayerController = PlayerController.find(self)
		if player == null:
			return false
		_traits = player.traits
	return _traits.has(trait_name)
