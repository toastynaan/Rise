extends TraitRule
## The Space Between Blows, the Shadowboxer's Mythic step. When ten attacks in
## a row miss, everything but the player slows to a crawl for 1.5 seconds. At
## most once every ten seconds. Bosses slow by half as much.

const _MISSES: int = 10
const _TIME: float = 1.5
const _AGAIN: float = 10.0
const _CRAWL: float = 0.2
const _BOSS_CRAWL: float = 0.6
const _NAME: StringName = &"space_between_blows"

var _count: int = 0
var _left: float = 0.0
var _wait: float = 0.0


## How many have missed in a row.
func get_count() -> int:
	return _count


func is_slow() -> bool:
	return _left > 0.0


func _on_horde_ready() -> void:
	horde.strikes.ask(_NAME, true)
	horde.strikes.missed.connect(_on_missed)
	player.health.damaged.connect(_on_hurt)


func _end() -> void:
	horde.strikes.ask(_NAME, false)
	horde.strikes.missed.disconnect(_on_missed)
	_set_tempo(1.0, 1.0)


func _exit_tree() -> void:
	super()
	EnemyAttacks.tempo = 1.0


func _on_missed(_striker: Foe) -> void:
	if _left > 0.0 or _wait > 0.0:
		return
	_count += 1
	if _count < _MISSES:
		return
	_count = 0
	_left = _TIME
	_wait = _AGAIN
	_set_tempo(_CRAWL, _BOSS_CRAWL)
	KiFx.ring(player, player.global_position, 9.0)
	Sfx.play(&"judgement", -8.0)


func _on_hurt(_amount: float) -> void:
	_count = 0


func _step(delta: float) -> void:
	_wait -= delta
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_set_tempo(1.0, 1.0)
		KiFx.ring(player, player.global_position, 5.0)


func _set_tempo(swarm: float, bosses: float) -> void:
	horde.tempo = swarm
	EnemyAttacks.tempo = bosses
