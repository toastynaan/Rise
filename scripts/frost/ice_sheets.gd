class_name IceSheets
extends Node3D
## Every patch of ice, frost and snow on the floor of the level. Frost and
## its Fusions share it.
##
##   var sheet: IceSheet = IceSheets.lay(self, place, 1.5, 3.0, &"water_pulse")
##   var sheets: IceSheets = IceSheets.find(self)
##   sheets.find_near(place, 8.0)        every sheet in reach
##   sheets.find_nearest(place, 2.0)     the closest one, or null
##   sheets.find_from(&"ice_slide")      the sheets of one ability
##   sheets.is_on(place)                 is this spot frozen
##   sheets.melt(sheet)  sheets.melt_near(place, 3.0)
##   sheets.count()
##
## Enemies on a sheet are Chilled. Set `chill_share` and `freeze_time` on
## the sheet to change that. A sheet does no damage.
##
## At most CAPACITY lie at once. A new one then takes the place of the one
## that had the least time left. IceSheetsView draws them.

const CAPACITY: int = 90
## Seconds between two touches of one sheet, and how long each one chills.
const BEAT: float = 0.25
const _CHILL_TIME: float = 0.6
const _GROUP: String = "ice_sheets"

## Every sheet being drawn, the melting ones too. Oldest first.
var all: Array[IceSheet] = []

var _horde: HordeSim


static func find(node: Node) -> IceSheets:
	var sheets: IceSheets = node.get_tree().get_first_node_in_group(_GROUP) as IceSheets
	if sheets == null:
		sheets = IceSheets.new()
		Level.of(node).add_child(sheets)
	return sheets


## Freezes the floor at `place` for `seconds`. Returns null where there is
## no floor. `place` is moved onto the floor.
static func lay(node: Node, place: Vector3, radius: float, seconds: float, source: StringName, look: IceSheet.Look = IceSheet.Look.RIME) -> IceSheet:
	var horde: HordeSim = HordeSim.find(node)
	if horde == null or not horde.nav.is_walkable_at(place):
		return null
	var sheet: IceSheet = IceSheet.new()
	sheet.position = Vector3(place.x, horde.nav.height_at(place), place.z)
	sheet.radius = radius
	sheet.time_left = seconds
	sheet.source = source
	sheet.look = look
	find(node)._add(sheet)
	return sheet


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_horde = HordeSim.find(self)
	var view: IceSheetsView = IceSheetsView.new()
	view.sheets = self
	add_child(view)


func count() -> int:
	var total: int = 0
	for sheet in all:
		if sheet.is_solid():
			total += 1
	return total


func find_near(place: Vector3, radius: float) -> Array[IceSheet]:
	var result: Array[IceSheet] = []
	for sheet in all:
		if sheet.is_solid() and sheet.covers(place, radius):
			result.append(sheet)
	return result


func find_nearest(place: Vector3, radius: float) -> IceSheet:
	var best: IceSheet = null
	var best_distance: float = radius
	for sheet in all:
		var distance: float = sheet.position.distance_to(place)
		if sheet.is_solid() and distance <= best_distance:
			best_distance = distance
			best = sheet
	return best


func find_from(source: StringName) -> Array[IceSheet]:
	var result: Array[IceSheet] = []
	for sheet in all:
		if sheet.is_solid() and sheet.source == source:
			result.append(sheet)
	return result


## True if `place` is frozen. With a `source`, only its sheets count.
func is_on(place: Vector3, source: StringName = &"") -> bool:
	for sheet in all:
		if (source == &"" or sheet.source == source) and sheet.is_solid() and sheet.covers(place):
			return true
	return false


func melt(sheet: IceSheet) -> void:
	sheet.melt()


## Melts every sheet within `radius`. Returns how many there were.
func melt_near(place: Vector3, radius: float) -> int:
	var found: Array[IceSheet] = find_near(place, radius)
	for sheet in found:
		sheet.melt()
	return found.size()


func _add(sheet: IceSheet) -> void:
	if all.size() >= CAPACITY:
		var weakest: int = 0
		for n in all.size():
			if all[n].time_left < all[weakest].time_left:
				weakest = n
		all[weakest].time_left = 0.0
		all.remove_at(weakest)
	all.append(sheet)


func _physics_process(delta: float) -> void:
	for n in range(all.size() - 1, -1, -1):
		var sheet: IceSheet = all[n]
		sheet.age += delta
		sheet.time_left -= delta
		if sheet.time_left <= 0.0:
			all.remove_at(n)
			continue
		sheet.wait -= delta
		if sheet.wait <= 0.0 and sheet.is_solid() and _horde != null:
			sheet.wait = BEAT
			_touch(sheet)


func _touch(sheet: IceSheet) -> void:
	var ice: IceRules = _horde.status.ice
	for index in _horde.query_circle(sheet.position, sheet.radius):
		if ice.is_iced(index):
			continue
		if sheet.freeze_time > 0.0:
			ice.freeze(index, sheet.freeze_time, sheet.freezes_all)
		else:
			ice.chill(index, _CHILL_TIME, sheet.chill_share)
	for enemy in Hits.get_big_enemies(self):
		if not sheet.covers(enemy.global_position, enemy.radius):
			continue
		if sheet.freeze_time > 0.0:
			ice.freeze_boss(enemy, sheet.freeze_time)
		else:
			ice.chill_boss(enemy, _CHILL_TIME, sheet.chill_share)
