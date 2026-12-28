class_name HordeVoices
extends Node3D
## What the swarm says. Made by HordeSim (`horde.voices`).
##
## Each kind of enemy has an EnemyVoice. One enemy near the player is picked
## at random and speaks from where it stands. The more of its kind are near,
## the sooner the next one speaks, so a crowd is heard growing. All of them
## share a few players, so 400 enemies cost no more than four.

const _FOLDER: String = "res://assets/audio/"
const _PLAYERS: int = 10
## Only enemies this near are heard, in meters.
const _RANGE: float = 26.0
const _COUNT_TICKS: int = 10
## Seconds between two yelps and between two squeals, whoever makes them.
const _YELP_GAP: float = 0.16
const _SQUEAL_GAP: float = 0.12

var _sim: HordeSim
var _players: Array[AudioStreamPlayer3D] = []
var _next: int = 0
var _streams: Dictionary = {}
var _tick: int = 0
var _yelp_wait: float = 0.0
var _squeal_wait: float = 0.0
## By type id: how many are near, the serial of one of them, and seconds until
## the next one speaks.
var _near: PackedInt32Array = PackedInt32Array()
var _speakers: PackedInt32Array = PackedInt32Array()
var _waits: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_sim = get_parent() as HordeSim
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_near.resize(_sim.enemy_types.size())
	_speakers.resize(_near.size())
	_waits.resize(_near.size())
	for n in _PLAYERS:
		var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		player.max_distance = _RANGE * 1.6
		player.unit_size = 7.0
		add_child(player)
		_players.append(player)
	_sim.agent_killed.connect(_on_agent_killed)


func _physics_process(delta: float) -> void:
	_yelp_wait -= delta
	_squeal_wait -= delta
	_tick += 1
	if _tick % _COUNT_TICKS == 0:
		_count_near()
	for type_id in _near.size():
		var voice: EnemyVoice = _sim.enemy_types[type_id].voice
		if voice == null or _near[type_id] == 0:
			continue
		_waits[type_id] -= delta
		if _waits[type_id] <= 0.0:
			_chatter(type_id, voice)


## How many of a type are near enough to be heard.
func get_near(type_id: int) -> int:
	return _near[type_id]


## Seconds until the next one speaks when this many are near.
static func get_gap(voice: EnemyVoice, near: int) -> float:
	var crowd: float = _get_crowd(voice, near)
	return lerpf(voice.chatter_gap, voice.crowd_gap, sqrt(crowd))


## A pack of this type arrives at a place. The player hears from where.
func announce(type_id: int, place: Vector3) -> void:
	var voice: EnemyVoice = _sim.enemy_types[type_id].voice
	if voice != null and voice.arrival != &"":
		_play(voice.arrival, place, voice.arrival_volume, voice)


## An enemy was hurt and lives.
func yelp(index: int) -> void:
	if _yelp_wait > 0.0:
		return
	var voice: EnemyVoice = _sim.enemy_types[_sim.agents.type_ids[index]].voice
	if voice == null or voice.yelps.is_empty():
		return
	_yelp_wait = _YELP_GAP
	_play(voice.yelps.pick_random(), _sim.agents.positions[index], voice.hurt_volume, voice)


func _on_agent_killed(death: DeathInfo) -> void:
	if _squeal_wait > 0.0 or death.type == null or death.type.voice == null or death.vanishes:
		return
	var voice: EnemyVoice = death.type.voice
	if voice.squeals.is_empty():
		return
	_squeal_wait = _SQUEAL_GAP
	_play(voice.squeals.pick_random(), death.position, voice.hurt_volume, voice)


func _chatter(type_id: int, voice: EnemyVoice) -> void:
	_waits[type_id] = get_gap(voice, _near[type_id]) * randf_range(0.6, 1.4)
	var index: int = _sim.agents.find(_speakers[type_id])
	if index == -1 or voice.chatter.is_empty():
		return
	var volume: float = voice.chatter_volume + voice.crowd_volume * _get_crowd(voice, _near[type_id])
	_play(voice.chatter.pick_random(), _sim.agents.positions[index], volume, voice)


static func _get_crowd(voice: EnemyVoice, near: int) -> float:
	return clampf(float(near - 1) / maxf(voice.crowd_size - 1, 1.0), 0.0, 1.0)


## Counts each type near the player and picks one of them to speak next. Every
## one has the same chance.
func _count_near() -> void:
	_near.fill(0)
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var ear: Vector3 = player.global_position
	var agents: HordeAgents = _sim.agents
	for i in agents.count:
		if agents.positions[i].distance_squared_to(ear) > _RANGE * _RANGE or agents.healths[i] <= 0.0:
			continue
		var type_id: int = agents.type_ids[i]
		_near[type_id] += 1
		if randi() % _near[type_id] == 0:
			_speakers[type_id] = agents.serials[i]


func _play(sound: StringName, place: Vector3, volume: float, voice: EnemyVoice) -> void:
	var stream: AudioStream = _get_stream(sound)
	if stream == null:
		return
	var player: AudioStreamPlayer3D = _players[_next]
	_next = (_next + 1) % _PLAYERS
	player.stream = stream
	player.global_position = place + Vector3.UP
	player.volume_db = volume
	player.pitch_scale = voice.pitch * randf_range(1.0 - voice.pitch_spread, 1.0 + voice.pitch_spread)
	player.play()


func _get_stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		var path: String = _FOLDER + String(sound) + ".wav"
		_streams[sound] = null
		if ResourceLoader.exists(path):
			_streams[sound] = load(path)
	return _streams[sound]
