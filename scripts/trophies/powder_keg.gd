extends TrophyPower
## Powder Keg. A killed enemy may explode and hurt those around it.

const _CHANCE: float = 0.06
const _DAMAGE: float = 6.0
const _DAMAGE_PER_LEVEL: float = 0.3
const _FORCE: float = 9.0
const _RADIUS: float = 3.0
## Explosions in one tick, and how many may wait for the next.
const _MOST_AT_ONCE: int = 3
const _MOST_WAITING: int = 12

## Where enemies died that are about to explode.
var _places: Array[Vector3] = []


func _ready() -> void:
	_connect.call_deferred()


func _connect() -> void:
	var horde: HordeSim = HordeSim.find(player)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)


func _on_agent_killed(death: DeathInfo) -> void:
	if is_from_trophy(death) or _places.size() >= _MOST_WAITING:
		return
	if randf() < _CHANCE * count:
		_places.append(death.position)


func _physics_process(_delta: float) -> void:
	for n in mini(_places.size(), _MOST_AT_ONCE):
		_explode(_places.pop_front())


func _explode(place: Vector3) -> void:
	var radius: float = _RADIUS * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(_DAMAGE, _DAMAGE_PER_LEVEL, _FORCE)
	strike(func() -> void: Hits.circle(player, place, radius, hit))
	FireFx.burst(player, place + Vector3.UP * 0.8, radius)
	Sfx.play(&"blast", -10.0)
