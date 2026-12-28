class_name ForestDeal
extends Node
## Makes the forest of this run: rolls a seed, lets ForestDealer deal the
## places over the spots, and puts everything where it belongs.
##
## Add to the floor as its first Node, named "Deal". It works before any
## other node starts, so the trees, the ground and the swarm's map only ever
## see the finished forest. The trees, the paths and the hills are built
## ahead of time and stay. That is why a new forest costs no loading time.
##
## Three runs in a row never have the same mood twice.
##
## The seed is printed at the start. To get the same forest again, start the
## game with "-- seed=1234", or set ForestDeal.next_seed before the floor
## loads.

const GROUP: String = "forest_deal"
const _MOODS: Array[String] = [
	"res://resources/forest/moods/clear_noon.tres",
	"res://resources/forest/moods/golden_morning.tres",
	"res://resources/forest/moods/deep_summer.tres"]
const _MOST_LUCK: int = 999999

## The seed of the next forest, or -1 for any.
static var next_seed: int = -1

## The moods of the last two forests.
static var _last_moods: Array[int] = []

@export var spots: ForestSpots
@export var ground: GroundHeights

var luck: int = 0
var plan: ForestPlan

var _level: Node


static func find(node: Node) -> ForestDeal:
	return node.get_tree().get_first_node_in_group(GROUP) as ForestDeal


func _ready() -> void:
	add_to_group(GROUP)
	_level = get_parent()
	luck = _pick_luck()
	if luck < 0:
		luck = roll(spots)
	print("Forest seed: ", luck)
	plan = ForestDealer.deal(luck, spots)
	_place_open()
	_place_rooms()
	_place_rocks()
	_place_ruins()
	_place_people()
	_open_spots()
	(_level.get_node("Weather") as ForestWeather).mood = load(_MOODS[plan.mood])


## A new seed whose forest has another mood than the last two.
static func roll(from: ForestSpots) -> int:
	var luck_now: int = randi_range(0, _MOST_LUCK)
	while ForestDealer.deal(luck_now, from).mood in _last_moods:
		luck_now = randi_range(0, _MOST_LUCK)
	_last_moods.append(ForestDealer.deal(luck_now, from).mood)
	if _last_moods.size() >= _MOODS.size():
		_last_moods.pop_front()
	return luck_now


## The seed that was asked for, or -1.
func _pick_luck() -> int:
	var luck_now: int = next_seed
	next_seed = -1
	if luck_now >= 0:
		return luck_now
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seed="):
			return int(argument.trim_prefix("seed="))
	return -1


func _place_open() -> void:
	for place: String in plan.places:
		_put(place, plan.places[place])
		if place in ForestDealer.CHESTS:
			_put(place + "Arch", plan.places[place])


func _place_rooms() -> void:
	for room in spots.rooms.size():
		var middle: Vector3 = spots.rooms[room]
		var angle: float = spots.room_gates[room] * PI * 0.5
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		_put(plan.room_contents[room], middle)
		_put(plan.room_gates[room], middle + out * spots.room_radius)
		# The front of a gate is its +Z side. It looks out of the room.
		(_level.get_node(plan.room_gates[room]) as Node3D).rotation.y = PI * 0.5 - angle


func _place_rocks() -> void:
	for n in plan.boulders.size():
		_put("Boulder%d" % (n + 1), plan.boulders[n])
	for n in ForestDealer.ROCKS:
		_put("GreatRock%d" % (n + 1), plan.rocks[n])
	for n in ForestDealer.STONES:
		_put("Stone%d" % (n + 1), plan.rocks[ForestDealer.ROCKS + n])


## Each arch frames the landmark. Its parts stand on the ground one by one.
func _place_ruins() -> void:
	var landmark: Vector3 = (_level.get_node("Landmark") as Node3D).position
	for n in plan.ruins.size():
		var ruin: Node3D = _level.get_node("Ruin%d" % (n + 1))
		var way: Vector3 = landmark - plan.ruins[n]
		ruin.position = plan.ruins[n].slide(Vector3.UP)
		ruin.rotation.y = atan2(-way.x, -way.z)
		for part: Node3D in ruin.get_children():
			part.position.y = ground.get_height(ruin.transform * part.position)


func _place_people() -> void:
	(_level.get_node("Run/Parties") as AdventurerParties).entries = plan.entries


## Trees grow on the spots that hold nothing, and the ground is worn on the
## others. A few glades are thin.
func _open_spots() -> void:
	var trees: ForestTrees = _level.get_node("Trees")
	trees.open_spots = plan.open_spots
	trees.glades = plan.glades
	(_level.get_node("Bushes") as ForestBushes).open_spots = plan.open_spots
	var ground_node: ForestGround = _level.get_node("Ground")
	var worn: ImageTexture = _wear(ground_node.paths.get_image())
	ground_node.paths = worn
	(_level.get_node("Growth") as ForestGrowth).paths = worn


func _wear(image: Image) -> ImageTexture:
	var scale: float = image.get_width() / ForestGround.SIZE
	for spot in plan.open_spots:
		var middle: Vector2 = (Vector2(spot.x, spot.z) + Vector2.ONE * ForestGround.SIZE * 0.5) * scale
		var reach: int = ceili(spot.w * scale)
		for x in range(maxi(int(middle.x) - reach, 0), mini(int(middle.x) + reach, image.get_width() - 1) + 1):
			for y in range(maxi(int(middle.y) - reach, 0), mini(int(middle.y) + reach, image.get_height() - 1) + 1):
				var share: float = Vector2(x + 0.5, y + 0.5).distance_to(middle) / reach
				var color: Color = image.get_pixel(x, y)
				color.g = maxf(color.g, 1.0 - smoothstep(0.45, 0.95, share))
				image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _put(node_name: String, place: Vector3) -> void:
	(_level.get_node(node_name) as Node3D).position = ground.put(place)
