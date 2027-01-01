class_name FlyingEmbers
extends Node3D
## Lumps of fire that fly in an arc and burn what they land on: the embers
## of a Fireball, the small bombs of Cluster Bomb, the spit of a Volcano,
## the fire on a body that Fire Ring throws.
##
##   FlyingEmbers.toss(self, from, to, 0.6, hit, 0.8)   seconds, hit, reach
##   FlyingEmbers.throw(self, from, velocity, hit, 1.4)  the arc of a body
##
## An ember bigger than `_BOMB` bursts where it lands. All of them are drawn
## in one batch.

const _CAPACITY: int = 90
const _GROUP: String = "flying_embers"
const _BOMB: float = 0.3
const _MAX_TIME: float = 1.6


class Ember:
	var position: Vector3
	var velocity: Vector3
	var time_left: float
	var hit: HitInfo
	var radius: float
	var size: float
	var flame_seed: float = randf()


var _embers: Array[Ember] = []
var _cards: FlameCards


## Tosses an ember so that it lands on `to` after `seconds`. `radius` is how
## far around the landing `hit` reaches, `size` how big it looks. With no
## `hit` it is only for show.
static func toss(source: Node, from: Vector3, to: Vector3, seconds: float, hit: HitInfo, radius: float, size: float = 0.22) -> void:
	var velocity: Vector3 = (to - from) / seconds
	velocity.y += GibSim.GRAVITY * seconds * 0.5
	_find(source)._add(from, velocity, seconds, hit, radius, size)


## Sends an ember along the arc of a thrown body, until it comes down.
static func throw(source: Node, from: Vector3, velocity: Vector3, hit: HitInfo, radius: float, size: float = 0.5) -> void:
	var seconds: float = clampf(2.0 * velocity.y / GibSim.GRAVITY, 0.2, _MAX_TIME)
	_find(source)._add(from, velocity, seconds, hit, radius, size)


static func _find(source: Node) -> FlyingEmbers:
	var embers: FlyingEmbers = source.get_tree().get_first_node_in_group(_GROUP) as FlyingEmbers
	if embers == null:
		embers = FlyingEmbers.new()
		Level.of(source).add_child(embers)
	return embers


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_cards = FlameCards.make_fire(_CAPACITY * 2)
	add_child(_cards)


func _add(from: Vector3, velocity: Vector3, seconds: float, hit: HitInfo, radius: float, size: float) -> void:
	if _embers.size() >= _CAPACITY:
		return
	var ember: Ember = Ember.new()
	ember.position = from
	ember.velocity = velocity
	ember.time_left = seconds
	ember.hit = hit
	ember.radius = radius
	ember.size = size
	_embers.append(ember)


func _physics_process(delta: float) -> void:
	for n in range(_embers.size() - 1, -1, -1):
		var ember: Ember = _embers[n]
		ember.velocity.y -= GibSim.GRAVITY * delta
		ember.position += ember.velocity * delta
		ember.time_left -= delta
		if ember.time_left <= 0.0:
			_embers.remove_at(n)
			_land(ember)


func _land(ember: Ember) -> void:
	if ember.hit != null:
		Hits.circle(self, ember.position, ember.radius, ember.hit)
	if ember.size >= _BOMB:
		FireFx.burst(self, ember.position + Vector3.UP * 0.4, ember.radius)
		Sfx.play(&"impact", -8.0)
	else:
		FireFx.glow(self, ember.position, ember.radius * 0.8, 0.9)


func _process(_delta: float) -> void:
	_cards.clear()
	var ahead: float = Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	var camera: Camera3D = get_viewport().get_camera_3d()
	for ember in _embers:
		var place: Vector3 = ember.position + ember.velocity * ahead
		var lean: float = 0.0
		if camera != null:
			lean = clampf(-ember.velocity.dot(camera.global_basis.x) * 0.09, -0.9, 0.9)
		_cards.add(place - Vector3.UP * ember.size * 0.9, ember.size * 2.0, ember.size * 3.0, ember.flame_seed, 1.3, lean)
		_cards.add(place - Vector3.UP * ember.size * 0.7 - ember.velocity * 0.035, ember.size * 1.5, ember.size * 2.4, 1.0 - ember.flame_seed, 0.8, lean)
	_cards.show_cards()
