class_name FrostSlide
extends SchoolSlide
## Frost: the slide leaves a thin line of ice, and on any ice it glides: it
## loses almost no speed. The ice of every Frost ability becomes a road.
##
## Made by SchoolSlides. The numbers are in MovementFeel, group "School
## slides".
##
## Two rules make sure that every slide still ends. The line counts as ice
## only once it has lain for a moment, or the slide would live off the ice it
## lays. And gliding wears off: the longer without a pause, the less it helps.
##
## All sheets of the level share one limit. This script keeps the time left on
## its own as short as their melting, so they are always the first to go.

const SOURCE: StringName = &"frost_slide"
## How far apart the sheets of the line lie, as a share of their radius. Any
## wider and the line falls apart into spots.
const _GAP: float = 1.2
## Ice takes 0.3 seconds to grow. The line starts this far into it, or it
## would only show far behind a fast player.
const _HEAD_START: float = 0.2
## How long a sheet takes to melt, in seconds. See IceSheetsView.
const _MELT_TIME: float = 0.6
const _CHIPS_EVERY_TICKS: int = 9

var _line: Array[IceSheet] = []
var _last_place: Vector3 = Vector3.INF
## How long the last ice still carries the slide, in seconds.
var _glide_left: float = 0.0
## Seconds of gliding that the player has not rested from.
var _worn: float = 0.0
var _feel: MovementFeel = MovementFeel.get_feel()


func get_news() -> String:
	return "FROST  ·  YOUR SLIDE LEAVES ICE, AND ICE HARDLY SLOWS IT"


func slide(_delta: float) -> void:
	var sheets: IceSheets = IceSheets.find(self)
	if _is_ice_below(sheets):
		_glide_left = _feel.ice_carry
	else:
		_draw_line(sheets)
	if _is_gliding() and Engine.get_physics_frames() % _CHIPS_EVERY_TICKS == 0:
		FrostFx.chips(self, player.global_position)


func get_loss_share() -> float:
	if not _is_gliding():
		return 1.0
	return lerpf(_feel.ice_loss, 1.0, _worn / _feel.ice_wears_off)


func _physics_process(delta: float) -> void:
	if _is_gliding():
		_glide_left -= delta
		_worn = minf(_worn + delta, _feel.ice_wears_off)
	else:
		_worn = maxf(_worn - delta, 0.0)
	if not player.slide.is_sliding:
		_last_place = Vector3.INF
		_glide_left = 0.0
	_tend_line()


func _is_gliding() -> bool:
	return _glide_left > 0.0


func _is_ice_below(sheets: IceSheets) -> bool:
	for sheet in sheets.find_near(player.global_position, 0.0):
		if sheet.source != SOURCE or sheet.age >= _HEAD_START + _feel.ice_moment:
			return true
	return false


func _draw_line(sheets: IceSheets) -> void:
	var place: Vector3 = player.global_position
	if _last_place.is_finite() and place.distance_to(_last_place) < _feel.ice_line_width * 0.5 * _GAP:
		return
	# With no room left, only the line itself may make some.
	if sheets.all.size() >= IceSheets.CAPACITY and _line.is_empty():
		return
	_last_place = place
	var sheet: IceSheet = IceSheets.lay(self, place, _feel.ice_line_width * 0.5, _MELT_TIME, SOURCE, IceSheet.Look.ICE)
	if sheet != null:
		sheet.age = _HEAD_START
		_line.append(sheet)


## The young end of the line stays. The rest melts, and so does whatever
## something else has melted or replaced.
func _tend_line() -> void:
	for n in range(_line.size() - 1, -1, -1):
		var sheet: IceSheet = _line[n]
		var is_old: bool = sheet.age > _feel.ice_line_time or _line.size() - n > _feel.ice_line_sheets
		if is_old or not sheet.is_solid():
			_line.remove_at(n)
		else:
			sheet.time_left = _MELT_TIME
