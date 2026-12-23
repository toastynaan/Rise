class_name Thresher
extends Node3D
## A Gravity Well that turns (Sword Dominion). Three rows of swords stand
## in it like the spokes of a wheel, and every light enemy it holds is swung
## around the middle, through them. Heavy enemies and bosses inside are not
## swung, but the swords cut them twice a second.
##
## Made by ForceWell as its own child. It calls step() every tick with the
## bodies it holds.

const _SPOKES: int = 3
const _LAYERS: int = 2
## Radians per second.
const _SPIN: float = 4.4
const _CARRY_SPEED: float = 20.0
const _DRIFT_SPEED: float = 5.0
const _NEAREST: float = 0.9
const _LOW: float = 0.2
const _HIGH: float = 1.5
## The share of the well the swords reach over, and the most meters.
const _REACH_SHARE: float = 0.68
const _MOST_REACH: float = 3.6
const _HEAVY_EVERY: float = 0.5
const _MOST_CUTS_PER_TICK: int = 8
const _MOST_FLASHES_PER_TICK: int = 2
## The part of a sword from pommel to point. See SwordMesh.
const _SWORD_LENGTH: float = 1.25
const _GROW_TIME: float = 0.18


class Rider:
	var angle: float
	var distance: float
	var goal: float
	var height: float


var hit: HitInfo
var reach: float = 2.0
## Cuts made so far.
var cut_count: int = 0

var _riders: Dictionary = {}
var _heavy_wait: float = 0.2


## Call before it enters the scene.
func setup(well_radius: float, cut: HitInfo) -> void:
	reach = minf(well_radius * _REACH_SHARE, _MOST_REACH)
	hit = cut
	# The one it kills flies on the way it was going.
	hit.force = 6.0


func _ready() -> void:
	for n in _SPOKES * _LAYERS:
		var sword: MeshInstance3D = SwordMesh.make_steel()
		var angle: float = TAU * n / _SPOKES
		var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var layer: int = n / _SPOKES
		sword.position = outward * reach * 0.34 + Vector3.UP * (0.8 + 1.0 * layer)
		sword.basis = Basis.looking_at(outward, outward.cross(Vector3.UP))
		add_child(sword)
		var size: float = reach / _SWORD_LENGTH
		sword.scale = Vector3.ONE * 0.05
		create_tween().tween_property(sword, "scale", Vector3.ONE * size, _GROW_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Swings the bodies with these serials on by one tick.
func step(horde: HordeSim, bodies: Array[int], delta: float) -> void:
	var cuts: int = 0
	for serial in bodies:
		var index: int = horde.agents.find(serial)
		if index == -1:
			continue
		if not _riders.has(serial):
			_riders[serial] = _make_rider(horde.get_agent_position(index))
		var rider: Rider = _riders[serial]
		var before: int = floori(rider.angle / (TAU / _SPOKES))
		rider.angle += _SPIN * delta
		rider.distance = move_toward(rider.distance, rider.goal, _DRIFT_SPEED * delta)
		var outward: Vector3 = Vector3(cos(rider.angle), 0.0, sin(rider.angle))
		horde.bodies.carry(index, global_position + outward * rider.distance + Vector3.UP * rider.height, _CARRY_SPEED)
		if floori(rider.angle / (TAU / _SPOKES)) != before and cuts < _MOST_CUTS_PER_TICK:
			cuts += 1
			var ahead: Vector3 = Vector3(-outward.z, 0.0, outward.x)
			if cuts <= _MOST_FLASHES_PER_TICK:
				SlashFlash.along(Level.of(self), horde.get_agent_position(index) + Vector3.UP, ahead + Vector3.UP * randf_range(-0.5, 0.5), 1.8)
			horde.damage_agent(index, hit, ahead)
	cut_count += cuts
	_heavy_wait -= delta
	if _heavy_wait <= 0.0:
		_heavy_wait = _HEAVY_EVERY
		_cut_heavy(horde)


func _cut_heavy(horde: HordeSim) -> void:
	for index in horde.query_circle(global_position, reach):
		if horde.is_agent_heavy(index):
			var away: Vector3 = (horde.get_agent_position(index) - global_position).slide(Vector3.UP).normalized()
			horde.damage_agent(index, hit, away.cross(Vector3.DOWN))
			cut_count += 1
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= reach + enemy.radius:
			enemy.take_hit(hit, (enemy.global_position - global_position).slide(Vector3.UP).normalized().cross(Vector3.DOWN))
			cut_count += 1


func _make_rider(place: Vector3) -> Rider:
	var rider: Rider = Rider.new()
	var offset: Vector3 = place - global_position
	rider.angle = atan2(offset.z, offset.x)
	rider.distance = Vector2(offset.x, offset.z).length()
	rider.goal = lerpf(_NEAREST, reach, sqrt(randf()))
	rider.height = randf_range(_LOW, _HIGH)
	return rider
