class_name Thunderhead
extends Node3D
## Storm Heart, the Mythic of Ball Lightning. The ball shoots up and becomes
## a cloud over the whole chamber. Once a second it strikes every Shocked
## enemy in it.
##
##   Thunderhead.rise(self, place, 5.0, hit)

const _RISE_TIME: float = 0.7
const _TOP: float = 9.0
const _CLOUD: float = 11.0
const _REACH: float = 45.0
const _MOST_PER_BEAT: int = 60
## Bolts drawn in one beat. Everyone Shocked is hit.
const _DRAWN: int = 10

var _hit: HitInfo
var _time_left: float = 5.0
var _rise_left: float = _RISE_TIME
var _wait: float = 0.0
var _ball: BallLook
var _cloud: StormLook


static func rise(source: Node, place: Vector3, seconds: float, hit: HitInfo) -> void:
	var head: Thunderhead = Thunderhead.new()
	head._hit = hit
	head._time_left = seconds
	Level.of(source).add_child(head)
	head.global_position = place
	LightningFx.burst(source, place, 4.0)
	LightningFx.flash(source, place, 12.0, 1.3)
	Sfx.play(&"blast", -3.0)


func _ready() -> void:
	_ball = BallLook.new()
	add_child(_ball)


func _process(delta: float) -> void:
	if _rise_left > 0.0:
		_ball.show_ball(1.2, 1.0, delta)


func _physics_process(delta: float) -> void:
	if _rise_left > 0.0:
		_rise_left -= delta
		var done: float = 1.0 - maxf(_rise_left, 0.0) / _RISE_TIME
		_ball.position.y = 1.0 + _TOP * done * done
		if _rise_left <= 0.0:
			_ball.hide()
			_cloud = StormLook.new()
			_cloud.radius = _CLOUD
			add_child(_cloud)
		return
	_time_left -= delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		_strike_all()
	if _time_left <= 0.0:
		_cloud.leave_behind()
		queue_free()


func _strike_all() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var shock: ShockRules = horde.status.shock
	var foes: Array[Foe] = []
	for index in shock.find_shocked_near(global_position, _REACH):
		foes.append(Foe.from_swarm(horde, index))
	for enemy in shock.find_shocked_bosses(global_position, _REACH):
		foes.append(Foe.from_boss(enemy))
	foes.shuffle()
	for n in mini(foes.size(), _MOST_PER_BEAT):
		if n < _DRAWN:
			LightningFx.strike(self, foes[n].get_position(), 1.0)
		foes[n].strike(_hit, Vector3.ZERO)
	if not foes.is_empty():
		Sfx.play(&"bolt", -5.0)
