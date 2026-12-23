class_name TheSentence
extends Node3D
## The Sentence of Retribution: a hammer hangs above the toughest enemy for
## five seconds and grows with each blow the player takes. Then it falls. It
## never takes more than a tenth of a boss's health.
##
## Set the fields, then add it to the level.

const _TIME: float = 5.0
const _WORTH: float = 3.0
const _PER_BLOW: float = 0.9
const _MOST_BLOWS: int = 14
const _BOSS_SHARE: float = 0.1
const _HEIGHT: float = 3.4
const _RADIUS: float = 2.4

var player: PlayerController
var foe: Foe
## func(worth) -> HitInfo: the blow, as a multiple of one hammer.
var make_blow: Callable

var _time: float = 0.0
var _first_weight: int = 0
var _size: float = 1.0
var _visual: MeshInstance3D


func get_blows() -> int:
	return clampi(player.barrier.blow_weight - _first_weight, 0, _MOST_BLOWS)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_first_weight = player.barrier.blow_weight
	_visual = SoulLook.show(AegisLook.hammer(), AegisLook.ghost(0.2))
	add_child(_visual)
	Sfx.play(&"spell", -9.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if not foe.is_alive():
		var next: Foe = LightningTargets.toughest(self, foe.get_position(), 8.0)
		foe = next if next != null else foe
	_size = lerpf(_size, 1.1 + 0.12 * get_blows(), minf(8.0 * delta, 1.0))
	var tall: float = foe.get_boss().body_scale if foe.get_boss() != null else 1.0
	var sway: Basis = Basis(Vector3.UP, _time * 0.8) * Basis(Vector3.RIGHT, sin(_time * 2.0) * 0.06)
	_visual.global_transform = Transform3D(sway * Basis.from_scale(Vector3.ONE * _size), foe.get_position() + Vector3.UP * (_HEIGHT + (tall - 1.0) * 1.8))
	if _time >= _TIME:
		_fall()


func _fall() -> void:
	var hit: HitInfo = make_blow.call(_WORTH + _PER_BLOW * get_blows())
	hit.status = Status.Kind.NONE
	var boss: BigEnemy = foe.get_boss()
	if boss != null and boss.is_alive():
		hit.damage = minf(hit.damage, boss.health.max_health * _BOSS_SHARE / maxf(boss.status.get_damage_scale(), 1.0))
	var one: AegisHammers.Drop = AegisHammers.of(self).drop(foe, hit, _RADIUS + 0.08 * get_blows())
	one.size = _size
	one.height = _HEIGHT
	one.brands = _RADIUS
	queue_free()
