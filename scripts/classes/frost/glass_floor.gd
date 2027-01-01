extends TraitRule
## Glass Floor, the Cryomancer's Specialization step. Where five enemies of
## one block die, their ice covers the floor. While the player stands on it,
## Frost abilities recover twice as fast. Made by FrostRules.

const SOURCE: StringName = &"glass_floor"
const _DEATHS: int = 5
const _BETTER_DEATHS: int = 3
## Deaths this close together, in space and time, come from one block.
const _NEAR: float = 3.6
const _WINDOW: float = 1.5
const _RADIUS: float = 3.2
const _TIME: float = 4.0
const _BETTER_TIME: float = 8.0
const _MAX_SHEETS: int = 3
const _RATE: float = 2.0

## Each death: [place, seconds left].
var _deaths: Array[Array] = []


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_agent_killed)


func _end() -> void:
	player.stats.set_school_rate(Schools.School.FROST, 1.0)


func _on_agent_killed(death: DeathInfo) -> void:
	if not death.iced:
		return
	_deaths.append([death.position, _WINDOW])
	var middle: Vector3 = Vector3.ZERO
	var near: Array[Array] = []
	for entry in _deaths:
		if death.position.distance_to(entry[0]) <= _NEAR:
			near.append(entry)
			middle += entry[0]
	if near.size() < int(grade(_DEATHS, _BETTER_DEATHS)):
		return
	for entry in near:
		_deaths.erase(entry)
	_lay(middle / near.size())


func _lay(place: Vector3) -> void:
	var sheets: Array[IceSheet] = IceSheets.find(self).find_from(SOURCE)
	if sheets.size() >= _MAX_SHEETS:
		sheets[0].melt()
	var sheet: IceSheet = IceSheets.lay(self, place, _RADIUS * player.stats.get_area_multiplier(), grade(_TIME, _BETTER_TIME) * player.stats.get_duration_multiplier(), SOURCE, IceSheet.Look.ICE)
	if sheet != null:
		FrostFx.burst(self, place, sheet.radius)
		Sfx.play(&"spell", -8.0)


func _step(delta: float) -> void:
	for n in range(_deaths.size() - 1, -1, -1):
		_deaths[n][1] -= delta
		if _deaths[n][1] <= 0.0:
			_deaths.remove_at(n)
	var is_on: bool = IceSheets.find(self).is_on(player.global_position, SOURCE)
	player.stats.set_school_rate(Schools.School.FROST, _RATE if is_on else 1.0)
