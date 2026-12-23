extends TraitRule
## Winter's Dominion, the Cryomancer's Mythic step. While the player stands
## still, cold spreads from their feet and freezes all it reaches. It sinks
## away when they move. Made by FrostRules.

const SOURCE: StringName = &"winters_dominion"
const _SPREAD_SPEED: float = 3.0
const _SINK_SPEED: float = 14.0
const _MAX_RADIUS: float = 12.0
const _PAUSE: float = 8.0
## The crowd may push a player who stands still.
const _STILL_SPEED: float = 7.0
const _STILL_AFTER: float = 0.3
const _FREEZE_TIME: float = 2.5
const _SPIKE_GAP: float = 1.0

var radius: float = 0.0

var _pause: float = 0.0
var _still_for: float = 0.0
var _place: Vector3 = Vector3.ZERO
var _sheet: IceSheet
var _shown: float = 0.0
var _beat: float = 0.0


func _step(delta: float) -> void:
	_pause -= delta
	_still_for = _still_for + delta if player.get_move_direction().length() < 0.1 and player.get_horizontal_speed() < _STILL_SPEED else 0.0
	if _still_for > 0.0 and (radius > 0.0 or (_still_for >= _STILL_AFTER and _pause <= 0.0)):
		_spread(delta)
	elif radius > 0.0:
		_sink(delta)


func _end() -> void:
	if _sheet != null:
		_sheet.melt()


func _spread(delta: float) -> void:
	if radius <= 0.0:
		_place = player.global_position
		_shown = 0.8
		_sheet = IceSheets.lay(self, _place, 0.5, 1.0, SOURCE, IceSheet.Look.ICE)
		Sfx.play(&"well", -6.0)
	radius = minf(radius + _SPREAD_SPEED * delta, _MAX_RADIUS)
	if _sheet != null and _sheet.is_solid():
		_sheet.radius = maxf(radius, 0.5)
		_sheet.time_left = 1.0
	while _shown < radius:
		IceSpikes.ring(self, _place, _shown, 0.5 + _shown * 0.05, 0.6)
		_shown += _SPIKE_GAP
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = 0.2
	var ice: IceRules = horde.status.ice
	var seconds: float = _FREEZE_TIME * player.stats.get_duration_multiplier()
	for index in horde.query_circle(_place, radius):
		if not ice.is_iced(index) and ice.can_freeze(index):
			ice.freeze(index, seconds)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(_place) <= radius + enemy.radius:
			ice.freeze_boss(enemy, seconds)


func _sink(delta: float) -> void:
	_pause = _PAUSE
	radius = maxf(radius - _SINK_SPEED * delta, 0.0)
	if _sheet == null:
		return
	if radius > 0.5:
		_sheet.radius = radius
	else:
		radius = 0.0
		_sheet.melt()
		_sheet = null
