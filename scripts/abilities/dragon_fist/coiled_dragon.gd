class_name CoiledDragon
extends Node3D
## Coiled Dragon, Flame Nova with the Dragon Fist Fusion. The ring does not
## fade. It lies around the player as a dragon of fire and burns those it
## touches. The next heavy blow sends it out along the punch.
##
##   CoiledDragon.feed(nova, hit)   a new one, or a stronger one if there is
##                                  one already
##
## Lives in the level and follows the player.

const _GROUP: String = "coiled_dragon"
const _RADIUS: float = 1.9
const _HEIGHT: float = 0.42
const _WIDTH: float = 0.75
const _SPIN: float = 4.2
const _POINTS: int = 34
const _LONGEST: float = 5.6
const _TOUCH: float = 0.35
const _FLIGHT: float = 15.0
const _GROWTH: float = 0.35
const _MOST_FED: int = 3

var player: PlayerController
var hit: HitInfo
## Rings it has swallowed. Each makes it thicker and its flight harder.
var fed: int = 1

var _angle: float = 0.0
var _age: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _body: DragonBody


static func feed(ability: Ability, ring_hit: HitInfo) -> void:
	var dragon: CoiledDragon = find(ability)
	if dragon != null:
		dragon.fed = mini(dragon.fed + 1, _MOST_FED)
		dragon.hit = ring_hit
		return
	dragon = CoiledDragon.new()
	dragon.player = ability.player
	dragon.hit = ring_hit
	Level.of(ability).add_child(dragon)


static func find(source: Node) -> CoiledDragon:
	for node in source.get_tree().get_nodes_in_group(_GROUP):
		if not node.is_queued_for_deletion():
			return node
	return null


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hit.is_secondary = true
	_cuts.again_after = _TOUCH
	_body = DragonBody.new()
	_body.is_low = true
	add_child(_body)
	KiRules.find(self).heavy_landed.connect(_on_heavy)


func _physics_process(delta: float) -> void:
	_age += delta
	_angle += _SPIN * delta
	# Losing the Fusion takes the dragon too.
	if player.health.is_dead() or DragonFistRule.find(self) == null:
		queue_free()
		return
	_cuts.ring(self, player.global_position, _RADIUS - _WIDTH, _RADIUS + _WIDTH, hit)


func _process(_delta: float) -> void:
	_body.size = 0.8 + _GROWTH * 0.5 * (fed - 1)
	var points: PackedVector3Array = PackedVector3Array()
	var middle: Vector3 = player.get_global_transform_interpolated().origin
	var long: float = _LONGEST * minf(_age * 2.5, 1.0)
	for n in _POINTS:
		var turn: float = _angle - long * n / _POINTS
		var lift: float = _HEIGHT + 0.16 * sin(turn * 3.0 + _age * 5.0)
		points.append(middle + Vector3(cos(turn), 0.0, -sin(turn)) * (_RADIUS + 0.12 * sin(turn * 2.0)) + Vector3.UP * lift)
	_body.show_along(points, minf(_age * 4.0, 1.0))


func _on_heavy(blow: HeavyBlow) -> void:
	if is_queued_for_deletion() or blow.way == Vector3.ZERO:
		return
	var flight: HitInfo = hit
	flight.damage *= 1.6 * (1.0 + _GROWTH * (fed - 1))
	flight.force = 8.0
	var dragon: FlyingDragon = FlyingDragon.new()
	dragon.hit = flight
	dragon.distance = _FLIGHT
	dragon.size = 1.3 + _GROWTH * (fed - 1)
	Level.of(self).add_child(dragon)
	dragon.launch(player.global_position + blow.way * _RADIUS, blow.way)
	Sfx.play(&"blast", -5.0)
	queue_free()
