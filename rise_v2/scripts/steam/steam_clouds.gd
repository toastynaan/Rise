class_name SteamClouds
extends Node3D
## Every cloud of steam in the level. An enemy inside one loses sight of the
## player: it wanders and does not strike. See LostEnemies for the limits.
## Bosses see through it.
##
##   SteamClouds.lay(self, place, 2.2)        three seconds of steam
##   var clouds: SteamClouds = SteamClouds.find(self)
##   clouds.is_in(place)                      is this spot inside one
##   clouds.find_near(place, 15.0)            nearest first
##   clouds.spread(cloud, 1.2)                wider, and as good as new
##   clouds.take(cloud)                       it is gone: something used it
##   clouds.all.size()
##
## Steam laid inside a cloud widens that cloud a little and does not renew
## it, so a cloud always ends. At most CAPACITY hang at once. A new one then
## takes the place of the one with the least time left.

const CAPACITY: int = 8
const LIFE: float = 3.0
const LOST_TIME: float = 2.5
const WIDEST: float = 5.0
## How wide a cloud grows from steam laid inside it.
const _WIDEST_MERGED: float = 3.4
const _MERGE_GROWTH: float = 0.18
const _BEAT: float = 0.15
## Puffs in a second for each square meter of radius, and in the first
## moment.
const _PUFFS: float = 2.1
const _FIRST_PUFFS: float = 9.0
const _GROUP: String = "steam_clouds"

var all: Array[SteamCloud] = []

var _horde: HordeSim
var _wait: float = 0.0


static func find(source: Node) -> SteamClouds:
	var clouds: SteamClouds = source.get_tree().get_first_node_in_group(_GROUP) as SteamClouds
	if clouds == null:
		clouds = SteamClouds.new()
		Level.of(source).add_child(clouds)
	return clouds


## Returns the new cloud, the one it went into, or null where there is no
## floor.
static func lay(source: Node, place: Vector3, radius: float, seconds: float = LIFE) -> SteamCloud:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null or not horde.nav.is_walkable_at(place):
		return null
	place.y = horde.nav.height_at(place)
	return find(source)._lay(place, radius, seconds)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_horde = HordeSim.find(self)


func is_in(place: Vector3) -> bool:
	for cloud in all:
		if cloud.covers(place):
			return true
	return false


func find_near(place: Vector3, reach: float) -> Array[SteamCloud]:
	var result: Array[SteamCloud] = []
	for cloud in all:
		if cloud.covers(place, reach):
			result.append(cloud)
	result.sort_custom(func(a: SteamCloud, b: SteamCloud) -> bool: return a.position.distance_squared_to(place) < b.position.distance_squared_to(place))
	return result


func spread(cloud: SteamCloud, meters: float) -> void:
	cloud.radius = maxf(cloud.radius, minf(cloud.radius + meters, WIDEST))
	cloud.time_left = maxf(cloud.time_left, LIFE)


func take(cloud: SteamCloud) -> void:
	all.erase(cloud)
	SteamPuffs.thin(self, cloud.position, cloud.radius + 0.8)


func _lay(place: Vector3, radius: float, seconds: float) -> SteamCloud:
	for cloud in all:
		if cloud.covers(place, -0.25 * cloud.radius):
			cloud.radius = maxf(cloud.radius, minf(cloud.radius + radius * _MERGE_GROWTH, _WIDEST_MERGED))
			return cloud
	if all.size() >= CAPACITY:
		var weakest: SteamCloud = all[0]
		for cloud in all:
			if cloud.time_left < weakest.time_left:
				weakest = cloud
		all.erase(weakest)
	var made: SteamCloud = SteamCloud.new()
	made.position = place
	made.radius = radius
	made.time_left = seconds
	made.owed = _FIRST_PUFFS
	all.append(made)
	return made


func _physics_process(delta: float) -> void:
	for n in range(all.size() - 1, -1, -1):
		all[n].age += delta
		all[n].time_left -= delta
		if all[n].time_left <= 0.0:
			all.remove_at(n)
	_wait -= delta
	if _wait > 0.0 or _horde == null:
		return
	_wait = _BEAT
	for cloud in all:
		for index in _horde.query_circle(cloud.position, cloud.radius):
			_horde.lost.lose(index, LOST_TIME)


## Feeds each cloud with puffs, so that it lives and drifts.
func _process(delta: float) -> void:
	for cloud in all:
		# The last puffs outlive it by a little.
		if cloud.time_left < 0.5:
			continue
		cloud.owed += cloud.radius * cloud.radius * _PUFFS * delta
		while cloud.owed >= 1.0:
			cloud.owed -= 1.0
			var way: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * cloud.radius * 0.88
			var place: Vector3 = cloud.position + Vector3(way.x, randf_range(0.25, 1.1), way.y)
			SteamPuffs.add(self, place, Vector3(randf_range(-0.3, 0.3), 0.35, randf_range(-0.3, 0.3)), randf_range(1.7, 2.5), randf_range(1.3, 1.9), 0.8)
