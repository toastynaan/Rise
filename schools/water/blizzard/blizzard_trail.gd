class_name BlizzardTrail
extends RefCounted
## What a Blizzard leaves on the ground where it has been: deep snow (Snowdrift) or
## smooth ice (The Rink). A place that it crosses again is renewed, not covered twice.

## Meters between two patches, as a share of the storm's radius.
const _GAP: float = 0.55
const _SNOW_SLOWS: float = 0.5

## Seconds that deep snow stays. 0 is off.
var drift_time: float = 0.0
## Seconds that smooth ice stays. 0 is off. See IceSlides.RINK.
var rink_time: float = 0.0


func step(storm: BlizzardStorm) -> void:
	if storm.path.strength < 0.3:
		return
	if drift_time > 0.0:
		var snow: IceSheet = _lay(storm, drift_time, storm.hit.source, IceSheet.Look.SNOW)
		if snow != null:
			snow.chill_share = _SNOW_SLOWS
	if rink_time > 0.0:
		_lay(storm, rink_time, IceSlides.RINK, IceSheet.Look.ICE)


## Returns the new patch, or null when there is one already.
func _lay(storm: BlizzardStorm, seconds: float, source: StringName, look: IceSheet.Look) -> IceSheet:
	var place: Vector3 = storm.global_position
	for sheet in IceSheets.find(storm).find_from(source):
		if sheet.look == look and sheet.position.distance_to(place) < storm.radius * _GAP:
			sheet.time_left = maxf(sheet.time_left, seconds)
			return null
	return IceSheets.lay(storm, place, storm.radius * 0.95, seconds, source, look)
