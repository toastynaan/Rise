class_name BlizzardWinter
extends Node3D
## Whole Winter, the Mythic form of Blizzard: the wind blows over everything near the
## player. It hurts and chills them, and every second the ten that have been Chilled
## longest are Frozen.

## It hurts a fifth of the crowd on each of its small beats.
const _SLICES: int = 5
const _BEAT: float = 0.2
const _COLDEST: int = 10

var player: PlayerController
var way: Vector3 = Vector3.RIGHT
var radius: float = 18.0
var hit: HitInfo
var freeze_time: float = 2.0
var is_red: bool = false

var _horde: HordeSim
var _wait: float = 0.0
var _slice: int = 0
var _freeze_wait: float = 1.0
var _wind: SnowWind


func _ready() -> void:
	_horde = HordeSim.find(self)
	top_level = true
	_wind = SnowWind.new(SnowWind.Size.WIDE, is_red)
	add_child(_wind)
	_wind.turn_to(way)


func leave_behind() -> void:
	_wind.die_down()


func _physics_process(delta: float) -> void:
	global_position = player.global_position
	_wind.blow(radius, 1.0, false)
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		_hurt_slice()
	_freeze_wait -= delta
	if _freeze_wait <= 0.0:
		_freeze_wait = 1.0
		_freeze_the_coldest()


func _hurt_slice() -> void:
	_slice = (_slice + 1) % _SLICES
	for index in _horde.query_circle(global_position, radius):
		if _horde.agents.serials[index] % _SLICES == _slice:
			_horde.damage_agent(index, hit, Vector3.ZERO)
	if _slice == 0:
		for enemy in Hits.get_big_enemies(self):
			if enemy.get_flat_distance_to(global_position) <= radius:
				enemy.take_hit(hit, Vector3.ZERO)


func _freeze_the_coldest() -> void:
	var ice: IceRules = _horde.status.ice
	var ages: PackedFloat32Array = _horde.agents.chill_ages
	var ready: Array[int] = []
	for index in ice.find_chilled_near(global_position, radius):
		if not ice.is_iced(index) and ice.can_freeze(index):
			ready.append(index)
	ready.sort_custom(func(a: int, b: int) -> bool: return ages[a] > ages[b])
	for index in ready.slice(0, _COLDEST):
		ice.freeze(index, freeze_time)
		FrostFx.chips(self, _horde.agents.positions[index] + Vector3.UP)
